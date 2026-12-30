shader_type particles;
// Neige projetée : gerbes, nuages sur la glace, couronnes d'impact et éclats. Piloté par scripts/snow_fx.gd.
// Tout est fixé à la naissance, sauf « flow » : une gerbe qui faiblit ne rapetisse pas les grains déjà en l'air.

uniform vec3 jet;                // vitesse propre moyenne au départ, m/s, monde
uniform vec3 flow;               // entraînement par le traîneau, m/s : mis à jour à chaque image, le nuage épouse pente et virages
uniform float scatter = 1.0;     // écart au hasard autour du jet, m/s
uniform float ring = 0.0;        // vitesse radiale le long de la neige, m/s
uniform vec3 up = vec3(0.0, 1.0, 0.0);   // normale de la neige
uniform vec3 path;               // chemin parcouru depuis l'image précédente : le filet reste continu à haute vitesse
uniform float hollow = 0.0;      // couronne : départ à cette distance du centre, m ; le pilote reste visible
uniform vec3 zone = vec3(0.3, 0.05, 0.3);   // demi-taille de la zone d'émission, m
uniform float size = 1.0;        // m
uniform float fine = 0.4;        // part de grains fins et nets, le reste en volutes
uniform float grow = 1.0;        // agrandissement au cours de la vie
uniform float gravity = 2.5;     // m/s²
uniform float drag = 1.5;        // freinage de l'air, 1/s
uniform float opacity = 0.75;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool solid = false;      // éclat : opaque, tourne sur lui-même

float rnd(uint n) {
	n = (n ^ 61U) ^ (n >> 16U);
	n *= 9U;
	n = n ^ (n >> 4U);
	n *= 0x27d4eb2dU;
	n = n ^ (n >> 15U);
	return float(n & 0x7fffffffU) / 2147483647.0;
}

mat3 turn(vec3 a, float t) {
	float c = cos(t);
	float s = sin(t);
	float k = 1.0 - c;
	return mat3(vec3(c + a.x * a.x * k, a.y * a.x * k + a.z * s, a.z * a.x * k - a.y * s),
		vec3(a.x * a.y * k - a.z * s, c + a.y * a.y * k, a.z * a.y * k + a.x * s),
		vec3(a.x * a.z * k + a.y * s, a.y * a.z * k - a.x * s, c + a.z * a.z * k));
}

void start() {
	uint n = (NUMBER * 9U + 1U) ^ (RANDOM_SEED * 1973U);
	if (rnd(n) > AMOUNT_RATIO) {
		ACTIVE = false;
	}
	vec3 at = (vec3(rnd(n + 1U), rnd(n + 2U), rnd(n + 3U)) * 2.0 - 1.0) * zone;
	float a = rnd(n + 4U) * TAU;
	float lift = rnd(n + 5U);
	float pick = rnd(n + 6U);
	vec3 side = normalize(cross(up, abs(up.x) < 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0)));
	vec3 out_dir = side * cos(a) + cross(up, side) * sin(a);
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = (EMISSION_TRANSFORM * vec4(at, 1.0)).xyz + out_dir * hollow - path * rnd(n + 7U);
	VELOCITY = jet * mix(0.6, 1.15, pick) + (out_dir * (0.4 + 0.6 * pick) + up * (lift - 0.25)) * scatter
		+ (out_dir * mix(0.55, 1.0, pick) + up * lift * lift * 0.4) * ring;
	bool grain = !solid && rnd(n + 8U) < fine;
	CUSTOM = vec4(a, 0.0, 0.0, (grain ? min(size * 0.16, 0.16) : size) * mix(0.55, 1.0, lift));   // x : angle lu par le matériau, y : âge 0..1, w : taille
	COLOR = vec4(tint.rgb * (grain ? 1.0 : mix(0.86, 1.0, lift)), 0.0);
	USERDATA1.x = grain ? 1.0 : 0.0;
}

void process() {
	CUSTOM.y += DELTA / LIFETIME;
	float u = clamp(1.0 - CUSTOM.y, 0.0, 1.0);   // 1 à la naissance, 0 à la fin
	VELOCITY = VELOCITY * exp(-drag * DELTA) - vec3(0.0, gravity * DELTA, 0.0);
	TRANSFORM[3].xyz += flow * mix(0.75, 1.0, u) * DELTA;
	float w = CUSTOM.w;
	if (solid) {
		vec3 axis = normalize(vec3(sin(CUSTOM.x), 0.6, cos(CUSTOM.x)));
		mat3 m = turn(axis, CUSTOM.x + u * 14.0) * (w * smoothstep(0.0, 0.25, u));
		TRANSFORM[0].xyz = m[0];
		TRANSFORM[1].xyz = m[1];
		TRANSFORM[2].xyz = m[2];
		COLOR.a = 1.0;
	} else {
		w *= mix(mix(grow, 1.0, u), 1.0, USERDATA1.x);
		TRANSFORM[0].xyz = vec3(w, 0.0, 0.0);
		TRANSFORM[1].xyz = vec3(0.0, w, 0.0);
		TRANSFORM[2].xyz = vec3(0.0, 0.0, w);
		COLOR.a = mix(opacity, 1.0, USERDATA1.x) * smoothstep(0.0, 0.75, u) * smoothstep(1.0, 0.94, u);
	}
}
