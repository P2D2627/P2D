class_name PromptBand
extends CanvasLayer

## The tutorial's band at the bottom of the screen.

const GLYPH_SCENE: PackedScene = preload("res://scenes/levels/prompt_glyph.tscn")
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const Scaler = preload("res://scenes/others/text_size/text_scaler.gd")
const Mist = preload("res://scenes/others/mist_plate/mist_plate.gd")

## Space between the plate and the bottom of the screen, in px of the 1920 × 1080 view.
@export_range(0.0, 400.0, 1.0, "suffix:px") var bottom_gap: float = 40.0:
	set(value):
		bottom_gap = value
		if is_node_ready():
			_place_plate()
## How long the band takes to fade in or out, in s.
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_time: float = 0.25

@export_group("Attention")
@export_range(0, 6, 1) var pulse_count: int = 3
@export_range(0.2, 1.5, 0.05, "suffix:s") var pulse_time: float = 0.7
@export_range(0.0, 40.0, 0.5, "suffix:px") var pulse_rise: float = 10.0
@export_range(1.0, 30.0, 0.5, "suffix:s") var idle_repeat_time: float = 8.0

## The actions of the hint it shows; empty with none.
var _actions: Array[StringName] = []
var _held: bool = false
var _fade: Tween
var _pulse_left: float = 0.0
var _idle_time: float = 0.0
var _settings: GameSettings

@onready var _plate: Mist = %Plate
@onready var _row: HBoxContainer = %Row
@onready var _caption: Label = %Caption


func _ready() -> void:
	_place_plate()
	_plate.add_child(Scaler.new(_plate))
	_plate.modulate.a = 0.0
	_plate.hide()
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	set_process(false)


func _process(delta: float) -> void:
	if _keeps_still():
		_pulse_left = 0.0
		offset = Vector2.ZERO
	if _pulse_left > 0.0:
		_pulse_left = maxf(_pulse_left - delta, 0.0)
		var into: float = fposmod(pulse_count * pulse_time - _pulse_left, pulse_time) / pulse_time
		offset.y = -pulse_rise * (0.5 - 0.5 * cos(TAU * into))
		return
	_idle_time += delta
	if _idle_time >= idle_repeat_time:
		_call_attention()


func _input(event: InputEvent) -> void:
	if not is_showing():
		return
	for action: StringName in _actions:
		if event.is_action_pressed(action):
			_idle_time = 0.0
			return


## Shows a hint: a key for each of actions, in that order, and then caption.
func show_hint(actions: Array[StringName], caption: String) -> void:
	for glyph: Node in _row.get_children():
		if glyph is PromptGlyph:
			glyph.queue_free()
	for action: StringName in actions:
		var glyph: PromptGlyph = GLYPH_SCENE.instantiate() as PromptGlyph
		glyph.action = action
		_row.add_child(glyph)
		_row.move_child(glyph, _caption.get_index())
	_actions = actions.duplicate()
	_caption.text = caption
	_fade_to(not _held)
	_follow_showing()


## Gives the hint it shows a new caption and keeps its keys, as when an option changes the text.
func set_caption(caption: String) -> void:
	_caption.text = caption


## Fades the hint out.
func clear() -> void:
	_actions.clear()
	_fade_to(false)
	_follow_showing()


## Held, the band hides, and comes back with the same hint when let go.
func set_held(held: bool) -> void:
	var was_showing: bool = is_showing()
	_held = held
	_fade_to(not held and not _actions.is_empty())
	if is_showing() != was_showing:
		_follow_showing()


## Whether something holds the band hidden.
func is_held() -> bool:
	return _held


## Whether a hint shows, or is fading in, and the band is not held.
func is_showing() -> bool:
	return not _actions.is_empty() and not _held


## The actions of the hint it shows.
func get_actions() -> Array[StringName]:
	return _actions.duplicate()


func get_caption() -> String:
	return _caption.text


## How opaque the plate is drawn now, from 0, hidden, to 1.
func get_drawn_alpha() -> float:
	return _plate.modulate.a if _plate.visible else 0.0


## Where the plate is on the screen.
func get_plate_rect() -> Rect2:
	return _plate.get_global_rect()


## The plate's colour where it is lightest, see-through.
func get_plate_color() -> Color:
	return _plate.get_core_color()


func get_caption_color() -> Color:
	return _caption.get_theme_color(&"font_color")


func _follow_showing() -> void:
	if is_showing():
		_call_attention()
	else:
		_pulse_left = 0.0
		offset = Vector2.ZERO
		set_process(false)


func _call_attention() -> void:
	_idle_time = 0.0
	_pulse_left = 0.0 if _keeps_still() else pulse_count * pulse_time
	set_process(true)


func _keeps_still() -> bool:
	return _settings != null and _settings.is_reduce_motion_on()


## The plate grows up from Bottom Gap above the bottom edge, as wide as its hint.
func _place_plate() -> void:
	_plate.offset_top = -bottom_gap
	_plate.offset_bottom = -bottom_gap


func _fade_to(shown: bool) -> void:
	if _fade != null:
		_fade.kill()
	if shown:
		_plate.show()
	_fade = create_tween()
	_fade.tween_property(_plate, ^"modulate:a", 1.0 if shown else 0.0, fade_time)
	if not shown:
		_fade.tween_callback(_plate.hide)
