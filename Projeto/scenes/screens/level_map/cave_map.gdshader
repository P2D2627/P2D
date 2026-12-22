shader_type canvas_item;
render_mode unshaded;

uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 place = vec2(0.0);
uniform vec2 rect_size = vec2(400.0);
uniform vec2 shift = vec2(0.0);
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform float phase = 0.0;

group_uniforms cave;
uniform float cell_size : hint_range(1.0, 24.0) = 4.4;
uniform float line_width : hint_range(0.5, 6.0) = 1.8;
uniform vec3 line_color : source_color = vec3(0.929, 0.89, 0.839);
uniform vec3 fill_color : source_color = vec3(0.804, 0.784, 0.761);
uniform float fill_alpha : hint_range(0.0, 1.0) = 0.15;
uniform float radius : hint_range(10.0, 1000.0) = 96.0;
uniform float radius_fade : hint_range(1.0, 600.0) = 58.0;

group_uniforms air;
uniform float blur : hint_range(0.0, 40.0) = 12.0;
uniform float blur_level : hint_range(0.0, 6.0) = 0.0;
uniform float brightness : hint_range(0.0, 1.0) = 1.0;
uniform float blur_until : hint_range(0.0, 4000.0) = 10.0;
uniform float blur_from : hint_range(1.0, 4000.0) = 188.0;
uniform vec3 veil_color : source_color = vec3(0.012, 0.012, 0.016);
uniform float veil : hint_range(0.0, 1.0) = 0.66;
uniform float clear_until : hint_range(0.0, 1000.0) = 10.0;
uniform float clear_from : hint_range(1.0, 1000.0) = 188.0;
uniform vec3 smoke_color : source_color = vec3(0.298, 0.286, 0.302);
uniform float smoke : hint_range(0.0, 1.0) = 0.2;
uniform float hollow : hint_range(0.0, 1.0) = 0.0;
uniform float ragged : hint_range(0.0, 200.0) = 18.0;
uniform float curl_size : hint_range(10.0, 1000.0) = 130.0;
uniform vec2 air_seed = vec2(11.3, 0.0);

const int BLUR_SAMPLES = 40;
const float BLUR_REACH = 2.2;
const float GOLDEN_ANGLE = 2.39996323;
const float SMOKE_FROM = 0.1;
const float SMOKE_REACH = 0.96;
const float RING_FROM = 0.95;
const float HOLLOW_FROM = 0.3;
const float HOLLOW_TO = 1.05;
const vec2 BEND_WAY = vec2(0.0, 0.7);
const vec2 CROSS_WAY = vec2(0.2, 0.6);
const vec2 BODY_WAY = vec2(0.25, 1.0);
const vec2 WISP_WAY = vec2(-0.4, 1.6);
const vec2 EDGE_WAY = vec2(0.5, 0.35);
const vec2 TEAR_WAY = vec2(-0.9, 1.1);

varying vec2 local;

#include "res://scenes/others/shaders/value_noise.gdshaderinc"

void vertex() {
	local = (UV - 0.5) * rect_size - shift;
}

float eased(float from, float to, float value) {
	float t = clamp((value - from) / (to - from), 0.0, 1.0);
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

float cloud(vec2 p) {
	return noise(p) * 0.57 + noise(p * 2.0 + vec2(3.1, 7.7)) * 0.29 + noise(p * 4.0 + vec2(9.2, 1.3)) * 0.14;
}

float smoke_at(vec2 p) {
	vec2 bend = vec2(cloud(p * 0.9 + BEND_WAY * phase), cloud(p * 0.9 + vec2(4.1, 2.2) + CROSS_WAY * phase)) - 0.5;
	float body = cloud(p * 2.0 + bend * 2.2 + BODY_WAY * phase);
	float wisp = cloud(p * 4.6 + bend * 3.3 + WISP_WAY * phase);
	return smoothstep(0.34, 0.8, body * 0.75 + wisp * 0.25);
}

vec3 behind(vec2 uv, vec2 uv_per_px) {
	vec3 sum = vec3(0.0);
	float weight = 0.0;
	for (int i = 0; i < BLUR_SAMPLES; i++) {
		float share = (float(i) + 0.5) / float(BLUR_SAMPLES);
		float angle = float(i) * GOLDEN_ANGLE;
		float from_middle = exp(-0.5 * BLUR_REACH * BLUR_REACH * share);
		vec2 offset = vec2(cos(angle), sin(angle)) * sqrt(share) * BLUR_REACH * blur;
		sum += textureLod(screen, uv + offset * uv_per_px, blur_level).rgb * from_middle;
		weight += from_middle;
	}
	return sum / weight;
}

vec4 spline(float t) {
	float back = 1.0 - t;
	return vec4(back * back * back, 3.0 * t * t * t - 6.0 * t * t + 4.0,
			3.0 * back * back * back - 6.0 * back * back + 4.0, t * t * t) / 6.0;
}

vec4 spline_slope(float t) {
	float back = 1.0 - t;
	return vec4(-back * back, 3.0 * t * t - 4.0 * t, -3.0 * back * back + 4.0 * back, t * t) * 0.5;
}

vec4 cave(vec2 at, float pixel) {
	vec2 corner = floor(at - 0.5);
	vec2 inside = at - 0.5 - corner;
	ivec2 last = textureSize(cells, 0) - 1;
	vec4 across = spline(inside.x);
	vec4 down = spline(inside.y);
	vec4 across_slope = spline_slope(inside.x);
	vec4 down_slope = spline_slope(inside.y);
	float open = 0.0;
	float seen = 0.0;
	vec2 slope = vec2(0.0);
	for (int y = 0; y < 4; y++) {
		for (int x = 0; x < 4; x++) {
			ivec2 cell = ivec2(corner) + ivec2(x - 1, y - 1);
			vec2 value = all(greaterThanEqual(cell, ivec2(0))) && all(lessThanEqual(cell, last))
					? texelFetch(cells, cell, 0).rg : vec2(0.0);
			float share = across[x] * down[y] * value.r;
			open += share;
			seen += share * value.g;
			slope += vec2(across_slope[x] * down[y], across[x] * down_slope[y]) * value.r;
		}
	}
	float steepness = length(slope);
	float inward = steepness > 0.02 ? (open - 0.5) / steepness * cell_size : (open > 0.5 ? 99.0 : -99.0);
	float line = clamp((line_width * 0.5 - abs(inward)) / pixel + 0.5, 0.0, 1.0);
	float fill = clamp(inward / pixel + 0.5, 0.0, 1.0);
	seen = open > 0.0 ? seen / open : 0.0;
	float shown = min(seen * seen * (3.0 - 2.0 * seen) * 1.15, 1.0);
	return vec4(mix(fill_color, line_color, line), max(line * 0.95, fill * fill_alpha) * shown);
}

void lay(inout vec4 under, vec3 color, float alpha) {
	under = vec4(mix(under.rgb, color, alpha), alpha + under.a * (1.0 - alpha));
}

void fragment() {
	float pixel = max(fwidth(local.x), 0.0001);
	float away = length(local);
	vec2 torn = vec2(cloud(local / curl_size * 1.6 + air_seed + vec2(0.0, 3.1) + EDGE_WAY * phase),
			cloud(local / curl_size * 3.7 + air_seed + vec2(8.0, 1.4) + TEAR_WAY * phase)) - 0.5;
	float way = away + (torn.x * 1.5 + torn.y * 0.6) * ragged * smoothstep(0.0, radius * 0.5, away);
	float soft = 1.0 - eased(blur_until, blur_from, way);
	float air = 1.0 - eased(clear_until, clear_from, way);
	vec4 stack = vec4(0.0);
	if (soft > 0.0 && blur > 0.0) {
		stack = vec4(behind(SCREEN_UV, SCREEN_PIXEL_SIZE / pixel) * brightness, 1.0) * soft;
	}
	if (air > 0.0) {
		lay(stack, veil_color, veil * air);
		float thick = 1.0 - eased(radius * mix(SMOKE_FROM, RING_FROM, hollow), clear_from * SMOKE_REACH, way);
		thick *= mix(1.0, eased(radius * HOLLOW_FROM, radius * HOLLOW_TO, way), hollow);
		lay(stack, smoke_color, smoke * thick * smoke_at(local / curl_size + air_seed + vec2(0.0, 1.7)));
	}
	float near = 1.0 - eased(radius - radius_fade, radius, way);
	if (near > 0.0) {
		vec4 drawn = cave(place + local / cell_size, pixel);
		lay(stack, drawn.rgb, drawn.a * near);
	}
	COLOR = vec4(stack.rgb / max(stack.a, 0.0001), stack.a * opacity);
}
