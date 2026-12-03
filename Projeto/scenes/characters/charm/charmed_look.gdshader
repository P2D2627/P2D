shader_type canvas_item;
render_mode unshaded;

const float EDGE_COVER = 2.0;
const vec3 LUMA = vec3(0.299, 0.587, 0.114);
const vec2 CUT_NOISE_SHIFT = vec2(0.37, 0.71);
const float CUT_MARGIN = 0.04;

uniform sampler2D noise_texture : repeat_enable, filter_linear;
uniform vec4 body_color : source_color = vec4(0.35, 0.08, 0.25, 1.0);
uniform vec4 halo_color : source_color = vec4(0.62, 0.42, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.96, 0.86, 1.0, 1.0);
uniform float shade_floor : hint_range(0.0, 1.0) = 0.35;
uniform float shade_top : hint_range(0.0, 2.0) = 1.0;
uniform float band_period_px = 30.0;
uniform float band_width : hint_range(0.0, 1.0) = 0.28;
uniform float band_core : hint_range(0.0, 1.0) = 0.4;
uniform float band_strength : hint_range(0.0, 1.0) = 0.85;
uniform float band_speed_px = 14.0;
uniform float band_wobble_px = 6.0;
uniform float noise_px = 90.0;
uniform float cut_noise_px = 40.0;
uniform float cut_noise : hint_range(0.0, 1.0) = 0.35;
uniform float edge_width : hint_range(0.0, 0.5) = 0.06;
uniform float brightness = 1.0;

instance uniform float dissolve = 1.0;
instance uniform float seed = 0.0;
instance uniform float band_time = 0.0;
instance uniform vec2 span_px = vec2(-100.0, 100.0);

varying vec2 body_px;

void vertex() {
	body_px = VERTEX * vec2(length(MODEL_MATRIX[0].xy), length(MODEL_MATRIX[1].xy));
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	if (art.a <= 0.0) {
		discard;
	}
	float tint_alpha = COLOR.a / art.a;
	vec2 shift = vec2(seed, fract(seed * 1.61));
	float noise = texture(noise_texture, body_px / noise_px + shift).r;
	float y = body_px.y + band_time * band_speed_px + (noise - 0.5) * 2.0 * band_wobble_px;
	float from_band = abs(fract(y / band_period_px) - 0.5) * 2.0;
	float band_aa = max(fwidth(from_band), 0.0001);
	float band = 1.0 - smoothstep(band_width - band_aa, band_width + band_aa, from_band);
	float core_width = band_width * band_core;
	float core = 1.0 - smoothstep(core_width - band_aa, core_width + band_aa, from_band);
	vec3 body = body_color.rgb * mix(shade_floor, shade_top, dot(art.rgb, LUMA));
	vec3 light = mix(halo_color.rgb, core_color.rgb, core) * brightness;
	vec3 tone = mix(body, light, band * band_strength);
	float from_feet = clamp((span_px.x + span_px.y - body_px.y) / span_px.y, 0.0, 1.0);
	float cut_shape = texture(noise_texture, body_px / cut_noise_px + shift + CUT_NOISE_SHIFT).r;
	float cut = from_feet * (1.0 - cut_noise) + cut_shape * cut_noise;
	float threshold = dissolve * (1.0 + edge_width + CUT_MARGIN) - edge_width;
	float cut_aa = max(fwidth(cut), 0.0001);
	float kept = smoothstep(threshold - cut_aa, threshold + cut_aa, cut);
	float edge = 1.0 - smoothstep(threshold + edge_width - cut_aa, threshold + edge_width + cut_aa, cut);
	tone = mix(tone, halo_color.rgb * brightness, edge);
	COLOR = vec4(tone, clamp(art.a * EDGE_COVER, 0.0, 1.0) * tint_alpha * kept);
}
