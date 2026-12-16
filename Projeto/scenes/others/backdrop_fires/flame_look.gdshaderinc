uniform sampler2D noise : repeat_enable, filter_linear;
uniform float seed = 0.0;
uniform float speed = 1.0;
uniform float lean = 0.0;
uniform float flicker_hz = 0.55;
uniform float noise_cycles = 1.0;

uniform float flame_height = 60.0;
uniform float tongue_tile = 220.0;
uniform float body_tile = 140.0;
uniform float rise = 55.0;
uniform float tongue_drift = 0.08;
uniform float tongue_low : hint_range(0.0, 1.0) = 0.25;
uniform float erosion : hint_range(0.0, 1.5) = 0.8;
uniform vec3 edge_color : source_color = vec3(0.45, 0.05, 0.25);
uniform vec3 body_color : source_color = vec3(0.95, 0.35, 0.62);
uniform vec3 core_color : source_color = vec3(1.0, 0.7, 0.85);
uniform vec3 haze_color : source_color = vec3(0.35, 0.2, 0.35);
uniform float strength : hint_range(0.0, 2.0) = 0.5;
uniform float desaturation : hint_range(0.0, 1.0) = 0.15;
uniform float flicker_depth : hint_range(0.0, 0.5) = 0.15;

vec3 flame_light(float up, float below, float x, float y, float window, float t) {
	float lift = max(up, 0.0);
	float wx = x - lean * lift * lift * flame_height;
	float tongue = texture(noise, vec2(wx / tongue_tile + seed, t * tongue_drift)).r * 0.7
			+ texture(noise, vec2(wx / (tongue_tile * 0.45) + seed * 3.1, t * tongue_drift * 1.7 + 0.5)).r * 0.3;
	float top = mix(tongue_low, 1.0, smoothstep(0.3, 0.75, tongue)) * window;
	float bend = texture(noise, vec2(wx, y + t * rise) / (body_tile * 2.0) + vec2(seed, 0.3)).r - 0.5;
	float n = texture(noise, vec2(wx / body_tile + bend * 0.6 + seed * 1.7, (y + t * rise) / body_tile)).r;

	float column = clamp(1.0 - up / max(top, 0.001), 0.0, 1.0);
	float heat = column * below * 1.15 - (1.0 - n) * erosion * (0.35 + lift);
	float h = clamp(heat, 0.0, 1.0);

	vec3 flame = mix(edge_color, body_color, smoothstep(0.05, 0.4, h));
	flame = mix(flame, core_color, smoothstep(0.5, 0.9, h));
	float luma = dot(flame, vec3(0.299, 0.587, 0.114));
	flame = mix(flame, mix(vec3(luma), haze_color, 0.5), desaturation);

	float flicker = 1.0 + flicker_depth
			* (texture(noise, vec2(wx / (tongue_tile * 2.0) + seed * 2.3, t * flicker_hz / noise_cycles)).r * 2.0 - 1.0);
	float fade = smoothstep(0.0, 0.25, heat);
	return flame * fade * (0.4 + 0.6 * h) * strength * flicker * window;
}
