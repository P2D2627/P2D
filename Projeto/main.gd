extends Node

## The game's root scene, loaded for as long as the game runs.

const Opening = preload("res://scenes/levels/opening/level_opening.gd")
const Lesson = preload("res://scenes/levels/crucifix_lesson/crucifix_lesson.gd")
const Warmup = preload("res://scenes/others/shader_warmup/shader_warmup.gd")
const TalkWarmup = preload("res://scenes/screens/talk_warmup.gd")
const GateCheckpoint = preload("res://scenes/objects/gates/gate_checkpoint.gd")
const LevelMap = preload("res://scenes/screens/level_map/level_map.gd")
const Minimap = preload("res://scenes/screens/level_map/minimap.gd")
const BigMap = preload("res://scenes/screens/level_map/big_map.gd")
const MapLesson = preload("res://scenes/levels/map_lesson/map_lesson.gd")
const MAP_LESSON_SCENE: PackedScene = preload("res://scenes/levels/map_lesson/map_lesson.tscn")
## The feature tag of a build that plays the run's first level alone, as the itch.io one of level
## 1: in its export preset (Features, Custom), so the scene is the same in every build.
const FIRST_LEVEL_ONLY_FEATURE: String = "first_level_only"
const NAME_SETTING: String = "application/config/name"
const VERSION_SETTING: String = "application/config/version"
const MS_PER_SECOND: float = 1000.0

## The levels the main menu offers, in this order: each one a title and a scene.
@export var levels: Array[LevelEntry] = []
## On, the run is its first level alone; a build with FIRST_LEVEL_ONLY_FEATURE turns it on.
@export var first_level_only: bool = false
## Whether a level pauses when the game's window loses the focus, as with Alt+Tab.
@export var pause_on_focus_loss: bool = true
## The time the screen takes to go black at a phase's exit, and again to come back in the next one.
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_time: float = 0.25
## The same between two levels, longer than a phase's: a new level is a new sin, not another room.
@export_range(0.0, 3.0, 0.05, "suffix:s") var level_fade_time: float = 0.6
## The time the screen stays black between two levels, with the next level frozen meanwhile.
@export_range(0.0, 3.0, 0.05, "suffix:s") var level_hold_time: float = 0.8
@export_range(0.0, 3.0, 0.05, "suffix:s") var menu_fade_time: float = 1.0
@export_range(0.0, 3.0, 0.05, "suffix:s") var menu_hold_time: float = 0.8
## The time Quit takes to make the screen black before the game ends, its own.
@export_range(0.15, 1.0, 0.05, "suffix:s") var quit_fade_time: float = 0.25
@export_range(0.5, 6.0, 0.1, "suffix:s") var run_over_time: float = 2.5
@export_range(0.0, 1.5, 0.05, "suffix:s") var run_over_fade_time: float = 0.4
@export var warm_shaders: bool = true
@export var show_loading: bool = true

## What ends the game once Quit has faded the screen out; a test puts its own, so it never closes.
var quit_game: Callable = _end_the_game
var drawn_frame: Signal = RenderingServer.frame_post_draw if Warmup.can_run() else Signal()
var clock: Callable = Time.get_ticks_msec

## The levels the menu shows, in its order: those in levels that have a scene and In Menu on.
var _playable_levels: Array[LevelEntry] = []
## True from a phase's exit, or a menu's way into a level or out of it, until the next screen has
## faded in.
var _changing_phase: bool = false
var _holding_input: bool = false
## True when the window lost the focus during a phase change or with the big map open and has not got
## it back: the game pauses once that is over, so it never runs unseen.
var _unfocused_on_the_way: bool = false
## The slot being played, as Continue, Load or a new game picked it; slot 1 before any did.
var _save_file: SaveFile = SaveSlots.file_of(1)
## True while the level in the slot is part of the saved game: from a new game or from Continue.
var _in_the_run: bool = false
var _run_fallen: bool = false
## True from Quit until the game ends, so a second Quit is ignored.
var _quitting: bool = false
var _black_since: int = 0
var _new_game_difficulty: GameProgress.Difficulty = GameProgress.Difficulty.NORMAL

@onready var _level_slot: Node = %LevelSlot
@onready var _main_menu: MainMenu = %MainMenu
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _fade: ColorRect = %Fade
@onready var _loading: DotsLabel = %Loading
@onready var _run_over: Label = %RunOver
@onready var _save_indicator: SaveIndicator = %SaveIndicator
@onready var _level_map: LevelMap = %LevelMap
@onready var _minimap: Minimap = %Minimap
@onready var _big_map: BigMap = %BigMap
@onready var _progress: GameProgress = get_node(^"/root/GameState") as GameProgress
@onready var _offers: GameOffers = get_node_or_null(^"/root/Offers") as GameOffers
@onready var _run_stats: GameRunStats = get_node_or_null(^"/root/RunStats") as GameRunStats
## The autoload Settings, for the player's Pause when unfocused; null where there is none.
@onready var _settings: GameSettings = get_node_or_null(^"/root/Settings") as GameSettings
@onready var _shader_warmup: Warmup = _add_shader_warmup()


func _ready() -> void:
	print("%s %s" % [ProjectSettings.get_setting(NAME_SETTING), ProjectSettings.get_setting(VERSION_SETTING)])
	if OS.has_feature(FIRST_LEVEL_ONLY_FEATURE):
		first_level_only = true
	var titles: PackedStringArray = []
	var new_games: Array[bool] = []
	for index: int in levels.size():
		var level: LevelEntry = levels[index]
		if level == null or level.scene == null:
			push_warning("Main: entry %d of Levels has no scene, so the menu leaves it out." % index)
			continue
		if not level.in_menu:
			continue
		_playable_levels.append(level)
		titles.append(level.title)
		new_games.append(level.starts_game)
	_main_menu.add_levels(titles, new_games)
	_main_menu.difficulty_chosen.connect(_on_difficulty_chosen)
	_main_menu.level_chosen.connect(_on_level_chosen)
	_main_menu.continue_requested.connect(_on_continue_requested)
	_main_menu.load_slot_chosen.connect(_continue_slot)
	_main_menu.new_game_slot_chosen.connect(_on_new_game_slot_chosen)
	_main_menu.new_game_confirmed.connect(_play_level)
	_main_menu.quit_requested.connect(_on_quit_requested)
	_pause_menu.resume_requested.connect(_resume)
	_pause_menu.main_menu_requested.connect(_on_main_menu_requested)
	_big_map.released.connect(_on_big_map_released)
	_progress.upgrade_granted.connect(_on_upgrade_granted)
	if _offers != null:
		_offers.scene_requested.connect(_on_offer_scene_requested)
		# Deferred, so whoever marks the talk as had on the same answer does it before the save.
		_offers.accepted.connect(_on_offer_answered.bind(true), CONNECT_DEFERRED)
		_offers.refused.connect(_on_offer_answered.bind(false), CONNECT_DEFERRED)
	else:
		push_warning("Main: no autoload Offers, so no offer can change the phase.")
	_show_slots_in_menu()


func _input(_event: InputEvent) -> void:
	if _holding_input:
		get_viewport().set_input_as_handled()


## The Pause action, Esc or Start, pauses a running level and resumes a paused one.
func _unhandled_input(event: InputEvent) -> void:
	if CameraCutscene.holds_the_game(get_tree()) and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
	elif _has_level() and not _changing_phase and event.is_action_pressed(&"pause"):
		if get_tree().paused:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"map") and _can_open_the_map():
		_big_map.open()
		get_tree().paused = true
		get_viewport().set_input_as_handled()


## Closing the window keeps the run's numbers, as Quit does. Losing the focus during a phase change or
## with the big map open pauses once it is over, unless the focus comes back first; Esc, which the
## player sees do nothing in a phase change, is not kept.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not _quitting:
			_record_event(&"game_closed")
		_save_the_run()
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_unfocused_on_the_way = false
	if (what == NOTIFICATION_APPLICATION_FOCUS_OUT and _pauses_when_unfocused()
			and (not get_tree().paused or _big_map.holds_the_game())):
		if _changing_phase or _big_map.holds_the_game():
			_unfocused_on_the_way = true
		elif _has_level():
			_pause()


func is_changing() -> bool:
	return _changing_phase


## Pause On Focus Loss, and the player's Pause when unfocused where there is a Settings.
func _pauses_when_unfocused() -> bool:
	return pause_on_focus_loss and (_settings == null or _settings.is_pause_on_focus_loss_on())


func _can_start_a_level() -> bool:
	return not _changing_phase and not _has_level()


func _on_difficulty_chosen(mode: GameProgress.Difficulty) -> void:
	_new_game_difficulty = mode


## A level outside the run just starts.
func _on_level_chosen(index: int) -> void:
	if not _can_start_a_level():
		return
	if not _playable_levels[index].starts_game:
		_play_level(index, 0)
	elif SaveSlots.has_any():
		_main_menu.choose_new_game_slot(index)
	else:
		_play_level(index, 1)


## A slot with a file in it, even one that can't be read, is replaced only once the player agrees.
func _on_new_game_slot_chosen(index: int, slot: int) -> void:
	if not _can_start_a_level():
		return
	if SaveSlots.summary_of(slot).state == SaveSlots.State.EMPTY:
		_main_menu.ask_difficulty(slot)
	else:
		_main_menu.ask_to_replace_save(slot)


## A level that starts the game is a new run, saved in slot: the state starts over.
func _play_level(index: int, slot: int) -> void:
	if not await _leave_the_menu():
		return
	var entry: LevelEntry = _playable_levels[index]
	_in_the_run = false
	_run_fallen = false
	var mode: GameProgress.Difficulty = _new_game_difficulty
	_new_game_difficulty = GameProgress.Difficulty.NORMAL
	if entry.starts_game:
		_save_file = SaveSlots.file_of(slot)
		_progress.reset()
		_progress.difficulty = mode
		_progress.opening_due = true
		if _run_stats != null:
			_run_stats.reset()
	_level_map.reset()
	_progress.arrival_point = &""
	await _enter_level(entry.scene)
	_in_the_run = entry.starts_game
	await _come_into_the_level(_save(entry.scene.resource_path, _current_phase()))


func _on_continue_requested() -> void:
	_continue_slot(SaveSlots.latest_of(_slot_summaries()))


## Back to slot, at its saved phase, with the state as it was saved; a level done goes on to the next,
## and a game finished in First Level Only stays in the menu.
func _continue_slot(slot: int) -> void:
	if not _can_start_a_level():
		return
	var saved: Dictionary = SaveSlots.file_of(slot).read() if slot != 0 else {}
	var scene: PackedScene = load(saved["scene"]) as PackedScene if not saved.is_empty() else null
	if (scene == null
			or _mark_if_finished(SaveSlots.summary_of(slot)).state != SaveSlots.State.READY):
		_show_slots_in_menu()
		return
	if not await _leave_the_menu():
		return
	_save_file = SaveSlots.file_of(slot)
	_in_the_run = true
	_run_fallen = false
	_progress.from_save(saved["state"])
	if _run_stats != null:
		_run_stats.from_save(_save_file.read_run())
	_level_map.from_save(_save_file.read_maps())
	var scene_path: String = saved["scene"]
	var next: LevelEntry = _next_level_past_done(scene_path)
	if next != null:
		scene_path = next.scene.resource_path
		_progress.arrival_point = &""
	await _enter_level(load(scene_path) as PackedScene)
	await _come_into_the_level(next != null and _save(scene_path, _current_phase()))


func _leave_the_menu() -> bool:
	if _changing_phase:
		return false
	_changing_phase = true
	_holding_input = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	_level_slot.process_mode = Node.PROCESS_MODE_DISABLED
	await _fade_to(1.0, menu_fade_time)
	_loading.visible = show_loading
	return true


func _come_into_the_level(saved: bool) -> void:
	await _wake_the_level(menu_hold_time)
	_loading.hide()
	if saved:
		_save_indicator.show_saved()
	await _come_in(menu_fade_time)


## True once the phase at scene_path and the state are on disk; after a Hardcore death, never.
func _save(scene_path: String, phase: int) -> bool:
	if _run_fallen or not (_in_the_run and _save_file.write(scene_path, _progress.to_save(), phase)):
		return false
	_save_the_run()
	return true


## The run's numbers and maps on disk, beside the save; outside the run, nothing.
func _save_the_run() -> void:
	if _in_the_run and _run_stats != null:
		_save_file.write_run(_run_stats.to_save(), _level_map.to_save())


## A save point of the level in the slot was reached.
func _on_save_point_reached() -> void:
	if GateCheckpoint.is_checkpoint_id(_progress.arrival_point):
		_progress.arrival_point = &""
	_save_the_current_phase()


## A debug key put the level at a phase, as if he had reached its save point: the save keeps that.
func _on_level_jumped_to_phase(phase: int) -> void:
	_save_the_phase(phase)


## The level has something a restart must not take back, as the coins of level 3's last maze.
func _on_level_keep_requested() -> void:
	for level: Node in _level_slot.get_children():
		_save(level.scene_file_path, _current_phase())


## A cutscene that plays once in the game was seen, the level's opening is over.
func _on_cutscene_seen() -> void:
	_save_the_current_phase()


## An upgrade can never be taken back, so the save keeps it at once.
func _on_upgrade_granted(_id: StringName) -> void:
	if not _changing_phase:
		_save_the_current_phase()


## An answer to an offer is a decision, and a decision is kept at once.
func _on_offer_answered(offer: OfferData, accepted: bool) -> void:
	if accepted and offer.effect != null:
		return
	if not _changing_phase:
		_save_the_current_phase()


## Saves the phase in the level slot, as it stands; with no level there, nothing.
func _save_the_current_phase() -> void:
	_save_the_phase(_current_phase())


## Saves the level in the level slot, as it stands, as being in phase; with no level, nothing.
func _save_the_phase(phase: int) -> void:
	for level: Node in _level_slot.get_children():
		if _save(level.scene_file_path, phase):
			_save_indicator.show_saved()


## Tells the menu what each slot holds, with the title of the level each one is in.
func _show_slots_in_menu() -> void:
	var summaries: Array[SaveSlots.Summary] = _slot_summaries()
	var titles: PackedStringArray = []
	for summary: SaveSlots.Summary in summaries:
		titles.append(_title_of(summary.scene))
	_main_menu.set_slots(summaries, titles)


func _slot_summaries() -> Array[SaveSlots.Summary]:
	var all: Array[SaveSlots.Summary] = SaveSlots.summaries()
	for summary: SaveSlots.Summary in all:
		_mark_if_finished(summary)
	return all


func _mark_if_finished(summary: SaveSlots.Summary) -> SaveSlots.Summary:
	if summary.state == SaveSlots.State.READY and _is_played_out(summary):
		summary.state = SaveSlots.State.FINISHED
	return summary


func _is_played_out(summary: SaveSlots.Summary) -> bool:
	if not first_level_only:
		return false
	var entry: LevelEntry = _run_level_at(summary.scene)
	return (entry != null and not entry.done_event.is_empty()
			and summary.events.has(String(entry.done_event)))


## The title of the level whose scene is at scene_path, as Levels names it; empty when none is.
func _title_of(scene_path: String) -> String:
	for entry: LevelEntry in levels:
		if entry != null and entry.scene != null and entry.scene.resource_path == scene_path:
			return entry.title
	return ""


## The phase he is in, as the run's numbers know it; 0 without them.
func _current_phase() -> int:
	return _run_stats.get_phase() if _run_stats != null else 0


## A new copy of scene in the level slot.
func _start_level(scene: PackedScene) -> void:
	var level: Node = scene.instantiate()
	_place_at_the_arrival(level)
	if level is Level:
		(level as Level).restart_requested.connect(_restart_level.bind(level, scene),
				CONNECT_DEFERRED)
		(level as Level).jumped_to_phase.connect(_on_level_jumped_to_phase)
		(level as Level).keep_requested.connect(_on_level_keep_requested)
	else:
		push_warning("Main: %s has no Level script at its root, so it never starts over."
				% scene.resource_path)
	_add_level(level)
	if level is Level and (level as Level).player != null:
		(level as Level).player.died.connect(_on_player_died)


func _enter_level(scene: PackedScene) -> void:
	if drawn_frame.is_null():
		_black_since = clock.call()
		_start_level(scene)
		_main_menu.hide()
		return
	if not _changing_phase:
		await _leave_the_menu()
	await drawn_frame
	_main_menu.hide()
	_level_slot.process_mode = Node.PROCESS_MODE_DISABLED
	_black_since = clock.call()
	if _loading.visible:
		_loading.count_through_a_build()
	_start_level(scene)


func _go_black(time: float = fade_time) -> void:
	await _fade_to(1.0, time)
	if not drawn_frame.is_null():
		await drawn_frame


func _wake_the_level(hold: float = 0.0) -> void:
	if _loading.is_counting_through_a_build():
		await get_tree().process_frame
		_loading.end_the_build()
	await _warm_up()
	if not drawn_frame.is_null():
		await drawn_frame
	var left: float = hold - (clock.call() - _black_since) / MS_PER_SECOND
	if left > 0.0:
		await get_tree().create_timer(left).timeout
		if not drawn_frame.is_null():
			await drawn_frame
	_level_slot.process_mode = Node.PROCESS_MODE_PAUSABLE
	if not drawn_frame.is_null():
		await drawn_frame


func _come_in(time: float = fade_time) -> void:
	if not _changing_phase:
		return
	_loading.hide()
	await _fade_to(0.0, time)
	_end_the_change()


func _warm_up() -> void:
	if not warm_shaders or not _has_level():
		return
	if Warmup.can_run():
		await _shader_warmup.run(_level_slot.get_child(0))
	TalkWarmup.run(self)


func _add_shader_warmup() -> Warmup:
	var warmup := Warmup.new()
	add_child(warmup)
	return warmup


## Before level joins the tree, puts its player on the ArrivalPoint GameState names, or by its gate.
func _place_at_the_arrival(level: Node) -> void:
	var arrival: StringName = _progress.arrival_point
	if arrival.is_empty() or not level is Level:
		return
	var player: Player = (level as Level).player
	var point: ArrivalPoint = ArrivalPoint.find_in(level, arrival)
	var by_a_gate: bool = GateCheckpoint.is_in(level, arrival)
	if GateCheckpoint.is_checkpoint_id(arrival) and not by_a_gate:
		push_warning("Main: %s has no gate %s, so he starts at the last save point."
				% [level.scene_file_path, arrival])
		_progress.arrival_point = &""
		return
	if (point == null and not by_a_gate) or player == null:
		push_warning("Main: %s has no ArrivalPoint %s, so he starts at the phase's start."
				% [level.scene_file_path, arrival])
		return
	if player.get_parent() != level:
		push_warning("Main: the player of %s is not a child of its root, so he starts at the start."
				% level.scene_file_path)
		return
	player.position = _progress.arrival_spot if by_a_gate else point.position_in(level)


## Only while level is still in the slot: had Main Menu taken it out on the same frame.
func _restart_level(level: Node, scene: PackedScene) -> void:
	if not is_instance_valid(level) or level.get_parent() != _level_slot:
		return
	if _ends_the_run(level):
		_end_the_fallen_run()
		return
	_clear_level()
	# The death counts: the numbers go to disk before the save puts the rest back.
	_save_the_run()
	# A death never takes his coins: the ledger goes on as it was.
	var coins: Dictionary = _progress.ledger.to_save()
	_go_back_to_the_save()
	_progress.ledger.from_save(coins)
	_start_level(scene)


func _is_a_hardcore_run() -> bool:
	return _in_the_run and _progress.difficulty == GameProgress.Difficulty.HARDCORE


func _on_player_died() -> void:
	if not _is_a_hardcore_run():
		return
	_run_fallen = true
	_save_the_run()
	if not _save_file.mark_fallen():
		push_warning("Main: the Hardcore run is over, but its save could not be marked fallen.")


func _ends_the_run(level: Node) -> bool:
	if not _is_a_hardcore_run():
		return false
	var player: Player = (level as Level).player if level is Level else null
	return player != null and player.is_dead()


func _end_the_fallen_run() -> void:
	while _changing_phase:
		await get_tree().process_frame
	_changing_phase = true
	_holding_input = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	_level_slot.set_deferred(&"process_mode", Node.PROCESS_MODE_DISABLED)
	_save_the_run()
	_in_the_run = false
	await _fade_to(1.0)
	_clear_level()
	_level_slot.process_mode = Node.PROCESS_MODE_PAUSABLE
	await _show_the_run_over()
	_show_slots_in_menu()
	_main_menu.open()
	await _fade_to(0.0, menu_fade_time)
	_end_the_change()


func _show_the_run_over() -> void:
	_run_over.modulate.a = 0.0
	_run_over.show()
	var tween: Tween = create_tween()
	tween.tween_property(_run_over, ^"modulate:a", 1.0, run_over_fade_time)
	tween.tween_interval(maxf(run_over_time - 2.0 * run_over_fade_time, 0.0))
	tween.tween_property(_run_over, ^"modulate:a", 0.0, run_over_fade_time)
	await tween.finished
	_run_over.hide()


## What the man did since the save is as if he had not done it.
func _go_back_to_the_save() -> void:
	if not _in_the_run:
		return
	var saved: Dictionary = _save_file.read()
	if not saved.is_empty():
		_progress.from_save(saved["state"])


## The next phase starts loading on another thread as the screen goes black.
func _on_phase_exit_reached(next_scene_path: String) -> void:
	if _run_fallen:
		return
	if next_scene_path.is_empty():
		_finish_level()
	else:
		_change_phase(next_scene_path, &"")


## The level's last exit: on to the run's next level behind a longer fade, or back to the main menu.
func _finish_level() -> void:
	if not _has_level():
		return
	var level: Node = _level_slot.get_child(0)
	# Ended while the phase still fades in, as when its lines are skipped at once: it ends after. A
	# level the change took out, as by a second end on the same frame, has ended already.
	while _changing_phase:
		await get_tree().process_frame
	if not is_instance_valid(level) or level.get_parent() != _level_slot:
		return
	_record_event(&"level_finished")
	var current: LevelEntry = _run_level_at(level.scene_file_path)
	if _in_the_run and current == null:
		push_warning(("Main: %s ends the level, but is not one of the run's levels in Levels, so "
				+ "the run goes back to the menu: a level ends in its scene in the list.")
				% level.scene_file_path)
	var next: LevelEntry = _next_level_after(current) if current != null else null
	if next != null:
		await _change_phase(next.scene.resource_path, &"", level_fade_time, level_hold_time)
		return
	# What the level's end marked in GameState, as that it is done, is kept.
	_save_the_current_phase()
	_changing_phase = true
	_holding_input = true
	_level_slot.set_deferred(&"process_mode", Node.PROCESS_MODE_DISABLED)
	await _fade_to(1.0)
	_save_the_run()
	_clear_level()
	_level_slot.process_mode = Node.PROCESS_MODE_PAUSABLE
	_show_slots_in_menu()
	_main_menu.open()
	await _fade_to(0.0)
	_end_the_change()


## An accepted offer, as Lust's shortcut, takes him to the phase at scene_path.
func _on_offer_scene_requested(scene_path: String, arrival: StringName) -> void:
	_change_phase(scene_path, arrival)


## The run's entry of Levels (Starts Game or Continues Run) with the scene at scene_path, or null.
func _run_level_at(scene_path: String) -> LevelEntry:
	for entry: LevelEntry in levels:
		if (entry != null and entry.scene != null and entry.scene.resource_path == scene_path
				and (entry.starts_game or entry.continues_run)):
			return entry
	return null


## The first entry after current with Continues Run; null after the last and in First Level Only.
func _next_level_after(current: LevelEntry) -> LevelEntry:
	if first_level_only:
		return null
	var past_current: bool = false
	for entry: LevelEntry in levels:
		if entry == current:
			past_current = true
		elif past_current and entry != null and entry.scene != null and entry.continues_run:
			return entry
	return null


## The run's level after the one at scene_path once its Done Event is marked in GameState, or null.
func _next_level_past_done(scene_path: String) -> LevelEntry:
	var current: LevelEntry = _run_level_at(scene_path)
	if current == null or current.done_event.is_empty():
		return null
	if not _progress.has_event(current.done_event):
		return null
	return _next_level_after(current)


## The phase at next_scene_path takes the current one's place, behind fade, a black hold and fade.
func _change_phase(next_scene_path: String, arrival: StringName, fade: float = fade_time,
		hold: float = 0.0) -> void:
	if _changing_phase or _run_fallen:
		return
	if ResourceLoader.load_threaded_request(next_scene_path) != OK:
		push_error("Main: the next phase, %s, cannot be loaded." % next_scene_path)
		return
	_changing_phase = true
	_level_slot.set_deferred(&"process_mode", Node.PROCESS_MODE_DISABLED)
	await _go_black(fade)
	_black_since = clock.call()
	var next: PackedScene = ResourceLoader.load_threaded_get(next_scene_path) as PackedScene
	var saved: bool = false
	if next == null:
		push_error("Main: the next phase, %s, is not a scene." % next_scene_path)
	else:
		_clear_level()
		_progress.arrival_point = arrival
		_start_level(next)
		saved = _save(next_scene_path, _current_phase())
	if saved:
		_save_indicator.show_saved()
	await _wake_the_level(hold)
	await _come_in(fade)


## The change is over. The window that lost the focus on the way, and has not got it back, pauses
## the level now in the slot; with none, as with the menu back, it is forgotten.
func _end_the_change() -> void:
	_changing_phase = false
	_holding_input = false
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _unfocused_on_the_way and _has_level() and not get_tree().paused:
		_pause()
	_unfocused_on_the_way = false


## The run's numbers are kept at once; then the screen goes black, in Quit Fade Time.
func _on_quit_requested() -> void:
	if _quitting:
		return
	_quitting = true
	_record_event(&"game_closed")
	_save_the_run()
	get_viewport().gui_release_focus()
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	await _fade_to(1.0, quit_fade_time)
	quit_game.call()


func _end_the_game() -> void:
	get_tree().quit()


func _record_event(event: StringName) -> void:
	if _run_stats != null:
		_run_stats.record_event(event)


func _on_main_menu_requested() -> void:
	if _changing_phase:
		return
	_record_event(&"menu_requested")
	_changing_phase = true
	_holding_input = true
	_level_slot.set_deferred(&"process_mode", Node.PROCESS_MODE_DISABLED)
	await _fade_to(1.0, menu_fade_time)
	_resume()
	_save_the_run()
	_clear_level()
	_level_slot.process_mode = Node.PROCESS_MODE_PAUSABLE
	_show_slots_in_menu()
	_main_menu.open()
	await _fade_to(0.0, menu_fade_time)
	_end_the_change()


## Puts level in the slot and listens to the exits of its phases, to its save points.
func _add_level(level: Node) -> void:
	_level_slot.add_child(level)
	for node: Node in get_tree().get_nodes_in_group(PhaseExit.GROUP):
		if level.is_ancestor_of(node):
			(node as PhaseExit).reached.connect(_on_phase_exit_reached)
	for node: Node in get_tree().get_nodes_in_group(SavePoint.GROUP):
		if level.is_ancestor_of(node):
			(node as SavePoint).reached.connect(_on_save_point_reached)
	for node: Node in get_tree().get_nodes_in_group(GateCheckpoint.GROUP):
		if level.is_ancestor_of(node):
			(node as GateCheckpoint).reached.connect(_save_the_current_phase)
			(node as GateCheckpoint).watch(level as Level)
	for node: Node in get_tree().get_nodes_in_group(CameraCutscene.GROUP):
		if level.is_ancestor_of(node):
			(node as CameraCutscene).event_marked.connect(_on_cutscene_seen)
	for node: Node in get_tree().get_nodes_in_group(GateUnlocker.UNLOCKERS_GROUP):
		if level.is_ancestor_of(node):
			(node as GateUnlocker).lesson_taught.connect(_on_cutscene_seen)
	for node: Node in get_tree().get_nodes_in_group(Opening.GROUP):
		if level.is_ancestor_of(node):
			(node as Opening).finished.connect(_on_cutscene_seen)
	for node: Node in get_tree().get_nodes_in_group(Lesson.GROUP):
		if level.is_ancestor_of(node):
			(node as Lesson).finished.connect(_on_cutscene_seen)
			_teach_the_map(level as Level, node as Lesson)
	for node: Node in get_tree().get_nodes_in_group(TutorialDemon.GROUP):
		if level.is_ancestor_of(node):
			(node as TutorialDemon).met.connect(_on_cutscene_seen)
	_level_map.follow(level as Level)


func _teach_the_map(level: Level, lesson: Lesson) -> void:
	var map_lesson: MapLesson = MAP_LESSON_SCENE.instantiate() as MapLesson
	level.add_child(map_lesson)
	map_lesson.finished.connect(_on_cutscene_seen)
	map_lesson.map_handed_over.connect(_minimap.hand_over)
	map_lesson.teach(level, lesson, _level_map, _big_map)
	if map_lesson.get_stage() != MapLesson.Stage.DONE:
		_minimap.withhold()


## The level leaves the tree at once and is freed at the end of the frame.
func _clear_level() -> void:
	_level_map.let_go()
	for level: Node in _level_slot.get_children():
		_level_slot.remove_child(level)
		level.queue_free()
	if _offers != null:
		_offers.clear()


## The fade to alpha, in time: a phase's Fade Time unless told otherwise.
func _fade_to(alpha: float, time: float = fade_time) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_fade, ^"color:a", alpha, time)
	await tween.finished


func _pause() -> void:
	get_tree().paused = true
	_pause_menu.open()


## The game comes back on the next frame, not on this one.
func _resume() -> void:
	_pause_menu.hide()
	get_tree().set_deferred(&"paused", false)


func _can_open_the_map() -> bool:
	if not _has_level() or _changing_phase or get_tree().paused or not _level_map.is_open() or not _minimap.is_shown():
		return false
	var level: Level = _level_map.get_level()
	return not level.player.is_dead() and not level.is_camera_directed()


func _on_big_map_released() -> void:
	if _unfocused_on_the_way and _has_level() and not _changing_phase:
		_unfocused_on_the_way = false
		_pause()
	else:
		get_tree().set_deferred(&"paused", false)


func _has_level() -> bool:
	return _level_slot.get_child_count() > 0
