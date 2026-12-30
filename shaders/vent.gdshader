shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Flocons immobiles dans le monde, repliés dans une boîte qui suit la caméra : on les traverse.
// À l'arrêt ils sont ronds ; avec la vitesse ils s'allongent dans le sens du vent et s'affinent.
// (Le rendu Compatibility n'a pas de traînées de particules : l'étirement se fait ici.)

uniform vec3 box = vec3(30.0, 18.0, 30.0);
uniform vec3 wind;               // vitesse de la caméra, m/s
uniform float streak = 0.0;      // demi-longueur ajoutée, m
uniform vec3 sway;               // chute et dérive cumulées, m
uniform float flake = 0.035;     // rayon d'un flocon, m
uniform float opacity = 0.8;
varying float fade;

void vertex() {
	vec3 p = mod(MODEL_MATRIX[3].xyz + sway - CAMERA_POSITION_WORLD, box) - box * 0.5 + CAMERA_POSITION_WORLD;
	float r = flake * mix(0.6, 1.2, INSTANCE_CUSTOM.x);
	vec3 view = normalize(p - CAMERA_POSITION_WORLD);
	vec3 top = normalize(INV_VIEW_MATRIX[1].xyz);
	float v = length(wind);
	vec3 along = normalize(mix(top, wind / max(v, 0.01), smoothstep(0.0, 0.05, streak)));
	vec3 side = cross(along, view);
	side = length(side) > 0.001 ? normalize(side) : normalize(INV_VIEW_MATRIX[0].xyz);
	float thin = r / (1.0 + streak * 0.9);
	vec3 w = p + side * VERTEX.x * 2.0 * thin + along * VERTEX.y * 2.0 * (r + streak);
	float far = distance(p, CAMERA_POSITION_WORLD);
	float edge = min(min(box.x, box.y), box.z) * 0.5;
	// ni juste devant l'objectif, ni au bord de la boîte où les flocons sautent d'un côté à l'autre
	fade = smoothstep(1.5, 4.0, far) * (1.0 - smoothstep(edge * 1.2, edge * 1.65, far)) * opacity / (1.0 + streak * 0.6);
	vec3 off = abs(p - CAMERA_POSITION_WORLD) / (box * 0.5);
	fade *= 1.0 - smoothstep(0.8, 1.0, max(max(off.x, off.y), off.z));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = fade * smoothstep(1.0, 0.15, length(UV * 2.0 - 1.0));
}
