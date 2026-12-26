shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D level : filter_nearest, repeat_disable;
uniform sampler2D shown : filter_nearest, repeat_disable;
uniform vec2 corner = vec2(0.0);
uniform vec2 cells = vec2(1.0);

void fragment() {
	ivec2 base = ivec2(corner) + ivec2(floor(UV * cells));
	ivec2 last = textureSize(level, 0) - 1;
	float sum = 0.0;
	float weights = 0.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			float weight = exp(-float(x * x + y * y) / 2.3333);
			ivec2 texel = ivec2(round(texelFetch(level, clamp(base + ivec2(x, y), ivec2(0), last), 0).rg * 255.0));
			int label = texel.r + 256 * (texel.g >> 7);
			float amount = float(texel.g & 127) / 127.0;
			sum += weight * amount * texelFetch(shown, ivec2(label, 0), 0).r;
			weights += weight;
		}
	}
	COLOR = vec4(vec3(sum / weights), 1.0);
}
