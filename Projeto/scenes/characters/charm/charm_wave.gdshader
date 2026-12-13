shader_type canvas_item;
render_mode unshaded;

const float NOISE_FLOOR = 0.55;
const float NOISE_GAIN = 0.7;
const float EDGE_START = 0.1;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform sampler2D noise_texture : repeat_enable, filter_linear;
uniform vec4 core_color : source_color = vec4(0.96, 0.86, 1.0, 1.0);
uniform vec4 halo_color : source_color = vec4(0.62, 0.42, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.35, 0.08, 0.25, 1.0);
uniform float half_size_px = 540.0;
uniform float radius_px = 0.0;
uniform float ring_px = 28.0;
uniform float ink_width : hint_range(0.0, 0.5) = 0.12;
uniform float core_from : hint_range(0.0, 1.0) = 0.35;
uniform float noise_repeat = 6.0;
uniform float noise_depth = 0.25;
uniform float noise_seed = 0.0;
uniform float erosion = 1.2;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float brightness = 1.0;
uniform float warp_px = 14.0;
uniform float warp_band_px = 60.0;
uniform float split_px = 3.0;

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float dist = length(centered) * half_size_px;
	float dist_px = max(fwidth(dist), 0.0001);
	float half_ring = ring_px * 0.5;
	float from_ring = dist - radius_px;
	if (abs(from_ring) > max(warp_band_px, half_ring) + dist_px) {
		discard;
	}
	vec2 direction = dist > 0.0 ? normalize(centered) : vec2(0.0);
	float around = atan(direction.y, direction.x) / TAU + 0.5;
	vec2 noise_uv = vec2(around * noise_repeat, from_ring / ring_px * noise_depth + noise_seed);
	float noise = texture(noise_texture, noise_uv).r;
	float shape = clamp(1.0 - abs(from_ring) / half_ring, 0.0, 1.0);
	float inside = shape * (NOISE_FLOOR + NOISE_GAIN * noise) - (EDGE_START + erosion * dissolve);
	float px = dist_px / half_ring;
	float alpha = smoothstep(-px, px, inside);
	float core = smoothstep(core_from - px, core_from + px, inside);
	float ink = 1.0 - smoothstep(ink_width - px, ink_width + px, inside);
	vec3 tone = mix(halo_color.rgb, core_color.rgb, core) * brightness;
	vec3 ring = mix(tone, ink_color.rgb, ink * ink_color.a);
	if (warp_px > 0.0) {
		float fade = (1.0 - smoothstep(0.0, warp_band_px, abs(from_ring))) * (1.0 - dissolve);
		vec2 pixel = direction * SCREEN_PIXEL_SIZE;
		float push = warp_px * fade;
		float split = split_px * fade;
		vec3 screen = vec3(
				texture(screen_texture, SCREEN_UV - pixel * (push + split)).r,
				texture(screen_texture, SCREEN_UV - pixel * push).g,
				texture(screen_texture, SCREEN_UV - pixel * (push - split)).b);
		COLOR = vec4(mix(screen, ring, alpha), max(alpha, fade));
	} else {
		COLOR = vec4(ring, alpha);
	}
}
