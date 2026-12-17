extends CanvasLayer

signal opened
signal released

const LevelMap := preload("res://scenes/screens/level_map/level_map.gd")
const MapLegend := preload("res://scenes/screens/level_map/map_legend.gd")
const MapSpring := preload("res://scenes/screens/level_map/map_spring.gd")
const MapView := preload("res://scenes/screens/level_map/map_view.gd")
const Minimap := preload("res://scenes/screens/level_map/minimap.gd")
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const OPENS_AND_CLOSES: StringName = &"map"
const ONLY_CLOSES: Array[StringName] = [&"ui_cancel", &"pause"]
const BOTTOM_LEFT: Vector2 = Vector2(0.0, 1.0)
const BOTTOM_RIGHT: Vector2 = Vector2(1.0, 1.0)
const HALFWAY: float = 0.5
const HUSHED_BUS: StringName = &"Ambience"

@export var level_map: LevelMap
@export var minimap: Minimap
@export_group("Opening")
@export_range(0.0, 2.0, 0.05, "suffix:s") var open_time: float = 0.5
@export_range(0.0, 2.0, 0.05, "suffix:s") var close_time: float = 0.4
@export_range(0.0, 2.0, 0.05, "suffix:s") var still_time: float = 0.35
@export_range(0.0, 0.9, 0.05) var words_from: float = 0.5
@export_range(0.0, 0.5, 0.01) var resume_at: float = 0.1
@export_group("Sound")
@export_range(-60.0, 0.0, 0.5, "suffix:dB") var ambience_hush: float = -10.0
@export_group("Looking around")
@export_range(100.0, 3000.0, 10.0, "suffix:px/s") var pan_speed: float = 900.0
@export_range(1.0, 40.0, 0.5) var pan_sharpness: float = 10.0

var _progress: MapSpring = MapSpring.new()
var _is_open: bool = false
var _holds_the_game: bool = false
var _travels: bool = true
var _hears_the_way: bool = false
var _pan: Vector2 = Vector2.ZERO
var _pan_goal: Vector2 = Vector2.ZERO

@onready var _words: Control = %Words
@onready var _legend: MapLegend = %Legend
@onready var _legend_plate: Control = %LegendPlate
@onready var _left: Control = %Left
@onready var _right: Control = %Right
@onready var _feedback: MenuFeedback = %Feedback
@onready var _settings: GameSettings = get_node_or_null(SETTINGS_PATH) as GameSettings


func _ready() -> void:
	_left.add_child(TextScaler.new(_left, BOTTOM_LEFT))
	_right.add_child(TextScaler.new(_right, BOTTOM_RIGHT))
	hide()
	set_process(false)
	if level_map == null or minimap == null:
		push_warning("BigMap: no Level Map or no Minimap, so it never opens; Main's scene gives it both.")
		return
	level_map.closed.connect(_drop)


func _process(delta: float) -> void:
	_progress.goal = 1.0 if _is_open else 0.0
	if _travels:
		_progress.advance(delta, open_time if _is_open else close_time)
	else:
		_progress.walk(delta, still_time)
	if _is_open:
		_look_around(delta)
	_pan = _pan.lerp(_pan_goal, 1.0 - exp(-pan_sharpness * delta))
	_show_progress(_progress.value)
	if _is_open:
		return
	if _holds_the_game and _progress.value <= resume_at:
		_release_the_game()
	if _progress.is_settled():
		_put_away()


func _unhandled_input(event: InputEvent) -> void:
	if not _holds_the_game:
		return
	if event.is_action_pressed(OPENS_AND_CLOSES):
		if _is_open:
			close()
		else:
			open()
	elif ONLY_CLOSES.any(func(action: StringName) -> bool: return event.is_action_pressed(action)):
		close()
	else:
		return
	get_viewport().set_input_as_handled()


func open() -> void:
	if _is_open:
		return
	if _progress.value == 0.0:
		_travels = _settings == null or not _settings.is_reduce_motion_on()
	_is_open = true
	_holds_the_game = true
	_hears_the_way = false
	_write_the_words()
	minimap.hold_over_the_game()
	get_tree().call_group(AmbienceBed.PLAYS_IN_PAUSE_GROUP, &"set_plays_in_pause", true)
	show()
	set_process(true)
	_feedback.play_confirm()
	opened.emit()


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	_feedback.play_back()


func is_open() -> bool:
	return _is_open


func holds_the_game() -> bool:
	return _holds_the_game


func get_growth() -> float:
	if _travels:
		return _progress.value
	return 1.0 if _progress.value > HALFWAY else 0.0


func get_pan() -> Vector2:
	return _pan


func get_legend() -> MapLegend:
	return _legend


func _show_progress(value: float) -> void:
	var growth: float = get_growth()
	var clarity: float = 1.0 if _travels else MapView.smootherstep(absf(value - HALFWAY) / HALFWAY)
	minimap.grow_to(growth, _pan * growth, clarity)
	_words.modulate.a = MapView.smootherstep(maxf(value - words_from, 0.0) / (1.0 - words_from))
	_hush_the_ambience(value)


func _hush_the_ambience(share: float) -> void:
	if _settings != null:
		_settings.hush(HUSHED_BUS, ambience_hush * share)


func _look_around(delta: float) -> void:
	var way: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if way == Vector2.ZERO:
		_hears_the_way = true
	if not _hears_the_way:
		return
	var man: Vector2 = level_map.man_place()
	var known: Rect2 = level_map.get_painted().get_known().expand(man)
	var centre: Vector2 = man + _pan_goal + way * pan_speed * delta / minimap.get_view().cell_size
	_pan_goal = centre.clamp(known.position, known.end) - man


func _write_the_words() -> void:
	_legend.list(minimap.get_marks(), minimap.get_enemies())
	_legend_plate.visible = not _legend.get_names().is_empty()
	for glyph: Node in _words.find_children("*", "PanelContainer", true, false):
		if glyph is PromptGlyph:
			(glyph as PromptGlyph).refresh()


func _release_the_game() -> void:
	_holds_the_game = false
	released.emit()
	get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFERRED, AmbienceBed.PLAYS_IN_PAUSE_GROUP,
			&"set_plays_in_pause", false)


func _put_away() -> void:
	_pan = Vector2.ZERO
	_pan_goal = Vector2.ZERO
	_hush_the_ambience(0.0)
	minimap.give_back()
	hide()
	set_process(false)


func _drop() -> void:
	if not is_processing():
		return
	_is_open = false
	_progress.goal = 0.0
	_progress.settle()
	_put_away()
	if _holds_the_game:
		_release_the_game()
