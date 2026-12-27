shader_type sky;
// Par défaut, fin de journée rosée ; chaque piste règle ses couleurs (Decor.sky).
uniform vec3 zenith : source_color = vec3(0.32, 0.38, 0.66);
uniform vec3 mid : source_color = vec3(0.78, 0.58, 0.74);
uniform vec3 low : source_color = vec3(1.0, 0.68, 0.52);
uniform vec3 below : source_color = vec3(0.72, 0.62, 0.74);
uniform vec3 cloud_a = vec3(1.0, 0.62, 0.55);
uniform vec3 cloud_b = vec3(0.98, 0.78, 0.80);
uniform float cloud = 0.62;
uniform vec3 glow = vec3(1.0, 0.50, 0.22);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void sky() {
	float h = EYEDIR.y;
	vec3 col = mix(low, mid, smoothstep(0.0, 0.22, h));
	col = mix(col, zenith, smoothstep(0.14, 0.75, h));
	float sun = max(0.0, dot(EYEDIR, LIGHT0_DIRECTION));
	col += glow * pow(sun, 6.0) * 0.30 + vec3(1.0, 0.8, 0.5) * pow(sun, 260.0) * 1.2;
	if (h > 0.02) {
		vec2 p = EYEDIR.xz / (h + 0.16);
		float n = noise(p * vec2(0.9, 2.6)) * 0.55 + noise(p * vec2(2.1, 5.7) + 9.0) * 0.30 + noise(p * vec2(5.0, 11.0)) * 0.15;
		float c = smoothstep(0.50, 0.78, n) * smoothstep(0.02, 0.14, h);
		col = mix(col, mix(cloud_a, cloud_b, n), c * cloud);
	}
	COLOR = mix(below, col, smoothstep(-0.06, 0.0, h));
}
