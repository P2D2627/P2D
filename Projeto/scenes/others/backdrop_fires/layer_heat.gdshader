shader_type canvas_item;
render_mode blend_mix, unshaded;

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 field_origin = vec2(0.0);
uniform vec2 field_size = vec2(1.0);
uniform float layer_offset = 0.0;
uniform float phase = 0.0;

uniform float heat_tile = 160.0;
uniform float heat_rise = 45.0;
uniform float wobble = 2.5;
uniform float threshold = 0.15;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 lp = vec2(world.x - layer_offset, world.y);
	float g = texture(field, (lp - field_origin) / field_size).g;
	float mask = smoothstep(threshold, 0.7, g);
	if (mask <= 0.0) {
		discard;
	}
	vec2 p = vec2(lp.x, lp.y + phase * heat_rise) / heat_tile;
	vec2 shift = vec2(texture(noise, p).r, texture(noise, p * 1.3 + vec2(0.37, 0.71)).r) - 0.5;
	vec2 offset = shift * vec2(2.0, 0.8) * wobble * mask;
	COLOR = vec4(texture(screen, SCREEN_UV + offset * SCREEN_PIXEL_SIZE).rgb, mask);
}
