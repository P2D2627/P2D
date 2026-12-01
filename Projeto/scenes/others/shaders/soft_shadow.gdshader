shader_type canvas_item;

// A soft dark shadow with no edge, for a rect that holds text: Darkness over the core, the rect less
// Feather on every side, with its corners rounded by Corner, then fading out to nothing at the rect's
// own edge. The fade eases in and out (smoothstep), so neither where it starts nor where it ends shows
// as a line.

// How dark the core is, from 0 to 1.
uniform float darkness : hint_range(0.0, 1.0) = 0.7;
// How far the shadow fades past the core, in px.
uniform float feather : hint_range(0.0, 100.0) = 28.0;
// The rect's size in px; whoever draws it sets it.
uniform vec2 size = vec2(128.0, 64.0);
// The core's corner radius, in px.
uniform float corner : hint_range(0.0, 64.0) = 14.0;

void fragment() {
	vec2 half_core = max(size * 0.5 - vec2(feather), vec2(0.0));
	float radius = min(corner, min(half_core.x, half_core.y));
	vec2 q = abs((UV - 0.5) * size) - (half_core - vec2(radius));
	float outside = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
	COLOR = vec4(0.0, 0.0, 0.0, darkness * (1.0 - smoothstep(0.0, max(feather, 0.001), outside)));
}
