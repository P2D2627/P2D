shader_type canvas_item;

#include "res://scenes/others/shaders/fire_light.gdshaderinc"

uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 field_origin = vec2(0.0);
uniform vec2 field_size = vec2(1.0);
uniform float dark_floor : hint_range(0.0, 1.0) = 0.45;
uniform float dark_reach : hint_range(0.01, 1.0) = 0.6;
uniform vec3 heat_tint = vec3(1.0);
uniform float heat_scale = 0.9;
uniform float flicker_depth : hint_range(0.0, 0.5) = 0.15;
uniform vec2 flicker_hz = vec2(0.32, 0.54);
uniform float flicker_tile = 90.0;

uniform bool rim_fade = false;
uniform int mode = 0;
uniform float surface_row = 34.0;
uniform vec2 corner_point = vec2(0.0);
uniform float fade_length = 50.0;
uniform float min_brightness : hint_range(0.0, 1.0) = 0.35;

varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 f = texture(field, (world_position - field_origin) / field_size).rg;
	float flicker = fire_flicker(world_position, TIME, flicker_tile, flicker_hz, flicker_depth);
	float shade = backdrop_light(f.r, dark_floor, dark_reach);
	COLOR.rgb *= shade * (vec3(1.0) + heat_tint * f.g * heat_scale * flicker);
	if (rim_fade) {
		vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
		float depth;
		if (mode == 0) {
			depth = pixel.y - surface_row;
		} else {
			vec2 inside = pixel - corner_point;
			depth = mode == 1 ? min(inside.x, inside.y) : max(inside.x, inside.y);
		}
		COLOR.rgb *= mix(1.0, min_brightness, clamp(depth / fade_length, 0.0, 1.0));
	}
}
