// Grain et relief procéduraux, à inclure dans un shader « spatial ».
// Bruit simplex 2D à dérivées exactes, FBM de 1 à 4 octaves, projection triplanaire en mètres du monde.
// Le relief est tiré des dérivées : il ne coûte aucun bruit de plus que la couleur.
// Usage dans fragment() : vec4 r = relief_at(position monde, normale monde, distance) ; r.x = bruit -1..1, r.yzw = pente.

group_uniforms bruit;
/** Taille du grain : nombre de motifs par mètre. Plus grand = plus fin. */
uniform float noise_scale : hint_range(0.02, 6.0, 0.01) = 0.8;
/** Couches de détail. Chaque couche double la finesse, et le coût monte d'autant. */
uniform int octaves : hint_range(1, 4) = 4;
/** Poids de chaque couche par rapport à la précédente. Plus grand = plus rugueux. */
uniform float gain : hint_range(0.2, 0.8, 0.01) = 0.5;

group_uniforms relief;
/** Intensité du relief. 0 = surface lisse. */
uniform float relief : hint_range(0.0, 1.0, 0.01) = 0.2;
/** Écart de rugosité entre creux et bosses. 0 = brillance uniforme. */
uniform float roughness_contrast : hint_range(0.0, 1.0, 0.01) = 0.3;

group_uniforms couleur;
/** Teinte des creux, multipliée à la couleur de la surface. */
uniform vec3 tint : source_color = vec3(0.72, 0.80, 0.92);
/** Force de la variation de couleur. 0 = couleur d'origine. */
uniform float tint_strength : hint_range(0.0, 1.0, 0.01) = 0.5;

group_uniforms projection;
/** Netteté du passage d'un plan à l'autre sur les surfaces inclinées. */
uniform float blend_sharpness : hint_range(1.0, 12.0, 0.1) = 5.0;
/** Au-delà de cette distance (m), plus de détail : ni scintillement, ni calcul. */
uniform float fade_distance : hint_range(10.0, 600.0, 1.0) = 220.0;
group_uniforms;

vec2 relief_hash(vec2 p) {   // sans sin() : même résultat sur toutes les cartes
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy) * 2.0 - 1.0;
}

// x = valeur, environ -1..1 ; yz = dérivées
vec3 relief_simplex(vec2 p) {
	vec2 i = floor(p + (p.x + p.y) * 0.366025404);
	vec2 a = p - i + (i.x + i.y) * 0.211324865;
	vec2 o = a.x > a.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
	vec2 b = a - o + 0.211324865;
	vec2 c = a - 0.577350269;
	vec3 h = max(0.5 - vec3(dot(a, a), dot(b, b), dot(c, c)), 0.0);
	vec3 h3 = h * h * h;
	vec3 h4 = h3 * h;
	vec2 ga = relief_hash(i);
	vec2 gb = relief_hash(i + o);
	vec2 gc = relief_hash(i + 1.0);
	vec3 n = vec3(dot(ga, a), dot(gb, b), dot(gc, c));
	vec3 k = -8.0 * h3 * n;
	return 70.0 * vec3(dot(h4, n), k.x * a + k.y * b + k.z * c + h4.x * ga + h4.y * gb + h4.z * gc);
}

// `texel` : taille d'un pixel dans l'espace du bruit. Une octave plus fine que l'écran est sautée.
vec3 relief_fbm(vec2 p, float texel) {
	const mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));   // casse l'alignement entre octaves
	mat2 back = mat2(1.0);
	vec3 sum = vec3(0.0);
	float amp = 1.0;
	float total = 0.0;
	for (int i = 0; i < 4; i++) {
		if (i >= octaves) break;
		total += amp;
		float seen = 1.0 - smoothstep(0.2, 0.5, texel);
		if (seen > 0.0) {
			vec3 n = relief_simplex(p) * amp * seen;
			sum += vec3(n.x, back * n.yz);   // dérivée ramenée dans le repère de départ
		}
		p = turn * p * 2.0 + 17.3;
		back = back * transpose(turn) * 2.0;
		texel *= 2.0;
		amp *= gain;
	}
	return sum / total;
}

// x = bruit, yzw = pente dans le monde. `dist` : distance à la caméra.
vec4 relief_at(vec3 world, vec3 normal, float dist) {
	vec3 p = world * noise_scale;
	float texel = max(length(dFdx(p)), length(dFdy(p)));   // hors des branches : dérivées d'écran
	float fade = 1.0 - smoothstep(fade_distance * 0.5, fade_distance, dist);
	if (fade <= 0.0) return vec4(0.0);
	vec3 w = pow(abs(normal), vec3(blend_sharpness));
	w = max(w / (w.x + w.y + w.z) - 0.05, 0.0);   // sous 5 %, le plan est sauté sans couture visible
	w /= w.x + w.y + w.z;
	vec4 r = vec4(0.0);
	if (w.x > 0.0) {
		vec3 n = relief_fbm(p.zy + 31.7, texel);
		r += w.x * vec4(n.x, 0.0, n.z, n.y);
	}
	if (w.y > 0.0) {
		vec3 n = relief_fbm(p.xz, texel);
		r += w.y * vec4(n.x, n.y, 0.0, n.z);
	}
	if (w.z > 0.0) {
		vec3 n = relief_fbm(p.xy + 71.9, texel);
		r += w.z * vec4(n.x, n.y, n.z, 0.0);
	}
	return r * fade;
}

vec3 relief_normal(vec3 normal, vec3 slope, float amount) {
	slope -= normal * dot(slope, normal);
	return normalize(normal - slope * relief * amount);
}

vec3 relief_color(vec3 col, float n, float amount) {
	return col * mix(vec3(1.0), tint, tint_strength * amount * (1.0 - smoothstep(-0.55, 0.55, n)));
}

float relief_roughness(float rough, float n, float amount) {   // les creux accrochent, les bosses brillent
	return clamp(rough - n * roughness_contrast * amount, 0.05, 1.0);
}
