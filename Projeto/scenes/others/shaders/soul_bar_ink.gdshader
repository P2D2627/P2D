shader_type canvas_item;

uniform float motion : hint_range(0.0, 1.0, 1.0) = 1.0;
uniform float fill_width = 517.0;
uniform float gain_from = 517.0;
uniform float tip_glow : hint_range(0.0, 1.0) = 0.0;
uniform float boil_fps : hint_range(1.0, 30.0, 1.0) = 12.0;
uniform float boil_step : hint_range(0.0, 1.0) = 0.35;
uniform float drift_speed = 14.0;
uniform float cell_width : hint_range(1.0, 200.0) = 46.0;
uniform float band_depth : hint_range(0.0, 1.0) = 0.4;
uniform float band_wobble : hint_range(0.0, 0.5) = 0.16;
uniform float band_lift : hint_range(0.0, 0.1) = 0.07;
uniform float tip_width : hint_range(1.0, 200.0) = 48.0;
uniform float gain_lift : hint_range(0.0, 1.0) = 0.35;

const float CELL_OFFSET = 2048.0;
const vec3 LUMINANCE = vec3(0.2126, 0.7152, 0.0722);

varying vec2 local;

void vertex() {
	local = VERTEX;
}

#include "res://scenes/others/shaders/value_noise.gdshaderinc"

vec3 to_linear(vec3 srgb) {
	return mix(srgb / 12.92, pow((srgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), srgb));
}

vec3 to_srgb(vec3 linear) {
	return mix(linear * 12.92, 1.055 * pow(linear, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), linear));
}

vec3 lighter_by(vec3 srgb, float share) {
	vec3 linear = to_linear(clamp(srgb, 0.0, 1.0));
	float luminance = dot(linear, LUMINANCE);
	float toward_white = clamp(luminance * share / max(1.0 - luminance, 0.0001), 0.0, 1.0);
	return to_srgb(mix(linear, vec3(1.0), toward_white));
}

void fragment() {
	float tick = floor(TIME * boil_fps) * motion;
	float x = (local.x - drift_speed * tick / boil_fps) / cell_width + CELL_OFFSET;
	float edge = band_depth + band_wobble * (noise(vec2(x, tick * boil_step)) * 2.0 - 1.0);
	float soft = fwidth(UV.y);
	float band = 1.0 - smoothstep(edge - soft, edge + soft, UV.y);
	vec3 ink = mix(COLOR.rgb, lighter_by(COLOR.rgb, band_lift), band);
	float gained = clamp((local.x - gain_from) / max(fill_width - gain_from, 1.0), 0.0, 1.0);
	float glow = tip_glow * smoothstep(fill_width - tip_width, fill_width, local.x);
	COLOR.rgb = mix(ink, vec3(1.0), max(gained * gain_lift, glow));
}
