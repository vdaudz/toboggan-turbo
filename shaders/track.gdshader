shader_type spatial;
render_mode diffuse_burley;
// COLOR.r = poudreuse, COLOR.g = bois, COLOR.a = glace bleue ; UV = (d, s) en mètres ; UV2.x = creux (Track.dip).
uniform float wild_b = 0.0;   // hors-piste jusqu'à ce point (m)
#include "relief.gdshaderinc"
group_uniforms zones;
/** Part du relief sur la glace bleue et les parois glacées. */
uniform float ice_relief : hint_range(0.0, 1.0, 0.01) = 0.35;
/** Part du relief sur le bois. */
uniform float wood_relief : hint_range(0.0, 1.0, 0.01) = 0.4;
/** Part du relief sur la neige vierge du hors-piste : trop de grain cacherait les bosses du terrain. */
uniform float wild_relief : hint_range(0.0, 1.0, 0.01) = 0.45;
group_uniforms creux;
/** Force de la teinte dans les creux larges : bosses, pied et courbe des virages relevés. 0 = aucune. */
uniform float hollow_strength : hint_range(0.0, 1.0, 0.01) = 0.6;
/** Teinte des creux, multipliée à la couleur. Garder un bleu clair : un gris salirait la neige. */
uniform vec3 hollow_tint : source_color = vec3(0.72, 0.84, 0.97);
varying vec4 mask;
varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float crack(vec2 p) {
	float n = noise(p) + 0.5 * noise(p * 2.3 + 7.0);
	return 1.0 - smoothstep(0.0, 0.035, abs(n - 0.75));
}
void vertex() {
	mask = COLOR;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = UV;
	float grooves = noise(vec2(p.x * 5.0, p.y * 0.12)) * 0.6 + noise(vec2(p.x * 13.0, p.y * 0.25)) * 0.4;
	float big = noise(p * 0.22);
	vec3 snow = mix(vec3(0.70, 0.82, 0.93), vec3(0.93, 0.965, 0.99), smoothstep(0.2, 0.7, grooves * 0.7 + big * 0.5));
	vec3 powder = vec3(0.96, 0.975, 1.0) - 0.05 * noise(p * 2.5);
	if (p.y < wild_b) {   // neige vierge : grandes ondulations douces, rides de vent, grains de soleil
		float soft = noise(p * vec2(0.07, 0.035)) * 0.6 + noise(p * vec2(0.19, 0.08) + 4.0) * 0.4;
		float wind = noise(vec2(p.x * 0.5 + p.y * 0.35, p.y * 1.7 - p.x * 0.5));
		powder = mix(vec3(0.86, 0.905, 0.965), vec3(0.975, 0.985, 1.0), smoothstep(0.2, 0.75, soft));
		float near = 1.0 - smoothstep(0.03, 0.25, fwidth(p.y) + fwidth(p.x));   // le grain fin s'efface au loin, sinon il scintille
		powder += (step(0.9975, hash(floor(p * 9.0))) * 0.10 - 0.03 * wind) * near;
	}
	vec3 col = mix(snow, powder, clamp(mask.r, 0.0, 1.0));
	// parois de virage : glace pâle striée dans le sens de la course
	float stria = noise(vec2(p.x * 3.0, p.y * 0.05)) * 0.6 + noise(vec2(p.x * 9.0, p.y * 0.1)) * 0.4;
	col = mix(col, mix(vec3(0.50, 0.76, 0.90), vec3(0.84, 0.94, 0.985), stria), smoothstep(0.15, 0.8, mask.b) * 0.85);
	float ice = smoothstep(0.42, 0.55, mask.a + (noise(p * vec2(1.1, 0.5)) - 0.5) * 0.35);
	vec3 icec = mix(vec3(0.09, 0.50, 0.80), vec3(0.32, 0.76, 0.93), noise(p * vec2(0.6, 0.25)));
	icec = mix(icec, vec3(0.85, 0.97, 1.0), crack(p * vec2(0.55, 0.35)) * 0.7);
	col = mix(col, icec, ice);
	float rough = mix(mix(0.85, 0.45, mask.b), 0.16, ice);
	float wood = step(0.5, mask.g);
	float plank = floor(p.y * 2.5);
	vec3 wc = mix(vec3(0.62, 0.42, 0.24), vec3(0.78, 0.55, 0.32), hash(vec2(plank, 3.0)));
	wc *= 0.68 + 0.32 * smoothstep(0.0, 0.12, fract(p.y * 2.5));
	wc = mix(wc, vec3(0.9, 0.95, 1.0), smoothstep(0.62, 0.72, noise(p * 0.9)) * 0.75);
	col = mix(col, wc, wood);
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 r = relief_at(world, up, length(VERTEX));
	float amount = mix(mix(p.y < wild_b ? wild_relief : 1.0, ice_relief, max(ice, smoothstep(0.15, 0.8, mask.b))), wood_relief, wood);
	NORMAL = normalize((VIEW_MATRIX * vec4(relief_normal(up, r.yzw, amount), 0.0)).xyz);
	ALBEDO = relief_color(pow(col, vec3(2.0)) * 0.86, r.x, amount) * mix(vec3(1.0), hollow_tint, UV2.x * hollow_strength * (1.0 - wood) * (1.0 - 0.6 * ice));
	ROUGHNESS = relief_roughness(mix(rough, 0.8, wood), r.x, amount);
	SPECULAR = mix(0.25, 0.7, ice * (1.0 - wood));
	EMISSION = icec * ice * (1.0 - wood) * 0.10;
}
