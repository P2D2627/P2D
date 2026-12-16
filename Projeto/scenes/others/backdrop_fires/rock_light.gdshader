shader_type canvas_item;

uniform vec3 haze_color : source_color = vec3(0.36, 0.16, 0.35);
uniform float haze_amount : hint_range(0.0, 1.0) = 0.5;
uniform float blur_radius : hint_range(0.0, 16.0) = 0.0;
uniform bool use_area_map = false;
uniform sampler2D area_map : source_color, filter_linear, repeat_disable;
uniform float area_map_scale = 8.0;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 field_origin = vec2(0.0);
uniform vec2 field_size = vec2(1.0);
uniform float layer_offset = 0.0;
uniform float phase = 0.0;
uniform float noise_cycles = 1.0;
uniform float show_light = 1.0;

uniform vec3 light_color : source_color = vec3(0.9, 0.28, 0.6);
uniform float light_strength = 1.2;
uniform float light_gain = 1.0;
uniform float light_falloff = 1.2;
uniform float desaturation : hint_range(0.0, 1.0) = 0.0;
uniform float glow_tile = 700.0;
uniform float glow_drift = 0.03;
uniform float flicker_hz = 0.7;
uniform float flicker_depth : hint_range(0.0, 0.5) = 0.25;

uniform float show_fade = 1.0;
uniform float fade_floor : hint_range(0.0, 1.0) = 0.08;
uniform float fade_peak : hint_range(0.0, 1.0) = 1.0;
uniform float fade_top : hint_range(0.0, 1.0) = 0.1;
uniform float fade_bottom : hint_range(0.0, 1.0) = 0.85;

const int TAPS = 12;
const vec3 LUMA = vec3(0.299, 0.587, 0.114);

varying vec4 vertex_color;
varying vec2 world_position;

void vertex() {
	vertex_color = COLOR;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 albedo = texture(TEXTURE, UV);
	vec4 color = albedo;
	if (blur_radius > 0.0) {
		vec4 sum = color;
		for (int i = 0; i < TAPS; i++) {
			float angle = float(i) * TAU / float(TAPS);
			float reach = (i % 2 == 0) ? 1.0 : 0.5;
			sum += texture(TEXTURE, UV + vec2(cos(angle), sin(angle)) * blur_radius * reach * TEXTURE_PIXEL_SIZE);
		}
		color = sum / float(TAPS + 1);
	}
	vec3 haze = haze_color;
	if (use_area_map) {
		haze = texture(area_map, world_position / (vec2(textureSize(area_map, 0)) * area_map_scale)).rgb;
	}
	color.rgb = mix(color.rgb, haze, haze_amount);

	vec2 lp = vec2(world_position.x - layer_offset, world_position.y);
	float glow = texture(field, (lp - field_origin) / field_size).g;
	float t = phase;
	float uneven = texture(noise, vec2(lp.x / glow_tile + t * glow_drift, t * glow_drift * 1.7)).r;
	float flicker = 1.0 + flicker_depth
			* (texture(noise, vec2(lp.x / (glow_tile * 0.5) + 0.37, t * flicker_hz / noise_cycles)).r * 2.0 - 1.0);
	float light = pow(glow, light_falloff) * (0.4 + uneven) * flicker * light_strength * light_gain * show_light;
	vec3 tint = mix(light_color, vec3(dot(light_color, LUMA)), desaturation);

	color.rgb += albedo.rgb * tint * light;
	color.rgb *= mix(1.0, mix(fade_floor, fade_peak, smoothstep(fade_top, fade_bottom, UV.y)), show_fade);
	COLOR = color * vertex_color;
}
