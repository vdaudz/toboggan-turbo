shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Deux crochets tournés vers le point de chute, face à la caméra. Le milieu reste vide :
// le pilote vole vers ce point, il cacherait tout signe placé au centre.
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.2);
uniform vec3 edge : source_color = vec3(0.08, 0.14, 0.25);
uniform float opacity : hint_range(0.0, 1.0) = 0.85;

void vertex() {
	float k = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * k, INV_VIEW_MATRIX[1] * k, INV_VIEW_MATRIX[2] * k, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);                   // 0 au centre, 1 au bord
	float d = abs(p.x - 0.74 - p.y * 0.6);          // distance au trait du crochet, pointe vers le centre
	float line = (1.0 - smoothstep(0.045, 0.060, d)) * (1.0 - smoothstep(0.25, 0.27, p.y));
	float rim = (1.0 - smoothstep(0.085, 0.100, d)) * (1.0 - smoothstep(0.29, 0.31, p.y));
	ALBEDO = mix(edge, color, line);
	ALPHA = rim * opacity;
}
