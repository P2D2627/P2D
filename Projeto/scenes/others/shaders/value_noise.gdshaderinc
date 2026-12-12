float hash(ivec2 cell) {
	uint h = uint(cell.x) * 374761393u + uint(cell.y) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	h = h ^ (h >> 16u);
	return float(h) / 4294967295.0;
}

float noise(vec2 p) {
	ivec2 cell = ivec2(floor(p));
	vec2 f = fract(p);
	vec2 s = f * f * (3.0 - 2.0 * f);
	float bottom = mix(hash(cell), hash(cell + ivec2(1, 0)), s.x);
	float top = mix(hash(cell + ivec2(0, 1)), hash(cell + ivec2(1, 1)), s.x);
	return mix(bottom, top, s.y);
}
