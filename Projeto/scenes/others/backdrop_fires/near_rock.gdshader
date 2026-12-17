shader_type canvas_item;

#include "res://scenes/others/shaders/fire_light.gdshaderinc"

uniform vec3 haze_color : source_color = vec3(0.14, 0.15, 0.21);
uniform float haze_amount : hint_range(0.0, 1.0) = 0.55;

uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 field_origin = vec2(0.0);
uniform vec2 field_size = vec2(1.0);
uniform vec3 heat_tint = vec3(1.0);
uniform float heat_scale = 0.9;
uniform float flicker_depth : hint_range(0.0, 0.5) = 0.15;
uniform vec2 flicker_hz = vec2(0.32, 0.54);
uniform float flicker_tile = 90.0;
uniform float show_light = 1.0;
uniform float fire_light = 1.0;
uniform float fire_lift = 2.0;

uniform float show_fade = 1.0;
uniform float fade_floor : hint_range(0.0, 1.0) = 0.35;
uniform float fade_top : hint_range(0.0, 1.0) = 0.0;
uniform float fade_bottom : hint_range(0.0, 1.0) = 1.0;

varying vec4 vertex_color;
varying vec2 world_position;

void vertex() {
	vertex_color = COLOR;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	color.rgb = mix(color.rgb, haze_color, haze_amount);
	float glow = texture(field, (world_position - field_origin) / field_size).g * show_light;
	float fade = mix(fade_floor, 1.0, smoothstep(fade_top, fade_bottom, UV.y));
	fade = mix(fade, 1.0, clamp(glow * fire_lift, 0.0, 1.0));
	float flicker = fire_flicker(world_position, TIME, flicker_tile, flicker_hz, flicker_depth);
	color.rgb *= mix(1.0, fade, show_fade) * (vec3(1.0) + heat_tint * glow * heat_scale * fire_light * flicker);
	COLOR = color * vertex_color;
}
