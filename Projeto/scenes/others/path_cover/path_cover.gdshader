shader_type canvas_item;
render_mode unshaded;

uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec2 start = vec2(0.0);
uniform vec2 span = vec2(1.0);
uniform vec2 cells = vec2(1.0);

void fragment() {
	vec2 at = start + SCREEN_UV * span - 0.5;
	vec2 base = floor(at);
	vec2 f = at - base;
	vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0;
	vec2 w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0;
	vec2 w3 = f * f * f / 6.0;
	vec2 w2 = 1.0 - w0 - w1 - w3;
	vec2 g0 = w0 + w1;
	vec2 g1 = w2 + w3;
	vec2 p0 = (base - 0.5 + w1 / g0) / cells;
	vec2 p1 = (base + 1.5 + w3 / g1) / cells;
	float above = g0.x * textureLod(mask, vec2(p0.x, p0.y), 0.0).r + g1.x * textureLod(mask, vec2(p1.x, p0.y), 0.0).r;
	float below = g0.x * textureLod(mask, vec2(p0.x, p1.y), 0.0).r + g1.x * textureLod(mask, vec2(p1.x, p1.y), 0.0).r;
	COLOR = vec4(0.0, 0.0, 0.0, 1.0 - (g0.y * above + g1.y * below));
}
