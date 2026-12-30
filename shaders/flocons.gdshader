shader_type particles;
// Sème les flocons une fois pour toutes, chacun à sa place dans la boîte. Le mouvement est dans vent.gdshader.

uniform vec3 box = vec3(30.0, 18.0, 30.0);

float rnd(uint n) {
	n = (n << 13U) ^ n;
	n = n * (n * n * 15731U + 789221U) + 1376312589U;
	return float(n & 0x7fffffffU) / 2147483647.0;
}

void start() {
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = vec3(rnd(INDEX * 3U + 1U), rnd(INDEX * 3U + 2U), rnd(INDEX * 3U + 3U)) * box;
	CUSTOM.x = rnd(INDEX * 3U + 7U);
}
