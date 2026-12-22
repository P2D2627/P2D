class_name SoulHud
extends CanvasLayer

## The soul bar in the top left corner: the man's soul (his SP, the life of the game) in the bar.

## The art's own size, in px: every piece of it is drawn on a canvas of this size, in place.
const ART_SIZE: Vector2 = Vector2(1024.0, 512.0)
## The part of the canvas the art takes, in its px: from the frame's left edge to the bar's end.
const ART_USED: Rect2 = Rect2(38.0, 60.0, 867.0, 395.0)
const GAME_STATE_PATH: NodePath = ^"/root/GameState"
const SATURATION: StringName = &"saturation"
const LIGHT_STRENGTH: StringName = &"strength"
const LIGHT_MOTION: StringName = &"motion"
const SWAP_POWERS: int = 2
const BarFeedback = preload("res://scenes/screens/soul_hud/soul_bar_feedback.gd")
const BarInk = preload("res://scenes/screens/soul_hud/soul_bar_ink.gd")
const ExtraBar = preload("res://scenes/screens/soul_hud/extra_bar.gd")

@export var player: Player
## The crucifix it shows.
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
## The cross's tint while something keeps the crucifix down, as the grab or a camera scene does.
@export var blocked_tint: Color = Color(0.4, 0.4, 0.4)
## How much the cross grows, about its centre, when Crucifix is pressed while kept down or cooling down.
@export_range(1.0, 1.5, 0.01) var refuse_pulse_scale: float = 1.15
## Seconds the pulse takes, out and back.
@export_range(0.05, 1.0, 0.01, "suffix:s") var refuse_pulse_time: float = 0.18
## Seconds the bar takes to fade in when the last thing hiding it lets it show.
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_in_time: float = 0.5

@export_group("Power")
@export var cross_shown_after: Array[StringName] = [GameProgress.CRUCIFIX_RAISED, CrucifixLesson.EVENT,
		CrucifixLesson.PASSED_EVENT]
@export var cross_centre: Vector2 = Vector2(146.0, 138.0)
@export_range(1.0, 1.5, 0.01) var reveal_scale: float = 1.2
@export_range(0.05, 1.0, 0.01, "suffix:s") var reveal_time: float = 0.3
@export_range(1.0, 1.5, 0.01) var ready_pop_scale: float = 1.2
@export_range(0.05, 1.0, 0.01, "suffix:s") var ready_pop_time: float = 0.22
@export_range(0.0, 1.0, 0.05, "suffix:s") var colour_back_time: float = 0.25
@export_range(0, 10) var tick_from_seconds: int = 3
@export_range(1.0, 2.0, 0.05) var tick_scale: float = 1.3
@export_range(0.05, 0.5, 0.01, "suffix:s") var tick_time: float = 0.2
@export var refuse_flash: Color = Color(1.6, 1.6, 1.6)
## The empty slot's diamond once the demon's stomach can eat, until it has a drawing of its own.
@export var stomach_ready_color: Color = Color(0.59, 0.16, 0.16, 0.92)
## The empty slot's diamond once Asmodeus's charm is charged, until it has a drawing of its own.
@export var charm_ready_color: Color = Color(0.85, 0.32, 0.62, 0.92)
## Each power's drawing in the slot: in its colour when ready, cyan while it digests or recharges.
@export var stomach_icon: Texture2D
@export var stomach_waiting_icon: Texture2D
@export var charm_icon: Texture2D
@export var charm_waiting_icon: Texture2D
## The tint an arrow flashes when its key swaps the power, back to white over Swap Flash Time.
@export var swap_flash_color: Color = Color(1.0, 0.84, 0.45)
@export_range(0.05, 1.0, 0.01, "suffix:s") var swap_flash_time: float = 0.3

@export_group("Cross light")
@export_range(0.0, 3.0, 0.05) var reveal_light_peak: float = 1.0
@export_range(0.0, 3.0, 0.05) var ready_light_peak: float = 0.45
@export_range(0.0, 1.0, 0.01, "suffix:s") var light_rise_time: float = 0.15
@export_range(0.0, 2.0, 0.05, "suffix:s") var reveal_light_hold: float = 0.4
@export_range(0.0, 2.0, 0.05, "suffix:s") var ready_light_hold: float = 0.15
@export_range(0.05, 2.0, 0.05, "suffix:s") var light_fall_time: float = 0.5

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
var _revealed: bool = false
var _reveal_due: bool = false
var _cooling: bool = false
var _progress: GameProgress
var _tick: Tween
var _tint: Tween
var _flash: Tween
var _light: Tween
var _light_strength: float = 0.0
var _light_peak: float = 0.0
## The man's upgrades, shown in the empty slot while theirs is the active power.
var _stomach: Stomach
var _charm: Charm
## The diamond's colour in the scene, while the slot has no power.
var _diamond_color: Color
var _slot_pop: Tween
var _arrow_flash: Tween

@onready var _art: Control = %Art
@onready var _back: ColorRect = %BarBack
@onready var _fill: ColorRect = %BarFill
@onready var _aura: TextureRect = %Aura
@onready var _cross: TextureRect = %Cross
@onready var _cooldown: Label = %Cooldown
@onready var _placeholder: Control = %Placeholder
@onready var _left_arrow: CanvasItem = %LeftArrow
@onready var _right_arrow: CanvasItem = %RightArrow
@onready var _cross_light: ColorRect = %CrossLight
@onready var _bar_feedback: BarFeedback = %BarFeedback
@onready var _bar_ink: BarInk = %BarInk
@onready var _extra_bar: ExtraBar = %ExtraBar
@onready var _diamond: ColorRect = $Art/Placeholder/Diamond
@onready var _mark: Label = $Art/Placeholder/Mark
@onready var _icon: TextureRect = $Art/Placeholder/Icon


func _ready() -> void:
	_lay_out()
	_back.color = empty_color
	_fill.color = fill_color
	if not aura_frames.is_empty():
		_aura.texture = aura_frames[0]
	if is_instance_valid(player) and is_instance_valid(player.soul_points):
		player.soul_points.sp_changed.connect(_on_sp_changed)
		_on_sp_changed(player.soul_points.get_sp(), player.soul_points.get_max_sp())
		_bar_feedback.watch(player.soul_points)
		_bar_ink.watch(player.soul_points)
		_extra_bar.watch(player.soul_points, _back.size.x)
		_stomach = player.get_node_or_null(^"Stomach") as Stomach
		if _stomach != null:
			_stomach.digested.connect(_pop_slot_of.bind(Stomach.UPGRADE))
		_charm = player.get_node_or_null(^"Charm") as Charm
		if _charm != null:
			_charm.recharged.connect(_pop_slot_of.bind(Charm.UPGRADE))
			_charm.refused.connect(_pop_slot_of.bind(Charm.UPGRADE))
		var swap: PowerSwap = player.get_node_or_null(^"PowerSwap") as PowerSwap
		if swap != null:
			swap.swapped.connect(_on_swapped)
	_diamond_color = _diamond.color
	_placeholder.pivot_offset = _placeholder.size / 2.0
	if cross_ready != null:
		_cross.texture = cross_ready
	_cross_rest_scale = _cross.scale
	_centre_cooldown()
	_progress = get_node_or_null(GAME_STATE_PATH) as GameProgress
	_revealed = _progress != null and cross_shown_after.any(_progress.has_event)
	if _progress != null:
		_progress.upgrade_granted.connect(_on_upgrade_granted)
	if is_instance_valid(crucifix):
		crucifix.refused.connect(_on_refused)
		crucifix.raised.connect(_on_raised)
		crucifix.cooldown_started.connect(_on_cooldown_started)
		crucifix.cooldown_finished.connect(_on_cooldown_finished)
		_set_saturation(0.0 if crucifix.get_phase() == Crucifix.Phase.COOLDOWN else 1.0)
	if not _hidden_by.is_empty():
		_art.modulate.a = 0.0
	_show_swap_arrows()
	_update_power()


func _process(delta: float) -> void:
	_step_aura(delta)
	_update_power()


## The share of the bar filled, from 0 to 1.
func get_fill_ratio() -> float:
	return _fill.size.x / _back.size.x


## True while the gold cross shows lit: the crucifix is there, charged and free to go up.
func is_cross_ready() -> bool:
	return _cross.visible and not _cooling and not _kept_down


## The cooldown's text, empty unless the crucifix is cooling down.
func get_cooldown_text() -> String:
	return _cooldown.text if _cooldown.visible else ""


func is_placeholder_shown() -> bool:
	return _placeholder.visible


## The power's drawing in the slot, or null while it shows the diamond.
func get_power_icon() -> Texture2D:
	return _icon.texture if _icon.visible else null


## How much of the bar shows, from 0 to 1: none while hidden, as in a talk, else its art's opacity.
func get_opacity() -> float:
	return _art.modulate.a if visible else 0.0


func get_cross_rest_scale() -> Vector2:
	return _cross_rest_scale


## Keeps the bar hidden until release_hidden(source), even while a talk would show it.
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
	_fade.tween_callback(_play_due_reveal)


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
	if _bar_feedback.reduces_motion():
		_aura_index = 0
		_aura.texture = aura_frames[0]
		return
	_aura_time += delta
	var frame_time: float = 1.0 / aura_fps
	if _aura_time < frame_time:
		return
	_aura_time = fmod(_aura_time, frame_time)
	_aura_index = (_aura_index + 1) % aura_frames.size()
	_aura.texture = aura_frames[_aura_index]


## The power's slot: the crucifix while there is one, gold, or grey with its seconds; with no crucifix,
## the active upgrade, in its colour when ready or grey with the seconds of its digestion or recharge.
func _update_power() -> void:
	var has_crucifix: bool = is_instance_valid(crucifix) and not crucifix.is_queued_for_deletion()
	var active: StringName = _active_power() if not has_crucifix else &""
	var shows_stomach: bool = active == Stomach.UPGRADE and is_instance_valid(_stomach)
	var shows_charm: bool = active == Charm.UPGRADE and is_instance_valid(_charm)
	var has_power: bool = shows_stomach or shows_charm
	var waiting_left: float = 0.0
	if shows_stomach:
		waiting_left = _stomach.get_digest_left()
	elif shows_charm:
		waiting_left = _charm.get_recharge_left()
	var waiting: bool = waiting_left > 0.0
	_placeholder.visible = (_revealed or has_power) and not has_crucifix
	_mark.visible = not has_power
	if has_power and not waiting:
		_diamond.color = stomach_ready_color if shows_stomach else charm_ready_color
	else:
		_diamond.color = _diamond_color
	var icon: Texture2D = null
	if shows_stomach:
		icon = stomach_waiting_icon if waiting else stomach_icon
	elif shows_charm:
		icon = charm_waiting_icon if waiting else charm_icon
	_icon.texture = icon
	_icon.visible = icon != null
	_diamond.visible = icon == null
	_cross.visible = _revealed and has_crucifix
	_cooling = has_crucifix and crucifix.get_phase() == Crucifix.Phase.COOLDOWN
	_kept_down = has_crucifix and crucifix.is_blocked()
	_cross.modulate = blocked_tint if _kept_down else Color.WHITE
	_cooldown.visible = (_cooling and _revealed) or waiting
	if not _cooling and not waiting:
		_shown_seconds = -1
		return
	var seconds: int = ceili(crucifix.get_cooldown_left() if _cooling else waiting_left)
	if seconds != _shown_seconds:
		var ticks: bool = _shown_seconds != -1 and seconds <= tick_from_seconds
		_shown_seconds = seconds
		_cooldown.text = str(seconds)
		if ticks:
			_tick_cooldown()


## A press of Crucifix the crucifix refused, kept down or cooling down: the cross pulses.
func _on_refused() -> void:
	if not is_instance_valid(crucifix):
		return
	if not crucifix.is_blocked() and crucifix.get_phase() != Crucifix.Phase.COOLDOWN:
		return
	if _bar_feedback.reduces_motion():
		_flash_cross()
		return
	_pop_cross(_cross_rest_scale, refuse_pulse_scale, refuse_pulse_time, Tween.TRANS_SINE)


func _on_raised() -> void:
	if _revealed:
		return
	_revealed = true
	_reveal_due = true
	_cross.scale = Vector2.ZERO
	_update_power()
	if _hidden_by.is_empty():
		_play_due_reveal()


func _play_due_reveal() -> void:
	if not _reveal_due:
		return
	_reveal_due = false
	_flare_light(reveal_light_peak, reveal_light_hold)
	if not _bar_feedback.reduces_motion():
		_pop_cross(Vector2.ZERO, reveal_scale, reveal_time, Tween.TRANS_BACK)
		return
	_cross.scale = _cross_rest_scale
	_cross.self_modulate.a = 0.0
	if is_instance_valid(_flash):
		_flash.kill()
	_flash = create_tween()
	_flash.tween_property(_cross, ^"self_modulate:a", 1.0, reveal_time)


func _on_cooldown_started(_duration: float) -> void:
	if is_instance_valid(_tint):
		_tint.kill()
	_set_saturation(0.0)


func _on_cooldown_finished() -> void:
	if is_instance_valid(_tint):
		_tint.kill()
	_tint = create_tween()
	_tint.tween_method(_set_saturation, 0.0, 1.0, colour_back_time)
	if not _revealed:
		return
	_flare_light(ready_light_peak, ready_light_hold)
	if not _bar_feedback.reduces_motion():
		_pop_cross(_cross_rest_scale, ready_pop_scale, ready_pop_time, Tween.TRANS_BACK)


func _flare_light(peak: float, hold: float) -> void:
	var top: float = peak * _bar_feedback.flash_strength()
	if top > 0.0 and top <= _light_peak:
		return
	if is_instance_valid(_light):
		_light.kill()
	var shader: ShaderMaterial = _cross_light.material as ShaderMaterial
	if shader == null or top <= 0.0:
		_light_peak = 0.0
		_set_light(0.0)
		_cross_light.hide()
		return
	shader.set_shader_parameter(LIGHT_MOTION, 0.0 if _bar_feedback.reduces_motion() else 1.0)
	_cross_light.show()
	_light_peak = top
	_light = create_tween().set_trans(Tween.TRANS_SINE)
	_light.tween_method(_set_light, _light_strength, top, light_rise_time).set_ease(Tween.EASE_OUT)
	_light.tween_interval(hold)
	_light.tween_callback(_let_the_light_fall)
	_light.tween_method(_set_light, top, 0.0, light_fall_time).set_ease(Tween.EASE_IN_OUT)
	_light.tween_callback(_cross_light.hide)


func _let_the_light_fall() -> void:
	_light_peak = 0.0


func _set_light(value: float) -> void:
	_light_strength = value
	var shader: ShaderMaterial = _cross_light.material as ShaderMaterial
	if shader != null:
		shader.set_shader_parameter(LIGHT_STRENGTH, value)


func _pop_cross(from: Vector2, peak: float, time: float, trans: Tween.TransitionType) -> void:
	if is_instance_valid(_pulse):
		_pulse.kill()
	_cross.scale = from
	_pulse = create_tween().set_ease(Tween.EASE_OUT)
	_pulse.tween_property(_cross, ^"scale", _cross_rest_scale * peak, time / 2.0).set_trans(trans)
	_pulse.tween_property(_cross, ^"scale", _cross_rest_scale, time / 2.0).set_trans(Tween.TRANS_SINE)


func _active_power() -> StringName:
	return _progress.active_power if _progress != null else &""


## Power's slot pops when it is ready again or refuses, as the cross does, but only while it is the one shown.
func _pop_slot_of(power: StringName) -> void:
	if power == _active_power():
		_pop_slot()


## A swap key: its arrow flashes gold and the slot pops with the power it brought.
func _on_swapped(step: int) -> void:
	var arrow: CanvasItem = _right_arrow if step > 0 else _left_arrow
	if is_instance_valid(_arrow_flash):
		_arrow_flash.kill()
		_left_arrow.modulate = Color.WHITE
		_right_arrow.modulate = Color.WHITE
	arrow.modulate = swap_flash_color
	_arrow_flash = create_tween()
	_arrow_flash.tween_property(arrow, ^"modulate", Color.WHITE, swap_flash_time)
	_pop_slot()


func _pop_slot() -> void:
	if _bar_feedback.reduces_motion():
		return
	if is_instance_valid(_slot_pop):
		_slot_pop.kill()
	_slot_pop = create_tween().set_ease(Tween.EASE_OUT)
	_slot_pop.tween_property(_placeholder, ^"scale", Vector2.ONE * ready_pop_scale, ready_pop_time / 2.0) \
			.set_trans(Tween.TRANS_BACK)
	_slot_pop.tween_property(_placeholder, ^"scale", Vector2.ONE, ready_pop_time / 2.0) \
			.set_trans(Tween.TRANS_SINE)


func _flash_cross() -> void:
	if not _bar_feedback.claim_flash():
		return
	if is_instance_valid(_flash):
		_flash.kill()
	_cross.self_modulate = refuse_flash
	_flash = create_tween()
	_flash.tween_property(_cross, ^"self_modulate", Color.WHITE, refuse_pulse_time)


func _tick_cooldown() -> void:
	if _bar_feedback.reduces_motion():
		return
	if is_instance_valid(_tick):
		_tick.kill()
	_cooldown.scale = Vector2.ONE * tick_scale
	_tick = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tick.tween_property(_cooldown, ^"scale", Vector2.ONE, tick_time)


func _set_saturation(value: float) -> void:
	var shader: ShaderMaterial = _cross.material as ShaderMaterial
	if shader != null:
		shader.set_shader_parameter(SATURATION, value)


func _centre_cooldown() -> void:
	var texture_size: Vector2 = cross_ready.get_size() if cross_ready != null else _cross.size
	var drawn: Vector2 = cross_centre * _cross.size / texture_size
	var centre: Vector2 = _cross.position + _cross.pivot_offset + (drawn - _cross.pivot_offset) * _cross_rest_scale
	_cooldown.pivot_offset = _cooldown.size / 2.0
	_cooldown.position = centre - _cooldown.size / 2.0
	_cross_light.position = centre - _cross_light.size / 2.0


func _show_swap_arrows() -> void:
	var swaps: bool = _progress != null and _progress.count_powers() >= SWAP_POWERS
	_left_arrow.visible = swaps
	_right_arrow.visible = swaps


func _on_upgrade_granted(_id: StringName) -> void:
	_show_swap_arrows()


func _on_sp_changed(current: float, maximum: float) -> void:
	var ratio: float = clampf(current / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	_fill.size.x = _back.size.x * ratio
