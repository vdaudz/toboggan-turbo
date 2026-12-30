shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 1;   // pas sur les pilotes (MeshKit.mask)
// Ellipse peinte sur ce que l'image contient déjà dans la boîte : remplace Decal, absent du rendu Compatibility.
// La boîte (cube unité) est aplatie sur la neige : elle épouse parois et lèvres, sans géométrie ni scintillement.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 color : source_color = vec3(0.07, 0.13, 0.27);
uniform float opacity : hint_range(0.0, 1.0) = 0.6;
/** Part floue du bord. */
uniform float soft : hint_range(0.0, 1.0) = 0.35;
/** 0 = disque plein ; sinon rayon intérieur de l'anneau. */
uniform float hole : hint_range(0.0, 0.95) = 0.0;
varying flat mat4 to_box;

void vertex() { to_box = inverse(MODEL_MATRIX); }
void fragment() {
	float z = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, z) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, z);
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 p = (to_box * INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz * 2.0;   // -1..1 dans la boîte
	float r = length(p.xz);
	float a = 1.0 - smoothstep(1.0 - max(soft, 0.01), 1.0, r);
	a *= hole > 0.0 ? smoothstep(hole - 0.12, hole, r) : 1.0;
	a *= 1.0 - smoothstep(0.7, 1.0, abs(p.y));   // les parois voisines restent nettes
	ALBEDO = color;
	ALPHA = opacity * a;
}
