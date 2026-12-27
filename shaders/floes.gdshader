shader_type spatial;
// Fleuve en hiver : eau bleu acier et plaques de glace à la dérive.
render_mode cull_back;

uniform vec3 deep : source_color = vec3(0.10, 0.32, 0.52);
uniform vec3 pale : source_color = vec3(0.42, 0.66, 0.82);
uniform vec3 ice : source_color = vec3(0.88, 0.94, 0.99);
varying vec3 w;

vec2 h2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i).x, h2(i + vec2(1, 0)).x, f.x), mix(h2(i + vec2(0, 1)).x, h2(i + vec2(1, 1)).x, f.x), f.y);
}
// distance au bord de la cellule + numéro de cellule
vec3 cells(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float a = 9.0; float b = 9.0; vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 r = g + h2(i + g) - f;
		float d = dot(r, r);
		if (d < a) { b = a; a = d; id = i + g; } else if (d < b) { b = d; }
	}
	return vec3(sqrt(b) - sqrt(a), id);
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = w.xz + vec2(TIME * 1.4, TIME * 0.5);
	float far = length(CAMERA_POSITION_WORLD - w);
	float bands = vn(p * 0.0032 * vec2(1.0, 2.2)) * 0.65 + vn(p * 0.012) * 0.35;
	vec3 big = cells(p / 62.0 + vn(p * 0.02) * 0.35);
	vec3 small = cells(p / 17.0);
	float m1 = step(h2(big.yz).x, bands * 1.25 - 0.18) * smoothstep(0.05, 0.10, big.x);
	float m2 = step(h2(small.yz).y, bands * 1.1 - 0.22) * smoothstep(0.08, 0.16, small.x);
	float fade = smoothstep(1500.0, 300.0, far);
	float m = max(m1, m2 * mix(0.45, 1.0, fade));
	float wave = vn(p * 0.25 + TIME * 0.4) * fade;
	vec3 sea = mix(deep, pale, clamp(bands * 0.55 + smoothstep(500.0, 2600.0, far) * 0.45, 0.0, 1.0)) + wave * 0.05;
	float tint = h2(big.yz + 3.0).x * 0.10;
	ALBEDO = mix(sea, ice - tint, m);
	ROUGHNESS = mix(0.35, 0.9, m);
	SPECULAR = mix(0.5, 0.1, m);
}
