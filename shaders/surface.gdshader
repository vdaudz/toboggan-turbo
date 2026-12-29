shader_type spatial;
render_mode diffuse_burley;
// Décor fixe : couleur par sommet (MeshKit) + grain et relief. Pas d'UV : tout est projeté depuis le monde.
// Ne pas l'utiliser sur un objet qui bouge : le grain glisserait dessus. Prendre MeshKit.material().
#include "relief.gdshaderinc"

group_uniforms surface;
uniform float base_roughness : hint_range(0.0, 1.0, 0.01) = 0.8;
uniform float specular : hint_range(0.0, 1.0, 0.01) = 0.3;
/** Part du relief sur les parties enneigées (couleurs très claires). */
uniform float snow_relief : hint_range(0.0, 1.0, 0.01) = 0.5;
varying vec3 world;

void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 col = COLOR.rgb;
	float snow = smoothstep(0.70, 0.88, min(col.r, min(col.g, col.b)));
	if (!OUTPUT_IS_SRGB) {   // comme vertex_color_is_srgb
		col = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, lessThan(col, vec3(0.04045)));
	}
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 r = relief_at(world, up, length(VERTEX));
	float amount = mix(1.0, snow_relief, snow);
	NORMAL = normalize((VIEW_MATRIX * vec4(relief_normal(up, r.yzw, amount), 0.0)).xyz);
	ALBEDO = relief_color(col, r.x, amount);
	ROUGHNESS = relief_roughness(base_roughness, r.x, amount);
	SPECULAR = specular;
}
