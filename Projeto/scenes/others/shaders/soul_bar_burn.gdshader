shader_type canvas_item;

uniform float boil_speed : hint_range(0.0, 30.0) = 6.0;
uniform float cell_height : hint_range(1.0, 40.0) = 4.0;
uniform float bite : hint_range(0.0, 40.0) = 10.0;
uniform float core_width : hint_range(0.0, 20.0) = 3.0;
uniform float rim_width : hint_range(0.0, 20.0) = 5.0;
uniform vec4 core_color : source_color = vec4(0.909804, 0.984314, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.00392157, 0.0588235, 0.0941176, 1.0);
uniform float fill_edge = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

#include "res://scenes/others/shaders/value_noise.gdshaderinc"

void fragment() {
	float width = fwidth(local.x) / max(fwidth(UV.x), 0.000001);
	float into = (1.0 - UV.x) * width - bite * noise(vec2(local.y / cell_height, TIME * boil_speed));
	bool core = into < core_width && local.x - fill_edge >= rim_width;
	vec3 ink = core ? core_color.rgb : (into < core_width + rim_width ? rim_color.rgb : COLOR.rgb);
	COLOR = vec4(ink, COLOR.a * step(0.0, into));
}
