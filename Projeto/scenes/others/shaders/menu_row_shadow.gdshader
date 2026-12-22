// The options screen's mark on the selected row: a still shadow of the menu's smoke behind the row,
// near black where it is thickest. The same seamless noise as the menu's smoke (menu_smoke) cuts
// its top and bottom edges and frays its ends, which fade out across, so the row sits in smoke
// rather than in a box. A thin line along the row's foot, in the bone of the interface's text,
// can mark the selection where the dark alone would read too softly; it lies on the shadow, which
// keeps it well past 3:1. The screen draws it only with its Band Line Shown on, off since
// 2026-12-01 as the crosses mark the selection, and never under a tab (Line Shown). Nothing moves
// in it: the menu's smoke already drifts behind. The screen draws it over the band's rect and sets
// Size, that rect in px, as the band jumps to a new selection, and Margin, how far the band
// reaches past its row each way, so the row itself is always covered.
shader_type canvas_item;

// How the noise is read, the same as in the menu's smoke: the bend reads it larger, at a shifted
// place for its second axis; the wisps read it smaller and bend more; the body counts for most.
const float BEND_SCALE = 0.45;
const vec2 BEND_SHIFT = vec2(0.41, 0.17);
const float WISP_SCALE = 2.3;
const float WISP_CURL = 1.5;
const float BODY_SHARE = 0.75;
// The noise values where the smoke goes from thinnest to thickest.
const float SMOKE_FROM = 0.3;
const float SMOKE_TO = 0.7;
// How far the line's edge softens, in px.
const float LINE_SOFTNESS = 1.0;

uniform vec4 shadow_color : source_color = vec4(0.03, 0.025, 0.03, 1.0);
// How opaque the shadow is where the smoke is thickest.
uniform float density : hint_range(0.0, 1.0) = 0.85;
// How opaque it stays where the smoke is thinnest, as a share of Density.
uniform float thinnest : hint_range(0.0, 1.0) = 0.8;
// About how wide one curl of the smoke is, in px.
uniform float curl_size : hint_range(20.0, 600.0) = 220.0;
// How much the first reading of the noise bends the second, as in the menu's smoke.
uniform float curl : hint_range(0.0, 2.0) = 0.7;
// How far in from the band's top and bottom edges the noise eats the shadow, at most, in px; keep it
// under Margin's y less Softness, so the row itself stays covered.
uniform float ragged : hint_range(0.0, 40.0) = 5.0;
// How soft the shadow's top and bottom edges are, in px.
uniform float softness : hint_range(0.5, 20.0) = 2.5;
// How far the noise pushes each end in or out, as a share of Margin's x.
uniform float frayed_ends : hint_range(0.0, 1.0) = 0.8;
uniform vec4 line_color : source_color = vec4(0.93, 0.89, 0.84, 1.0);
// How thick the line is, in px.
uniform float line_width : hint_range(0.0, 8.0) = 2.0;
// Whether the line shows; the screen sets it from its Band Line Shown, and turns it off under a tab.
uniform bool line_shown = false;
// Where the noise is read, so the shadow never matches the smoke behind it.
uniform vec2 offset = vec2(0.37, 0.61);
uniform vec2 size = vec2(800.0, 60.0);
uniform vec2 margin = vec2(44.0, 8.0);
uniform sampler2D noise : repeat_enable, filter_linear;

void fragment() {
	vec2 px = UV * size;
	vec2 p = px / curl_size + offset;
	vec2 bend = vec2(texture(noise, p * BEND_SCALE).r,
			texture(noise, p * BEND_SCALE + BEND_SHIFT).r) - 0.5;
	float body = texture(noise, p + bend * curl).r;
	float wisps = texture(noise, p * WISP_SCALE + bend * curl * WISP_CURL).r;
	float smoke = smoothstep(SMOKE_FROM, SMOKE_TO, mix(wisps, body, BODY_SHARE));
	float from_end = min(px.x, size.x - px.x);
	float across = smoothstep(0.0, margin.x, from_end + (smoke - 0.5) * margin.x * frayed_ends);
	float from_edge = min(px.y, size.y - px.y);
	float down = smoothstep(0.0, softness, from_edge - ragged * (1.0 - smoke));
	float shadow = density * mix(thinnest, 1.0, smoke) * across * down;
	float line = float(line_shown) * (1.0 - smoothstep(line_width * 0.5, line_width * 0.5 + LINE_SOFTNESS,
			abs(px.y - (size.y - margin.y))))
			* smoothstep(0.0, margin.x, from_end);
	COLOR = vec4(mix(shadow_color.rgb, line_color.rgb, line), max(shadow, line));
}
