shader_type canvas_item;

// A dark mist behind a rect that holds text, with no edge and no shape of its own. Over the core, the
// rect less Feather on every side with its corners rounded by Corner, it is at least Darkness, and
// darker by up to Depth where the mist is thick, so the text on it reads as on a plain dark plate. Past
// the core it thins out to nothing by Feather, as smoke: soft puffs taller than wide, from three layers
// of noise, each finer than the last and turned from it so no grid shows, all bent by another noise as
// the menu's smoke is. Where the mist is thick its outline swells, everywhere it wavers, and where it is
// thin it is lighter, all by Ragged; at 0 the fade is even all round. Grain is the puffs' width. Drift
// moves them, rising and curling, by Phase, the seconds the mist has shown, which whoever draws it moves
// on, so the mist holds when the game pauses; Drift 0 holds it still. Seed is where in the noise this
// rect reads, so rects side by side never look alike. Every fade eases (smoothstep): none shows a line.

// How swollen the outline may get where the mist is thickest, as a share of Feather, at full Ragged.
const float SWELL = 0.35;
// How far the outline may waver each way, as a share of Feather, at full Ragged.
const float WAVER = 0.15;
// How long the mist takes to thin out to nothing past its swollen outline, as a share of Feather.
const float THIN_OUT = 0.65;
// How much lighter the mist gets past the core where it is thin, at full Ragged, from 0 to 1.
const float THIN_PATCHES = 0.5;
// How far past the core, as a share of Feather, the outline's waver and the thin patches have come in
// whole; nearer the core, less of them, so the core's own edge holds.
const float WAVER_FROM = 0.3;
const float PATCHES_FROM = 0.5;
// Past this share of Feather whatever mist is left fades out, so it is gone by Feather, the rect's edge.
const float GONE_FROM = 0.7;
// How much taller than wide the puffs are, as smoke rising.
const float RISE_STRETCH = 1.3;
// The noise reads as no mist up to THIN_NOISE and as all of it from THICK_NOISE.
const float THIN_NOISE = 0.25;
const float THICK_NOISE = 0.75;
// The three layers' weights, coarse to fine; they add up to 1.
const vec3 LAYER_WEIGHTS = vec3(0.55, 0.3, 0.15);
// From one layer to the next: twice as fine (1.6² + 1.2² = 2²) and turned 37 degrees.
const mat2 OCTAVE = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6));
// The first layer turned 37 degrees off the screen's axes, so no puff lines up with them.
const mat2 TURN = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
// Where the second and third layers read the noise, away from the first.
const vec2 SECOND_LAYER = vec2(1.7, 9.2);
const vec2 THIRD_LAYER = vec2(8.3, 2.8);
// The bend reads a noise this many times coarser than the puffs, at two places: the second this far
// from the first. They drift apart at BEND_DRIFT puffs for every one the puffs rise.
const float BEND_SCALE = 0.5;
const vec2 SECOND_BEND = vec2(5.2, 0.0);
const vec2 BEND_DRIFT = vec2(0.7, -0.6);
// Which way the puffs drift, in the noise's space, in puffs per Grain of Drift. Turned by TURN and
// stretched by RISE_STRETCH, on the plate they rise up and to the left, about 51 degrees off the
// horizontal, at about 1.4 px/s for each px/s of Drift (11.2 at 8).
const vec2 RISE = vec2(0.2, 1.2);
// The least Feather the fades count, so none is from 0 to 0 when Feather is 0.
const float LEAST_FEATHER = 0.001;

// How dark the core is, at the least, from 0 to 1.
uniform float darkness : hint_range(0.0, 1.0) = 0.7;
// How much darker the core gets where the mist is thick.
uniform float depth : hint_range(0.0, 0.3) = 0.15;
// The furthest the mist reaches past the core, in px.
uniform float feather : hint_range(0.0, 100.0) = 56.0;
// The rect's size in px; whoever draws it sets it.
uniform vec2 size = vec2(128.0, 64.0);
// The core's corner radius, in px; at half the core's height or more, its ends are half circles.
uniform float corner : hint_range(0.0, 64.0) = 64.0;
// The puffs' width, in px.
uniform float grain : hint_range(4.0, 200.0) = 70.0;
// How uneven the mist is, from 0, an even fade all round, to 1.
uniform float ragged : hint_range(0.0, 1.0) = 1.0;
// How fast the puffs drift, in px per second.
uniform float drift : hint_range(0.0, 60.0) = 8.0;
// The seconds the mist has shown; whoever draws it moves it on, and holds it in the pause.
uniform float phase = 0.0;
// How far the bend pushes the puffs, in puffs.
uniform float curl : hint_range(0.0, 2.0) = 0.8;
// Where in the noise this rect reads, in puffs; whoever draws it sets one per rect.
uniform vec2 seed = vec2(0.0);

// A number from 0 to 1 that looks random for each whole point; its numbers only scramble p.
float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Value noise, from 0 to 1, smooth between whole points.
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Three layers of noise, coarse to fine, each turned from the last, from 0 to 1.
float layers(vec2 p) {
	float sum = LAYER_WEIGHTS.x * noise(p);
	p = OCTAVE * p + SECOND_LAYER;
	sum += LAYER_WEIGHTS.y * noise(p);
	p = OCTAVE * p + THIRD_LAYER;
	return sum + LAYER_WEIGHTS.z * noise(p);
}

// How far at is outside a box of half size half_size with corners rounded by radius; under 0 inside.
float rounded_box(vec2 at, vec2 half_size, float radius) {
	vec2 q = abs(at) - (half_size - vec2(radius));
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
}

void fragment() {
	float reach = max(feather, LEAST_FEATHER);
	vec2 at = (UV - 0.5) * size;
	vec2 half_core = max(size * 0.5 - vec2(feather), vec2(0.0));
	float radius = min(corner, min(half_core.x, half_core.y));
	vec2 p = TURN * (at / (grain * vec2(1.0, RISE_STRETCH))) + seed;
	float t = phase * drift / grain;
	vec2 b = p * BEND_SCALE;
	// From -1 to 1 on each axis.
	vec2 bend = 2.0 * vec2(noise(b + vec2(0.0, t * BEND_DRIFT.x)),
			noise(b + SECOND_BEND + vec2(0.0, t * BEND_DRIFT.y))) - 1.0;
	float mist = smoothstep(THIN_NOISE, THICK_NOISE, layers(p + bend * curl + RISE * t));
	float outside = rounded_box(at, half_core, radius);
	// Out from the core the outline wavers, so no stretch of it stays straight; on the core it holds.
	vec2 waver = bend * WAVER * ragged * feather * smoothstep(0.0, WAVER_FROM * reach, outside);
	float edge = rounded_box(at + waver, half_core, radius) - mist * SWELL * ragged * feather;
	float fade = 1.0 - smoothstep(0.0, THIN_OUT * reach, edge);
	float thick = 1.0 - THIN_PATCHES * ragged * (1.0 - mist) * smoothstep(0.0, PATCHES_FROM * reach, outside);
	// Nothing reaches the rect's own edge, however the puffs swell.
	float within = 1.0 - smoothstep(GONE_FROM * reach, reach, outside);
	float core = min(darkness + depth * mist, 1.0);
	COLOR = vec4(0.0, 0.0, 0.0, core * fade * thick * within);
}
