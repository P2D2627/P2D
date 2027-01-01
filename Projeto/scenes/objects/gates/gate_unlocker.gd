@tool
class_name GateUnlocker
extends Node2D

## What opens one or more gates: the man stands by it and presses Use Action (E, Interact).

## The man used it and its gates started to open, or will when its cutscene's camera gets there.
signal activated
## The lesson that its gates shut again on a death was shown: Main saves it.
signal lesson_taught

## The statue's cells: the unlit one, then the flame's.
## Every statue joins it, where Main finds them.
const UNLOCKERS_GROUP: StringName = &"gate_unlockers"
## Marked once a death showed him that an opened gate shuts again.
const LESSON_EVENT: StringName = &"gate_close_taught"
## Seconds after the level comes back before the lesson plays.
const LESSON_DELAY: float = 0.8
const UNLIT_CELL: int = 0
const FIRST_FLAME_CELL: int = 1
## How far round its gates, in px, the cutscene it makes shows; and its times, in seconds.
const SHOT_MARGIN: float = 240.0
const SHOT_TRAVEL_TIME: float = 0.9
const SHOT_HOLD_TIME: float = 1.2
const SHOT_RETURN_TIME: float = 0.9
const SHOT_MOTION_BLUR: float = 0.2
const SHOWN_SLIDE_TIME: float = 1.25
const Scaler = preload("res://scenes/others/text_size/text_scaler.gd")
const MapIcon := preload("res://scenes/screens/level_map/map_icon.gd")

## The gates it opens.
@export var gates: Array[Gate] = []
## What the man presses next to it to use it.
@export var use_action: StringName = &"interact"
## Plays when it is used and its gates are not whole on the screen; with none, it makes one that shows them.
@export var cutscene: CameraCutscene
## Seconds each of the flame's cells shows, once it is used.
@export_range(0.02, 0.5, 0.01, "suffix:s") var flame_frame_time: float = 0.11
@export_group("Map")
@export var map_icon: MapIcon
@export var map_icon_lit: MapIcon

var _is_activated: bool = false
## True while the man is inside its Use Area.
var _player_near: bool = false
## The man inside its Use Area, null when none: held in a talk, his key uses nothing.
var _man: Player = null
## Seconds since it was used, which pick the flame's cell.
var _flame_time: float = 0.0

@onready var _game_state: GameProgress = get_node_or_null(^"/root/GameState") as GameProgress
@onready var _run_stats: GameRunStats = get_node_or_null(^"/root/RunStats") as GameRunStats
@onready var _use_area: Area2D = %UseArea
@onready var _use_key: KeyPrompt = %UseKey
@onready var _statue: Sprite2D = %Statue
## Plays as the man uses it.
@onready var _lever_sound: AudioStreamPlayer2D = %LeverSound


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group(UNLOCKERS_GROUP)


func _ready() -> void:
	set_process(false)
	_show_state()
	if Engine.is_editor_hint():
		set_physics_process(false)
		return
	_use_key.add_child(Scaler.new(_use_key))
	assert(not gates.is_empty(), "GateUnlocker %s: list the gates it opens in Gates." % name)
	assert(InputMap.has_action(use_action), "GateUnlocker %s: Use Action %s is not in the Input Map."
			% [name, use_action])
	_use_area.body_entered.connect(_on_use_area_body_entered)
	_use_area.body_exited.connect(_on_use_area_body_exited)
	if _lesson_is_due():
		# Paused with the level, and counted in physics frames.
		get_tree().create_timer(LESSON_DELAY, false, true).timeout.connect(_teach_that_its_gates_shut)


func _process(delta: float) -> void:
	_flame_time += delta
	_statue.frame = _flame_cell()


func _physics_process(_delta: float) -> void:
	if _player_near and not _is_activated and not _man_is_held() \
			and Input.is_action_just_pressed(use_action):
		activate()


func is_activated() -> bool:
	return _is_activated


## True while the man is close enough to use it, so its key shows.
func is_player_near() -> bool:
	return _player_near


## Uses it, as the man's press of Use Action next to it does: once, its gates open.
func activate() -> void:
	if _is_activated:
		return
	_is_activated = true
	_show_state()
	set_process(true)
	_lever_sound.play()
	activated.emit()
	if _run_stats != null:
		_run_stats.note_gate_opened(str(get_path()))
	if _gates_are_on_the_screen():
		_unlock_gates(SHOWN_SLIDE_TIME)
		return
	if cutscene == null:
		cutscene = _make_cutscene()
	if cutscene != null:
		cutscene.pauses_the_level = true
		cutscene.keep_running.assign(gates.filter(is_instance_valid))
		cutscene.keep_running.append(self)
	if cutscene != null and cutscene.play():
		cutscene.shot_reached.connect(_unlock_gates.bind(SHOWN_SLIDE_TIME).unbind(1), CONNECT_ONE_SHOT)
	else:
		_unlock_gates()


func _gates_are_on_the_screen() -> bool:
	var camera: GameCamera = get_viewport().get_camera_2d() as GameCamera
	var standing: Array = gates.filter(is_instance_valid)
	return (camera != null and not standing.is_empty()
			and standing.all(func(gate: Gate) -> bool: return camera.shows_whole(gate.shut_rect())))


func open_as_before() -> void:
	_is_activated = true
	_show_state()
	set_process(true)
	for gate: Gate in gates:
		if not is_instance_valid(gate):
			continue
		if gate.is_node_ready():
			gate.open_now()
		elif not gate.ready.is_connected(gate.open_now):
			gate.ready.connect(gate.open_now, CONNECT_ONE_SHOT)


## True when a death came after it opened its gates, and no lesson was shown yet.
func _lesson_is_due() -> bool:
	return (_game_state != null and _run_stats != null and not _game_state.has_event(LESSON_EVENT)
			and _run_stats.get_opened_gate() == str(get_path()))


## Its gates show open, then the camera goes to them and they shut: unless they stayed open (Easy).
func _teach_that_its_gates_shut() -> void:
	if not _lesson_is_due():
		return
	if _is_activated:
		# They stayed open (Easy): nothing shut to show.
		_run_stats.forget_opened_gate()
		return
	var lesson: CameraCutscene = _make_cutscene()
	if lesson == null:
		return
	_run_stats.forget_opened_gate()
	for gate: Gate in gates:
		if is_instance_valid(gate):
			gate.open_now()
	lesson.event = LESSON_EVENT
	lesson.pauses_the_level = true
	lesson.keep_running.assign(gates.filter(is_instance_valid))
	lesson.event_marked.connect(lesson_taught.emit)
	lesson.shot_reached.connect(_lock_gates.unbind(1), CONNECT_ONE_SHOT)
	lesson.play()


func _lock_gates() -> void:
	for gate: Gate in gates:
		if is_instance_valid(gate):
			gate.lock(SHOWN_SLIDE_TIME)


## A cutscene that shows its gates, on the level's camera; null with no camera to move.
func _make_cutscene() -> CameraCutscene:
	var camera: GameCamera = get_viewport().get_camera_2d() as GameCamera
	if camera == null or not is_instance_valid(camera.player):
		return null
	var view: Rect2 = Rect2()
	for gate: Gate in gates:
		if is_instance_valid(gate):
			view = gate.shut_rect() if not view.has_area() else view.merge(gate.shut_rect())
	if not view.has_area():
		return null
	var made: CameraCutscene = CameraCutscene.new()
	made.name = &"GateCutscene"
	made.camera = camera
	made.player = camera.player
	made.return_time = SHOT_RETURN_TIME
	made.zoom_out_to_travel = false
	made.motion_blur = SHOT_MOTION_BLUR
	var shot: CameraShot = CameraShot.new()
	shot.travel_time = SHOT_TRAVEL_TIME
	shot.hold_time = SHOT_HOLD_TIME
	shot.keep_zoom = true
	var frame: ReferenceRect = ReferenceRect.new()
	frame.editor_only = true
	shot.add_child(frame)
	made.add_child(shot)
	add_child(made)
	frame.global_position = view.grow(SHOT_MARGIN).position
	frame.size = view.grow(SHOT_MARGIN).size
	return made


func _unlock_gates(seconds: float = 0.0) -> void:
	for gate: Gate in gates:
		if is_instance_valid(gate):
			gate.unlock(seconds)


func _man_is_held() -> bool:
	return is_instance_valid(_man) and _man.is_held_still()


func _on_use_area_body_entered(body: Node2D) -> void:
	if body is Player:
		_man = body as Player
		_player_near = true
		_show_state()


func _on_use_area_body_exited(body: Node2D) -> void:
	if body is Player:
		_player_near = false
		_show_state()


func _show_state() -> void:
	if not is_node_ready():
		return
	_statue.frame = _flame_cell() if _is_activated else UNLIT_CELL
	_use_key.visible = _player_near and not _is_activated


## The flame's cell for the time since it was used, starting over after the last.
func _flame_cell() -> int:
	var flame_cells: int = _statue.hframes - FIRST_FLAME_CELL
	return FIRST_FLAME_CELL + floori(_flame_time / flame_frame_time) % flame_cells
