shader_type canvas_item;

uniform float boil_fps : hint_range(1.0, 30.0, 1.0) = 12.0;
uniform float cell_height : hint_range(1.0, 40.0) = 4.0;
uniform float bite : hint_range(0.0, 40.0) = 10.0;
uniform float core_width : hint_range(0.0, 20.0) = 3.0;
uniform float rim_width : hint_range(0.0, 20.0) = 5.0;
uniform vec4 core_color : source_color = vec4(1.0, 0.92, 0.58, 1.0);
uniform vec4 rim_color : source_color = vec4(0.24, 0.07, 0.03, 1.0);
uniform float fill_edge = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

#include "res://scenes/others/shaders/value_noise.gdshaderinc"

void fragment() {
	float tick = floor(TIME * boil_fps);
	float width = fwidth(local.x) / max(fwidth(UV.x), 0.000001);
	float into = (1.0 - UV.x) * width - bite * noise(vec2(local.y / cell_height, tick));
	bool core = into < core_width && local.x - fill_edge >= rim_width;
	vec3 ink = core ? core_color.rgb : (into < core_width + rim_width ? rim_color.rgb : COLOR.rgb);
	COLOR = vec4(ink, COLOR.a * step(0.0, into));
}
