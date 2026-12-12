shader_type canvas_item;
render_mode blend_add;

uniform vec4 light_color : source_color = vec4(1.0, 0.84, 0.45, 1.0);
uniform float strength : hint_range(0.0, 3.0) = 0.0;
uniform float motion : hint_range(0.0, 1.0, 1.0) = 1.0;
uniform float beams : hint_range(1.0, 30.0, 1.0) = 9.0;
uniform float sway_speed : hint_range(0.0, 2.0) = 0.6;
uniform float reach : hint_range(0.05, 1.0) = 0.4;
uniform float glow : hint_range(0.0, 3.0) = 0.9;
uniform float glow_size : hint_range(0.01, 1.0) = 0.2;
uniform float fade_from : hint_range(0.0, 1.0) = 0.6;

#include "res://scenes/others/shaders/light_rays.gdshaderinc"

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float dist = length(p);
	float n = round(beams);
	float angle = dist > 0.0 ? atan(p.y, p.x) : 0.0;
	float rays = ray_weave(angle * vec3(n, round(n * 1.73), round(n * 0.47)), TIME * sway_speed * motion);
	float light = exp(-dist / reach) * (0.45 + 0.55 * rays) + glow * exp(-dist / glow_size);
	light *= strength * (1.0 - smoothstep(fade_from, 1.0, dist));
	COLOR = vec4(light_color.rgb * light, COLOR.a);
}
