float ray_weave(vec3 a, float t) {
	float rays = 0.5 + 0.5 * sin(a.x + t * 3.1);
	rays *= 0.6 + 0.4 * sin(a.y - t * 2.3 + 1.7);
	rays *= 0.7 + 0.3 * sin(a.z + t * 1.3 + 4.1);
	return rays;
}
