class_name ImpDebugView
extends Node2D

## Draws over the room what each greed imp is doing: its state, with "!" before it turns, and its sight, a circle while furious.

## How high above its feet the text sits, in px: over the 56 px body.
const TEXT_HEIGHT: float = 80.0
const FONT_SIZE: int = 26
const OUTLINE_SIZE: int = 6
const LINE_WIDTH: float = 3.0
const CIRCLE_POINTS: int = 48
const TEXT_COLOR: Color = Color(1.0, 1.0, 1.0)
const OUTLINE_COLOR: Color = Color(0.0, 0.0, 0.0)
const SIGHT_COLOR: Color = Color(1.0, 0.25, 0.25, 0.7)
## What LOOK adds to the state: it is about to turn round.
const LOOK_MARK: String = " !"

## The overlay it shows and hides with.
@export var overlay: DebugOverlay
## The imps it shows, set in the room.
@export var imps: Array[Imp] = []

var _state_names: PackedStringArray = []
@onready var _font: Font = ThemeDB.fallback_font


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	z_index = RenderingServer.CANVAS_ITEM_Z_MAX
	_state_names = PackedStringArray(Imp.State.keys())
	if is_instance_valid(overlay):
		overlay.visibility_changed.connect(_on_overlay_visibility_changed)
		_set_shown(overlay.visible)
	else:
		_set_shown(true)


## Draws again on every frame while it shows.
func _process(_delta: float) -> void:
	queue_redraw()


## The text above an imp: its state, and "!" while it is about to turn round.
func get_text(imp: Imp) -> String:
	var text: String = _state_names[imp.get_state()]
	return text + LOOK_MARK if imp.get_state() == Imp.State.LOOK else text


func _draw() -> void:
	for imp: Imp in imps:
		if not is_instance_valid(imp):
			continue
		var sight: Rect2 = imp.get_sight_rect()
		draw_rect(Rect2(to_local(sight.position), sight.size), SIGHT_COLOR, false, LINE_WIDTH)
		if imp.get_state() == Imp.State.FURIOUS:
			draw_arc(to_local(imp.global_position), imp.stats.fury_sight_radius, 0.0, TAU, CIRCLE_POINTS,
					SIGHT_COLOR, LINE_WIDTH)
		var text: String = get_text(imp)
		var width: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		var at: Vector2 = to_local(imp.global_position) - Vector2(width / 2.0, TEXT_HEIGHT)
		draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, OUTLINE_SIZE,
				OUTLINE_COLOR)
		draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, TEXT_COLOR)


func _set_shown(shown: bool) -> void:
	visible = shown
	set_process(shown)


func _on_overlay_visibility_changed() -> void:
	_set_shown(overlay.visible)
