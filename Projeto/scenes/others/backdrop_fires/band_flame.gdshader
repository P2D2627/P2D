shader_type canvas_item;
render_mode blend_add, unshaded;

#include "res://scenes/others/backdrop_fires/flame_look.gdshaderinc"

uniform vec2 quad_size = vec2(600.0, 120.0);
uniform float base_from_bottom = 30.0;
uniform float origin_x = 0.0;
uniform float fade_left = 100.0;
uniform float fade_right = 100.0;

void fragment() {
	vec2 px = UV * quad_size;
	float base_y = quad_size.y - base_from_bottom;
	float up = (base_y - px.y) / flame_height;
	float t = TIME * speed + seed * 37.0;
	float window = (fade_left > 0.0 ? smoothstep(0.0, fade_left, px.x) : 1.0)
			* (fade_right > 0.0 ? smoothstep(quad_size.x, quad_size.x - fade_right, px.x) : 1.0);
	float below = smoothstep(-base_from_bottom / flame_height, 0.0, up);
	COLOR = vec4(flame_light(up, below, origin_x + px.x, px.y, window, t), 1.0);
}
