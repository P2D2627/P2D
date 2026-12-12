shader_type canvas_item;
render_mode unshaded;

const float SEED_STRETCH_X = 7.13;
const float SEED_STRETCH_Y = 3.71;
const float SEED_SHIFT_Y = 0.37;
const float DIAMOND_GAIN = 2.0;
const float SOLID_SHARE = 0.55;
const float NOISE_SHARE = 0.7;
const float FIRST_BITE = 0.1;
const float MIN_EDGE_PX = 0.0001;

uniform sampler2D noise_texture : repeat_enable, filter_linear;
uniform float noise_scale = 0.8;
uniform float erosion = 0.75;
uniform float ink_width : hint_range(0.0, 0.5) = 0.07;
uniform vec4 ink_color : source_color = vec4(0.1, 0.05, 0.09, 1.0);
uniform float core_from : hint_range(0.0, 1.0) = 0.3;
uniform float core_tone : hint_range(0.0, 2.0) = 1.2;
uniform float body_tone : hint_range(0.0, 2.0) = 0.8;

instance uniform float life_share = 0.0;
instance uniform float seed = 0.0;

varying vec2 noise_offset;
varying float age;

void vertex() {
	age = life_share;
	noise_offset = vec2(fract(seed * SEED_STRETCH_X), fract(seed * SEED_STRETCH_Y + SEED_SHIFT_Y));
}

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float mask = clamp(1.0 - abs(centered.x) - abs(centered.y), 0.0, 1.0) * DIAMOND_GAIN;
	float noise = texture(noise_texture, UV * noise_scale + noise_offset).r;
	float shape = mask * (SOLID_SHARE + NOISE_SHARE * noise);
	float threshold = FIRST_BITE + erosion * age;
	float px = max(fwidth(shape), MIN_EDGE_PX);
	float inside = shape - threshold;
	float alpha = smoothstep(-px, px, inside);
	float core = smoothstep(core_from - px, core_from + px, inside);
	float ink = ink_width > 0.0 ? 1.0 - smoothstep(ink_width - px, ink_width + px, inside) : 0.0;
	vec3 tone = COLOR.rgb * mix(body_tone, core_tone, core);
	COLOR = vec4(mix(tone, ink_color.rgb, ink * ink_color.a), COLOR.a * alpha);
}
