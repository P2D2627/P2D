shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 field_origin = vec2(0.0);
uniform vec2 field_size = vec2(1.0);
uniform float layer_offset = 0.0;
uniform float phase = 0.0;
uniform float lean = 0.0;
uniform float noise_cycles = 1.0;

uniform float show_glow = 1.0;
uniform vec3 glow_color : source_color = vec3(0.9, 0.28, 0.6);
uniform float glow_strength = 0.2;
uniform float glow_gain = 1.0;
uniform float glow_falloff = 1.6;
uniform float glow_tile = 700.0;
uniform float glow_drift = 0.03;
uniform float flicker_hz = 0.7;
uniform float flicker_depth : hint_range(0.0, 0.5) = 0.25;

uniform float show_smoke = 1.0;
uniform vec3 soot_color : source_color = vec3(0.24, 0.2, 0.24);
uniform vec3 lit_color : source_color = vec3(0.8, 0.38, 0.64);
uniform float density : hint_range(0.0, 1.0) = 0.3;
uniform float presence_power = 1.0;
uniform float smoke_reach = 320.0;
uniform float smoke_tile = 520.0;
uniform float smoke_rise = 28.0;
uniform float curl : hint_range(0.0, 2.0) = 0.9;
uniform float lit_amount : hint_range(0.0, 1.0) = 0.9;

uniform float edge_warp = 110.0;
uniform float warp_tile = 900.0;
uniform float warp_rise = 20.0;
uniform float edge_fray : hint_range(0.0, 1.0) = 0.5;
uniform float fray_tile = 300.0;

uniform float show_fade = 1.0;
uniform float fade_floor : hint_range(0.0, 1.0) = 1.0;
uniform float fade_peak : hint_range(0.0, 1.0) = 1.0;
uniform float fade_top : hint_range(0.0, 1.0) = 0.1;
uniform float fade_bottom : hint_range(0.0, 1.0) = 0.85;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 lp = vec2(world.x - layer_offset, world.y);
	float t = phase;
	vec2 wp = lp / warp_tile + vec2(0.0, t * warp_rise / warp_tile);
	vec2 warp = vec2(texture(noise, wp).r, texture(noise, wp + vec2(0.53, 0.29)).r) - 0.5;
	vec2 f = texture(field, (lp + warp * 2.0 * edge_warp - field_origin) / field_size).rg;
	float fray = texture(noise, lp / fray_tile + vec2(0.17, t * warp_rise * 2.0 / fray_tile)).r * 2.0 - 1.0;
	f = clamp(f * (1.0 + edge_fray * fray * (1.0 - f)), 0.0, 1.0);
	if (f.r + f.g < 0.004) {
		discard;
	}

	float uneven = texture(noise, vec2(lp.x / glow_tile + t * glow_drift, t * glow_drift * 1.7)).r;
	float flicker = 1.0 + flicker_depth
			* (texture(noise, vec2(lp.x / (glow_tile * 0.5) + 0.37, t * flicker_hz / noise_cycles)).r * 2.0 - 1.0);
	vec3 glow = glow_color * pow(f.g, glow_falloff) * (0.4 + uneven) * flicker
			* glow_strength * glow_gain * show_glow;

	float height = 1.0 - f.r;
	float tt = t * smoke_rise / smoke_tile;
	vec2 p = vec2(lp.x - lean * height * height * smoke_reach, lp.y) / smoke_tile;
	vec2 bend = vec2(texture(noise, p * 0.45 + vec2(0.0, tt * 0.7)).r,
			texture(noise, p * 0.45 + vec2(0.41, tt * 0.6)).r) - 0.5;
	float body = texture(noise, p + bend * curl + vec2(tt * 0.25, tt)).r;
	float wisps = texture(noise, p * 2.3 + bend * curl * 1.5 + vec2(-tt * 0.4, tt * 1.6)).r;
	float smoke = smoothstep(0.3, 0.9, body * 0.75 + wisps * 0.25);
	float alpha = smoke * pow(f.r, presence_power) * density * show_smoke;
	float lit = mix(1.0, mix(fade_floor, fade_peak, smoothstep(fade_top, fade_bottom, f.r)), show_fade);
	vec3 smoke_rgb = mix(soot_color, lit_color * flicker, clamp(f.g * lit_amount, 0.0, 1.0)) * lit;

	COLOR = vec4(smoke_rgb * alpha + glow, alpha);
}
