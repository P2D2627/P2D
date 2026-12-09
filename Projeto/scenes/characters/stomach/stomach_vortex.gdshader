shader_type canvas_item;
render_mode unshaded;

// A vortex on the man's belly, drawn on a white quad: arms that spiral in, shrinking and fading with Amount.
uniform vec4 hot_color : source_color = vec4(1.0, 0.54, 0.29, 1.0);
uniform vec4 deep_color : source_color = vec4(0.6, 0.22, 0.05, 1.0);
uniform vec4 ink_color : source_color = vec4(0.16, 0.05, 0.02, 1.0);
// The extra SP left, 0 to 1: its size and its strength.
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float brightness : hint_range(0.0, 1.0) = 1.0;
// Its size at almost no extra SP, as a share of the quad.
uniform float smallest : hint_range(0.0, 1.0) = 0.55;
// Turns per second, inward; 0 holds it still.
uniform float spin = 0.5;
uniform int arms = 3;
uniform float twist = 7.0;
uniform float ink_width : hint_range(0.0, 0.5) = 0.06;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) / mix(smallest, 1.0, amount);
	if (r >= 1.0 || amount <= 0.0) {
		discard;
	}
	float wave = 0.5 + 0.5 * sin(float(arms) * atan(p.y, p.x) + twist * log(max(r, 0.001)) + TIME * TAU * spin);
	float heat = max(wave * wave * wave, clamp(1.0 - r * 3.0, 0.0, 1.0));
	float ink = (1.0 - smoothstep(0.0, ink_width, abs(wave - 0.48))) * step(0.25, r);
	vec3 color = mix(mix(deep_color.rgb, hot_color.rgb, heat), ink_color.rgb, ink);
	COLOR = vec4(color, amount * brightness * pow(1.0 - r, 0.8) * mix(0.35, 1.0, max(heat, ink)));
}
