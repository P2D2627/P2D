shader_type canvas_item;
// Unshaded: what it reads from the screen is already lit, and lighting it again would darken it twice.
render_mode unshaded;

// A vent's air: what is behind bends like heat, strands run along it, and its mouth glows before a gust.
// Vertex colour: r across (0 to 1), g along and b the lane's length (px / LENGTH_SCALE), a the strength.

const float LENGTH_SCALE = 8192.0;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform vec4 light_colour : source_color = vec4(1.0);
uniform vec4 body_colour : source_color = vec4(0.8, 0.6, 0.4, 1.0);
uniform vec4 glow_colour : source_color = vec4(1.0, 0.6, 0.3, 1.0);
uniform float body_alpha : hint_range(0.0, 1.0) = 0.05;
uniform float light_alpha : hint_range(0.0, 1.0) = 0.2;
uniform float heat_px : hint_range(0.0, 40.0) = 7.0;
uniform float strand_spacing : hint_range(8.0, 200.0) = 32.0;
// The share of the column's width, on each side, kept free of strands.
uniform float strand_margin : hint_range(0.0, 0.45) = 0.2;
uniform float column_width = 128.0;
// How far the air has moved from the mouth, in px: the script runs it on, and back in while it inhales.
uniform float flow_offset = 0.0;
// The mouth's glow, 0 to 1, and how far up the column it reaches, in px.
uniform float glow = 0.0;
uniform float glow_reach = 160.0;

varying vec4 place;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	place = COLOR;
}

void fragment() {
	float across = place.r;
	float along = place.g * LENGTH_SCALE;
	float lane_length = max(place.b * LENGTH_SCALE, 1.0);
	float strength = place.a;
	float flow = along - flow_offset;
	float edge = smoothstep(0.0, 0.18, across) * smoothstep(1.0, 0.82, across);
	float ends = smoothstep(0.0, 30.0, along) * smoothstep(lane_length, lane_length * 0.75, along);
	// Heat: a slow wobble across, faster ripples along.
	vec2 wobble = vec2(noise(vec2(across * 6.0, flow / 70.0)), noise(vec2(across * 6.0 + 9.0, flow / 90.0))) - 0.5;
	vec2 bend = wobble * heat_px * 2.0 * SCREEN_PIXEL_SIZE * edge * ends * strength;
	vec3 behind = texture(screen_texture, SCREEN_UV + bend).rgb;
	// Strands: only in the middle of the column, so none runs along its sides like a rail.
	float inner = (across - strand_margin) / (1.0 - 2.0 * strand_margin);
	float inner_width = column_width * (1.0 - 2.0 * strand_margin);
	float cells = max(floor(inner_width / strand_spacing), 1.0);
	float cell = floor(clamp(inner, 0.0, 0.999) * cells);
	float centre = 0.5 + (noise(vec2(cell * 7.3, flow / 170.0)) - 0.5) * 0.8;
	float off_px = abs(fract(inner * cells) - centre) * inner_width / cells;
	float inside = step(0.0, inner) * step(inner, 1.0);
	float dash = step(0.38, noise(vec2(cell * 3.1 + 5.0, flow / 160.0))) * inside;
	float body = step(off_px, 4.0) * dash;
	float light = step(off_px, 1.2) * dash;
	vec3 tone = mix(body_colour.rgb, light_colour.rgb, light);
	float alpha = body * mix(body_alpha, light_alpha, light) * edge * ends * strength;
	vec3 colour = mix(behind, tone, alpha);
	// The glow at the mouth, warmest at its middle.
	float near_mouth = (1.0 - smoothstep(0.0, glow_reach, along)) * smoothstep(0.0, 0.5, across) * smoothstep(1.0, 0.5, across);
	colour = mix(colour, glow_colour.rgb, near_mouth * glow * 0.45);
	COLOR = vec4(colour, 1.0);
}
