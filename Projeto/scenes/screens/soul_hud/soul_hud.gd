class_name SoulHud
extends CanvasLayer

## The soul bar in the top left corner: the man's soul (his SP, the life of the game) in the bar, the
## aura in its frame always moving, and the power he has under it, between the arrows that will one
## day choose between powers. For now the power is the crucifix: gold while it can go up, blue with
## the seconds left in red while it cools down, and darkened while something keeps it down, with a
## pulse at each press it refuses then. Once it
## is lost, after the first upgrade, a
## placeholder holds its place until the upgrades have their own art. It only shows: it reads the
## SoulPoints and the Crucifix and changes neither. A talk hides it while the balloon is open; a
## level's opening keeps it hidden from the black to the man's last line, and it fades in after.

## The art's own size, in px: every piece of it is drawn on a canvas of this size, in place.
const ART_SIZE: Vector2 = Vector2(1024.0, 512.0)
## The part of the canvas the art takes, in its px: from the frame's left edge to the bar's end.
const ART_USED: Rect2 = Rect2(38.0, 60.0, 867.0, 395.0)

@export var player: Player
## The crucifix it shows. Without one, or once it is lost, the placeholder shows instead.
@export var crucifix: Crucifix

@export_group("Layout")
## How wide the whole soul bar is on the 1920 px wide screen, in px.
@export_range(200.0, 900.0, 4.0, "suffix:px") var width: float = 440.0:
	set(value):
		width = value
		_lay_out()
## Gap between the soul bar and the screen's top and left edges, in px.
@export var margin: Vector2 = Vector2(32.0, 32.0):
	set(value):
		margin = value
		_lay_out()

@export_group("Look")
## The life, in the middle cyan of the aura.
@export var fill_color: Color = Color("2ee6df"):
	set(value):
		fill_color = value
		if is_node_ready():
			_fill.color = value
## The life missing, behind the filled part of the bar.
@export var empty_color: Color = Color.BLACK:
	set(value):
		empty_color = value
		if is_node_ready():
			_back.color = value
## How fast the aura moves, in frames per second.
@export_range(1.0, 30.0, 1.0, "suffix:fps") var aura_fps: float = 12.0
## The aura's drawings, in order; it loops through them.
@export var aura_frames: Array[Texture2D] = []
@export var cross_ready: Texture2D
@export var cross_spent: Texture2D
## The cross's tint while something keeps the crucifix down, as the lesson does until it is taught,
## or a talk: darker, so the same shape reads as out of reach, with no new colour to learn.
@export var blocked_tint: Color = Color(0.4, 0.4, 0.4)
## How much the dark cross grows, about its centre, when Crucifix is pressed while kept down, with the
## refused sound: the press was heard, and the crucifix cannot go up yet.
@export_range(1.0, 1.5, 0.01) var refuse_pulse_scale: float = 1.15
## Seconds the pulse takes, out and back.
@export_range(0.05, 1.0, 0.01, "suffix:s") var refuse_pulse_time: float = 0.18
## Seconds the bar takes to fade in when the last thing hiding it lets it show, as a level's opening
## when the man is free: about as long as the talk bars take to slide out, so the two read as one.
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_in_time: float = 0.5

var _aura_time: float = 0.0
var _aura_index: int = 0
## The seconds shown in the cooldown, so the text is only rewritten when they change.
var _shown_seconds: int = -1
## True while the cross shows darkened, because something keeps the crucifix down.
var _kept_down: bool = false
## The cross's own scale, the one the pulse starts from and comes back to.
var _cross_rest_scale: Vector2 = Vector2.ONE
var _pulse: Tween
## What keeps the bar hidden, by name, as a level's opening; it fades in once none is left.
var _hidden_by: Dictionary[StringName, bool] = {}
var _fade: Tween

@onready var _art: Control = %Art
@onready var _back: ColorRect = %BarBack
@onready var _fill: ColorRect = %BarFill
@onready var _aura: TextureRect = %Aura
@onready var _cross: TextureRect = %Cross
@onready var _cooldown: Label = %Cooldown
@onready var _placeholder: Control = %Placeholder


func _ready() -> void:
	_lay_out()
	_back.color = empty_color
	_fill.color = fill_color
	if not aura_frames.is_empty():
		_aura.texture = aura_frames[0]
	if is_instance_valid(player) and is_instance_valid(player.soul_points):
		player.soul_points.sp_changed.connect(_on_sp_changed)
		_on_sp_changed(player.soul_points.get_sp(), player.soul_points.get_max_sp())
	_cross_rest_scale = _cross.scale
	if is_instance_valid(crucifix):
		crucifix.refused.connect(_on_refused)
	if not _hidden_by.is_empty():
		_art.modulate.a = 0.0
	_update_power()


func _process(delta: float) -> void:
	_step_aura(delta)
	_update_power()


## The share of the bar filled, from 0 to 1. For the tests.
func get_fill_ratio() -> float:
	return _fill.size.x / _back.size.x


## True while the gold cross shows lit: the crucifix is there, charged and free to go up.
func is_cross_ready() -> bool:
	return _cross.visible and _cross.texture == cross_ready and not _kept_down


## The cooldown's text, empty unless the crucifix is cooling down. For the tests.
func get_cooldown_text() -> String:
	return _cooldown.text if _cooldown.visible else ""


func is_placeholder_shown() -> bool:
	return _placeholder.visible


## How much of the bar shows, from 0 to 1: none while hidden, as in a talk, else its art's opacity.
func get_opacity() -> float:
	return _art.modulate.a if visible else 0.0


## Keeps the bar hidden until release_hidden(source), even while a talk would show it. It may come
## before the bar is ready, as a level's opening asks for it in its own _ready.
func hold_hidden(source: StringName) -> void:
	_hidden_by[source] = true
	if is_node_ready():
		_stop_fade()
		_art.modulate.a = 0.0


## Lets the bar show again: once nothing else keeps it hidden, it fades in over Fade In Time.
func release_hidden(source: StringName) -> void:
	if not _hidden_by.erase(source) or not _hidden_by.is_empty() or not is_node_ready():
		return
	_stop_fade()
	_fade = create_tween()
	_fade.tween_property(_art, ^"modulate:a", 1.0, fade_in_time)


## Scales the art's canvas so its used part is Width wide and puts that part Margin from the corner.
func _lay_out() -> void:
	if not is_node_ready():
		return
	var fit: float = width / ART_USED.size.x
	_art.size = ART_SIZE
	_art.scale = Vector2.ONE * fit
	_art.position = margin - ART_USED.position * fit


func _stop_fade() -> void:
	if is_instance_valid(_fade):
		_fade.kill()


func _step_aura(delta: float) -> void:
	if aura_frames.is_empty():
		return
	_aura_time += delta
	var frame_time: float = 1.0 / aura_fps
	if _aura_time < frame_time:
		return
	_aura_time = fmod(_aura_time, frame_time)
	_aura_index = (_aura_index + 1) % aura_frames.size()
	_aura.texture = aura_frames[_aura_index]


## The power's slot: the crucifix while there is one, gold or blue with its seconds, and darkened while
## something keeps it down; else the placeholder. The colour says the charge and the darkness the block,
## so a block during the cooldown darkens the blue cross and leaves its seconds as they are.
func _update_power() -> void:
	var has_crucifix: bool = is_instance_valid(crucifix) and not crucifix.is_queued_for_deletion()
	_placeholder.visible = not has_crucifix
	_cross.visible = has_crucifix
	var cooling: bool = has_crucifix and crucifix.get_phase() == Crucifix.Phase.COOLDOWN
	_cross.texture = cross_spent if cooling else cross_ready
	_kept_down = has_crucifix and crucifix.is_blocked()
	_cross.modulate = blocked_tint if _kept_down else Color.WHITE
	_cooldown.visible = cooling
	if not cooling:
		_shown_seconds = -1
		return
	var seconds: int = ceili(crucifix.get_cooldown_left())
	if seconds != _shown_seconds:
		_shown_seconds = seconds
		_cooldown.text = str(seconds)


## A press of Crucifix the crucifix refused: while something keeps it down, the dark cross pulses, out
## and back about its centre, with the refused sound the crucifix plays. In the cooldown the seconds
## already say why.
func _on_refused() -> void:
	if not is_instance_valid(crucifix) or not crucifix.is_blocked():
		return
	if is_instance_valid(_pulse):
		_pulse.kill()
	_cross.scale = _cross_rest_scale
	_pulse = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pulse.tween_property(_cross, ^"scale", _cross_rest_scale * refuse_pulse_scale, refuse_pulse_time / 2.0)
	_pulse.tween_property(_cross, ^"scale", _cross_rest_scale, refuse_pulse_time / 2.0)


func _on_sp_changed(current: float, maximum: float) -> void:
	var ratio: float = clampf(current / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	_fill.size.x = _back.size.x * ratio
