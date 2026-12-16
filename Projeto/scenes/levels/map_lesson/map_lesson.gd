extends Node

signal finished
signal map_handed_over

enum Stage { READY, TALKING, WAITING, LOOKING, DONE }

const BigMap := preload("res://scenes/screens/level_map/big_map.gd")
const Lesson := preload("res://scenes/levels/crucifix_lesson/crucifix_lesson.gd")
const LevelMap := preload("res://scenes/screens/level_map/level_map.gd")
const Solo := preload("res://scenes/levels/solo_talk/solo_talk.gd")
const EVENT: StringName = &"map_lesson"
const SOURCE: StringName = &"map_lesson"
const MAP_ACTION: StringName = &"map"

@export var cue: String = "a_maze"
@export var caption: String = "Press to open the map."
@export_range(0.0, 1100.0, 10.0, "suffix:px") var walk_first: float = 1050.0

var _stage: Stage = Stage.READY
var _level: Level = null
var _lesson: Lesson = null
var _level_map: LevelMap = null
var _solo: Solo = null

@onready var _band: PromptBand = %PromptBand
@onready var _progress: GameProgress = get_node(^"/root/GameState") as GameProgress


func _ready() -> void:
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	if _stage == Stage.WAITING:
		if not _map_has_a_key():
			_stop_waiting()
	elif _he_is_past_the_place():
		if not _he_can_stop():
			return
		if _can_teach():
			_talk()
		else:
			_give_up()
	elif _progress.has_event(Lesson.PASSED_EVENT):
		_give_up()


func teach(level: Level, lesson: Lesson, level_map: LevelMap, big_map: BigMap) -> void:
	if _progress.has_event(EVENT) or _progress.has_event(Lesson.PASSED_EVENT):
		_set_stage(Stage.DONE)
		return
	_level = level
	_lesson = lesson
	_level_map = level_map
	_solo = Solo.new(self, lesson.player, lesson.crucifix, SOURCE)
	big_map.opened.connect(_on_map_opened)
	big_map.released.connect(_on_map_released)
	set_physics_process(true)
	if lesson.get_stage() == Lesson.Stage.DONE:
		_wait_for_him()
	else:
		lesson.stage_changed.connect(_on_lesson_stage_changed)


func get_stage() -> Stage:
	return _stage


func get_band() -> PromptBand:
	return _band


func frames_its_own_talks() -> bool:
	return true


func _set_stage(stage: Stage) -> void:
	_stage = stage
	set_physics_process(stage == Stage.WAITING)


func _wait_for_him() -> void:
	for dog: Demon in _dogs():
		dog.keep_from_noticing(SOURCE)


func _he_is_past_the_place() -> bool:
	return (_lesson.get_stage() == Lesson.Stage.DONE
			and _lesson.player.global_position.x >= _lesson.global_position.x + walk_first)


func _he_can_stop() -> bool:
	var man: Player = _lesson.player
	return man.is_on_floor() and not man.is_dead() and not _level.is_camera_directed()


func _can_teach() -> bool:
	return _level_map.is_open() and _map_has_a_key()


func _map_has_a_key() -> bool:
	return PromptGlyph.key_text(MAP_ACTION) != PromptGlyph.NO_KEY_TEXT


func _talk() -> void:
	_set_stage(Stage.TALKING)
	_solo.hold()
	if not await _solo.talk(_lesson.balloon_scene, _lesson.dialogue_resource, cue, _lesson.next_action):
		return
	get_tree().call_group(DialogueBalloon.TALK_WATCHERS, &"release_bars", SOURCE)
	_set_stage(Stage.WAITING)
	_band.show_hint([MAP_ACTION], caption)
	map_handed_over.emit()


func _give_up() -> void:
	_set_stage(Stage.DONE)
	_let_the_dogs_notice()
	map_handed_over.emit()


func _stop_waiting() -> void:
	_set_stage(Stage.DONE)
	_band.clear()
	if await _solo.let_go():
		_let_the_dogs_notice()


func _let_the_dogs_notice() -> void:
	for dog: Demon in _dogs():
		dog.let_notice(SOURCE)


func _dogs() -> Array[Demon]:
	var dogs: Array[Demon] = []
	for node: Node in _level.find_children("*", "CharacterBody2D", true, false):
		if node is Demon:
			dogs.append(node as Demon)
	return dogs


func _on_lesson_stage_changed(stage: Lesson.Stage) -> void:
	if stage == Lesson.Stage.DONE and _stage == Stage.READY:
		_wait_for_him()


func _on_map_opened() -> void:
	if _stage != Stage.WAITING:
		return
	_set_stage(Stage.LOOKING)
	_band.process_mode = Node.PROCESS_MODE_ALWAYS
	_band.clear()


func _on_map_released() -> void:
	if _stage != Stage.LOOKING or not _level_map.is_open():
		return
	if not await _solo.let_go():
		return
	_progress.mark_event(EVENT)
	_set_stage(Stage.DONE)
	_let_the_dogs_notice()
	finished.emit()
