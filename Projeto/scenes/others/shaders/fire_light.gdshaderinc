float backdrop_light(float glow, float floor_level, float reach) {
	return mix(floor_level, 1.0, smoothstep(0.0, reach, glow));
}

float fire_flicker(vec2 world_position, float time, float tile, vec2 hz, float depth) {
	vec2 p = world_position / tile;
	return 1.0 + depth * 0.5 * (sin(TAU * time * hz.x + p.x * 1.3 + p.y * 0.7) + sin(TAU * time * hz.y + p.x * 2.1 - p.y));
}
