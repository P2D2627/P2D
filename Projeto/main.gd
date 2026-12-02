extends Node

## The game's root scene, loaded for as long as the game runs. It shows the main menu, puts the
## level the player picks into the level slot, and pauses and resumes it. The menus only say what
## was chosen, through their signals, and this script decides what happens. The scene runs Main
## while the game is paused (process mode Always), so Esc can resume it; the level slot is the part
## that pauses. When the player walks into a phase's exit, the next phase takes the level's place
## behind a fade to black, and so does the phase an accepted shortcut leads to, with the man at its
## ArrivalPoint. An exit with no next phase ends the level: the run goes on to its next level, the
## next entry of Levels with Continues Run, behind a longer fade with a hold on black; past the
## run's last level, or outside the run, it goes back to the main menu. Reaching the end of a phase
## is the game's checkpoint: a new game, each phase change and each SavePoint save, the Save
## Indicator says so, and the menu's Continue comes back there. Until the next save, what the man
## does is as if he had not done it: a death starts the phase over from the save, not only the level
## but GameState too. An accepted upgrade is the exception: it can never be taken back, so it saves
## at once; so does a camera cutscene that plays once in the game, so a death does not show it
## again. A level picked in the menu that does not start the game plays outside the run, with
## nothing saved and nothing put back.
## The run's numbers (RunStats: deaths, time) are the other exception, the other way: a death must
## count, so they are never put back on a death. They are written beside the save on each save, on
## each death, and on leaving for the menu or quitting; Continue reads them, and a new game empties
## them.
## The save is one of three slots (SaveSlots), each with its run's numbers beside it: Continue
## opens the slot played last and Load the slot picked; a new game starts in slot 1 when no slot
## has a file, and otherwise in the slot picked. Every write goes to the slot being played.

const Opening = preload("res://scenes/levels/opening/level_opening.gd")
const Lesson = preload("res://scenes/levels/crucifix_lesson/crucifix_lesson.gd")
## The feature tag of a build that plays the run's first level alone, as the itch.io one of level
## 1: in its export preset (Features, Custom), so the scene is the same in every build.
const FIRST_LEVEL_ONLY_FEATURE: String = "first_level_only"

## The levels the main menu offers, in this order: each one a title and a scene. One left empty, or
## with no scene, stays out of the menu, with a warning; one with In Menu off, as the rooms made for
## development, stays out with none. The run climbs them in this order too (Continues Run), and a
## level's end is found by the scene in the slot: the run's levels are each one scene in the list.
@export var levels: Array[LevelEntry] = []
## On, the run is its first level alone: its end goes back to the main menu, as if no level after
## it had Continues Run. A build with the feature tag FIRST_LEVEL_ONLY_FEATURE turns it on.
@export var first_level_only: bool = false
## Whether a level pauses when the game's window loses the focus, as with Alt+Tab. The player's
## Pause when unfocused, in the autoload Settings, can turn it off too.
@export var pause_on_focus_loss: bool = true
## The time the screen takes to go black at a phase's exit, and again to come back in the next one.
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_time: float = 0.25
## The same between two levels, longer than a phase's: a new level is a new sin, not another room.
@export_range(0.0, 3.0, 0.05, "suffix:s") var level_fade_time: float = 0.6
## The time the screen stays black between two levels, with the save's word, before the next one
## comes in. The next level waits frozen meanwhile, so nothing of it moves unseen.
@export_range(0.0, 3.0, 0.05, "suffix:s") var level_hold_time: float = 0.8
## The time Quit takes to make the screen black before the game ends, its own, so a slower or faster
## phase fade leaves Quit as it is. It starts at 0.15 s, past the choice's longest blow, which Quit
## plays (140 ms, menu_confirm_2.wav), so the window never closes on it; test_main_flow checks it.
@export_range(0.15, 1.0, 0.05, "suffix:s") var quit_fade_time: float = 0.25

## What ends the game once Quit has faded the screen out; a test puts its own, so it never closes.
var quit_game: Callable = _end_the_game

## The levels the menu shows, in its order: those in levels that have a scene and In Menu on.
var _playable_levels: Array[LevelEntry] = []
## True from a phase's exit until the next phase has faded in. Meanwhile the level is frozen and the
## game does not pause.
var _changing_phase: bool = false
## True when the window lost the focus during a phase change and has not got it back: the game
## pauses once the change is over, so the next phase never runs unseen.
var _unfocused_on_the_way: bool = false
## The slot being played, as Continue, Load or a new game picked it; slot 1 before any did.
var _save_file: SaveFile = SaveSlots.file_of(1)
## True while the level in the slot is part of the saved game: from a new game or from Continue.
var _in_the_run: bool = false
## True from Quit until the game ends, so a second Quit is ignored.
var _quitting: bool = false

@onready var _level_slot: Node = %LevelSlot
@onready var _main_menu: MainMenu = %MainMenu
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _fade: ColorRect = %Fade
@onready var _save_indicator: SaveIndicator = %SaveIndicator
@onready var _progress: GameProgress = get_node(^"/root/GameState") as GameProgress
@onready var _offers: GameOffers = get_node_or_null(^"/root/Offers") as GameOffers
@onready var _run_stats: GameRunStats = get_node_or_null(^"/root/RunStats") as GameRunStats
## The autoload Settings, for the player's Pause when unfocused; null where there is none.
@onready var _settings: GameSettings = get_node_or_null(^"/root/Settings") as GameSettings


func _ready() -> void:
	if OS.has_feature(FIRST_LEVEL_ONLY_FEATURE):
		first_level_only = true
	var titles: PackedStringArray = []
	for index: int in levels.size():
		var level: LevelEntry = levels[index]
		if level == null or level.scene == null:
			push_warning("Main: entry %d of Levels has no scene, so the menu leaves it out." % index)
			continue
		if not level.in_menu:
			continue
		_playable_levels.append(level)
		titles.append(level.title)
	_main_menu.add_levels(titles)
	_main_menu.level_chosen.connect(_on_level_chosen)
	_main_menu.continue_requested.connect(_on_continue_requested)
	_main_menu.load_slot_chosen.connect(_continue_slot)
	_main_menu.new_game_slot_chosen.connect(_on_new_game_slot_chosen)
	_main_menu.new_game_confirmed.connect(_play_level)
	_main_menu.quit_requested.connect(_on_quit_requested)
	_pause_menu.resume_requested.connect(_resume)
	_pause_menu.main_menu_requested.connect(_on_main_menu_requested)
	_progress.upgrade_granted.connect(_on_upgrade_granted)
	if _offers != null:
		_offers.scene_requested.connect(_on_offer_scene_requested)
		# Deferred, so whoever marks the talk as had on the same answer does it before the save.
		_offers.accepted.connect(_on_offer_answered.bind(true), CONNECT_DEFERRED)
		_offers.refused.connect(_on_offer_answered.bind(false), CONNECT_DEFERRED)
	else:
		push_warning("Main: no autoload Offers, so no offer can change the phase.")
	_show_slots_in_menu()


## The Pause action, Esc or Start, pauses a running level and resumes a paused one.
func _unhandled_input(event: InputEvent) -> void:
	if _has_level() and not _changing_phase and event.is_action_pressed(&"pause"):
		if get_tree().paused:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()


## Closing the window keeps the run's numbers, as Quit does. Losing the focus during a phase change
## pauses once it is over, unless the focus comes back first; Esc, which the player sees do nothing,
## is not kept.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_the_run()
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_unfocused_on_the_way = false
	if (what == NOTIFICATION_APPLICATION_FOCUS_OUT and _pauses_when_unfocused() and _has_level()
			and not get_tree().paused):
		if _changing_phase:
			_unfocused_on_the_way = true
		else:
			_pause()


## Pause On Focus Loss, and the player's Pause when unfocused where there is a Settings.
func _pauses_when_unfocused() -> bool:
	return pause_on_focus_loss and (_settings == null or _settings.is_pause_on_focus_loss_on())


## A level outside the run just starts. A new game starts in slot 1 when no slot has a file, and
## otherwise the player picks the slot.
func _on_level_chosen(index: int) -> void:
	if not _playable_levels[index].starts_game:
		_play_level(index, 0)
	elif SaveSlots.has_any():
		_main_menu.choose_new_game_slot(index)
	else:
		_play_level(index, 1)


## A slot with a file in it, even one that can't be read, is replaced only once the player agrees.
func _on_new_game_slot_chosen(index: int, slot: int) -> void:
	if SaveSlots.summary_of(slot).state == SaveSlots.State.EMPTY:
		_play_level(index, slot)
	else:
		_main_menu.ask_to_replace_save(slot)


## A level that starts the game is a new run, saved in slot: the state starts over, and so does the
## save. Outside the run, slot is not used. The level goes in before the menu hides, so a level that
## fails to load leaves the menu on screen.
func _play_level(index: int, slot: int) -> void:
	var entry: LevelEntry = _playable_levels[index]
	_in_the_run = entry.starts_game
	if _in_the_run:
		_save_file = SaveSlots.file_of(slot)
		_progress.reset()
		_progress.opening_due = true
		if _run_stats != null:
			_run_stats.reset()
	_progress.arrival_point = &""
	_start_level(entry.scene)
	_main_menu.hide()
	if _save(entry.scene.resource_path, _current_phase()):
		_save_indicator.show_saved()


func _on_continue_requested() -> void:
	_continue_slot(SaveSlots.last_played())


## Back to slot, at its saved phase, with the state as it was saved; from then on the game saves to
## that slot. A save of a level done (its Done Event marked), as from a build where it was the run's
## last, goes on to the run's next level, at its start, and saves there. A save that went bad since
## the menu opened leaves the menu on screen, told what the slots hold now.
func _continue_slot(slot: int) -> void:
	var saved: Dictionary = SaveSlots.file_of(slot).read() if slot != 0 else {}
	if saved.is_empty():
		_show_slots_in_menu()
		return
	_save_file = SaveSlots.file_of(slot)
	_in_the_run = true
	_progress.from_save(saved["state"])
	if _run_stats != null:
		_run_stats.from_save(_save_file.read_run())
	var scene_path: String = saved["scene"]
	var next: LevelEntry = _next_level_past_done(scene_path)
	if next != null:
		scene_path = next.scene.resource_path
		_progress.arrival_point = &""
	_start_level(load(scene_path) as PackedScene)
	_main_menu.hide()
	if next != null and _save(scene_path, _current_phase()):
		_save_indicator.show_saved()


## True once the phase at scene_path and the state are on disk. Outside the run, nothing is saved.
func _save(scene_path: String, phase: int) -> bool:
	if not (_in_the_run and _save_file.write(scene_path, _progress.to_save(), phase)):
		return false
	_save_the_run()
	return true


## The run's numbers on disk, beside the save; outside the run, nothing.
func _save_the_run() -> void:
	if _in_the_run and _run_stats != null:
		_save_file.write_run(_run_stats.to_save())


## A save point of the level in the slot was reached.
func _on_save_point_reached() -> void:
	_save_the_current_phase()


## A debug key put the level at a phase, as if he had reached its save point: the save keeps that,
## so the restart that follows, which goes back to the save, brings him there. The level only jumps
## while it runs, so never while a phase change holds it frozen. The run's numbers only reach the
## phase in the restart, so the save takes it from the jump.
func _on_level_jumped_to_phase(phase: int) -> void:
	_save_the_phase(phase)


## A cutscene that plays once in the game was seen, the level's opening is over, or Velvet's first
## talk, where he gives his name: the save keeps it at once, so a death before the next checkpoint
## does not show it again.
func _on_cutscene_seen() -> void:
	_save_the_current_phase()


## An upgrade can never be taken back, so the save keeps it at once: a death before the next
## checkpoint does not undo it. In a phase change, the next phase's save keeps it.
func _on_upgrade_granted(_id: StringName) -> void:
	if not _changing_phase:
		_save_the_current_phase()


## An answer to an offer is a decision, and a decision is kept at once: quitting after it does not
## bring the talk back. An accepted offer with an effect is kept when the effect comes, after the
## lines, by the upgrade's save or the next phase's: kept before, a quit in between would keep the
## yes without what it gives. In a phase change, the next phase's save keeps it.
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
	var summaries: Array[SaveSlots.Summary] = SaveSlots.summaries()
	var titles: PackedStringArray = []
	for summary: SaveSlots.Summary in summaries:
		titles.append(_title_of(summary.scene))
	_main_menu.set_slots(summaries, titles)


## The title of the level whose scene is at scene_path, as Levels names it; empty when none is.
func _title_of(scene_path: String) -> String:
	for entry: LevelEntry in levels:
		if entry != null and entry.scene != null and entry.scene.resource_path == scene_path:
			return entry.title
	return ""


## The phase he is in, as the run's numbers know it; 0 without them.
func _current_phase() -> int:
	return _run_stats.get_phase() if _run_stats != null else 0


## A new copy of scene in the level slot. When it asks to start over, another new copy takes its
## place at the end of that frame, so nothing of it runs after its own signal (ADR 0026). A level
## without the Level script at its root can't ask, and the warning says so.
func _start_level(scene: PackedScene) -> void:
	var level: Node = scene.instantiate()
	_place_at_the_arrival(level)
	if level is Level:
		(level as Level).restart_requested.connect(_restart_level.bind(level, scene),
				CONNECT_DEFERRED)
		(level as Level).jumped_to_phase.connect(_on_level_jumped_to_phase)
	else:
		push_warning("Main: %s has no Level script at its root, so it never starts over."
				% scene.resource_path)
	_add_level(level)


## Before level joins the tree, puts its player on the ArrivalPoint GameState names, so the camera
## starts there too. With no point named, he stays at the phase's start; with one the phase lacks,
## too, with a warning.
func _place_at_the_arrival(level: Node) -> void:
	var arrival: StringName = _progress.arrival_point
	if arrival.is_empty() or not level is Level:
		return
	var player: Player = (level as Level).player
	var point: ArrivalPoint = ArrivalPoint.find_in(level, arrival)
	if point == null or player == null:
		push_warning("Main: %s has no ArrivalPoint %s, so he starts at the phase's start."
				% [level.scene_file_path, arrival])
		return
	if player.get_parent() != level:
		push_warning("Main: the player of %s is not a child of its root, so he starts at the start."
				% level.scene_file_path)
		return
	player.position = point.position_in(level)


## Only while level is still in the slot: had Main Menu taken it out on the same frame, a level
## would come back behind the menu.
func _restart_level(level: Node, scene: PackedScene) -> void:
	if not is_instance_valid(level) or level.get_parent() != _level_slot:
		return
	_clear_level()
	# The death counts: the numbers go to disk before the save puts the rest back.
	_save_the_run()
	_go_back_to_the_save()
	_start_level(scene)


## What the man did since the save is as if he had not done it.
func _go_back_to_the_save() -> void:
	if not _in_the_run:
		return
	var saved: Dictionary = _save_file.read()
	if not saved.is_empty():
		_progress.from_save(saved["state"])


## The next phase starts loading on another thread as the screen goes black, and is usually loaded
## before it is; if not, the wait happens on the black screen. The level is frozen meanwhile, so the
## player does not move unseen; at the end of the physics step, because the exit says it was reached
## from inside one, and the engine does not let collisions be switched off there. A path that cannot
## load leaves the player in the current phase.
func _on_phase_exit_reached(next_scene_path: String) -> void:
	if next_scene_path.is_empty():
		_finish_level()
	else:
		_change_phase(next_scene_path, &"")


## The level's last exit. With a next level in the run, it takes this one's place behind Level Fade
## Time and Level Hold Time, and the save goes straight to it, with what the end marked: no save of
## the level done, which Continue would bring back to a level with nowhere to go. A window closed
## before the next level is in loses the end, and Continue plays it again from the last save. With
## none, behind the fade to black, the level goes and the main menu comes back; the run's numbers
## are written first, and the save keeps what the end marked, as that the level is done.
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
	_level_slot.set_deferred(&"process_mode", Node.PROCESS_MODE_DISABLED)
	await _fade_to(1.0)
	_save_the_run()
	_clear_level()
	_level_slot.process_mode = Node.PROCESS_MODE_PAUSABLE
	_show_slots_in_menu()
	_main_menu.open()
	await _fade_to(0.0)
	_end_the_change()


## An accepted offer, as Lust's shortcut, takes him to the phase at scene_path, at its ArrivalPoint
## arrival, behind the same fade as a phase's exit.
func _on_offer_scene_requested(scene_path: String, arrival: StringName) -> void:
	_change_phase(scene_path, arrival)


## The entry of Levels with the scene at scene_path that is one of the run's levels: it starts the
## game or has Continues Run on. Null for none, as a room for development or a phase in a scene of
## its own.
func _run_level_at(scene_path: String) -> LevelEntry:
	for entry: LevelEntry in levels:
		if (entry != null and entry.scene != null and entry.scene.resource_path == scene_path
				and (entry.starts_game or entry.continues_run)):
			return entry
	return null


## The run's level after current: the first entry of Levels after it with Continues Run on. Null
## after the run's last level, and in a First Level Only build.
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


## The run's level after the one at scene_path, when that one is done: its Done Event is marked in
## GameState. Null when it is not done, has no Done Event, or has no level after it.
func _next_level_past_done(scene_path: String) -> LevelEntry:
	var current: LevelEntry = _run_level_at(scene_path)
	if current == null or current.done_event.is_empty():
		return null
	if not _progress.has_event(current.done_event):
		return null
	return _next_level_after(current)


## The phase at next_scene_path takes the current one's place, with the man at its ArrivalPoint
## arrival, or at its start if arrival is empty; the save then brings him back there. The screen
## goes black in fade, stays black for hold, with the new phase frozen, and comes back in fade.
func _change_phase(next_scene_path: String, arrival: StringName, fade: float = fade_time,
		hold: float = 0.0) -> void:
	if _changing_phase:
		return
	if ResourceLoader.load_threaded_request(next_scene_path) != OK:
		push_error("Main: the next phase, %s, cannot be loaded." % next_scene_path)
		return
	_changing_phase = true
	_level_slot.set_deferred(&"process_mode", Node.PROCESS_MODE_DISABLED)
	await _fade_to(1.0, fade)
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
	if hold > 0.0:
		await get_tree().create_timer(hold).timeout
	_level_slot.process_mode = Node.PROCESS_MODE_PAUSABLE
	await _fade_to(0.0, fade)
	_end_the_change()


## The change is over. The window that lost the focus on the way, and has not got it back, pauses
## the level now in the slot; with none, as with the menu back, it is forgotten.
func _end_the_change() -> void:
	_changing_phase = false
	if _unfocused_on_the_way and _has_level() and not get_tree().paused:
		_pause()
	_unfocused_on_the_way = false


## The run's numbers are kept at once; then the screen goes black, in Quit Fade Time, so the choice's
## blow is heard and the window closes on black rather than on the lit menu; only then does the game
## end. Meanwhile the menu loses the focus and the fade stops the mouse, so no other option can be
## chosen.
func _on_quit_requested() -> void:
	if _quitting:
		return
	_quitting = true
	_save_the_run()
	get_viewport().gui_release_focus()
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	await _fade_to(1.0, quit_fade_time)
	quit_game.call()


func _end_the_game() -> void:
	get_tree().quit()


func _on_main_menu_requested() -> void:
	_resume()
	_save_the_run()
	_clear_level()
	_show_slots_in_menu()
	_main_menu.open()


## Puts level in the slot and listens to the exits of its phases, to its save points, to its
## cutscenes that play once, to its opening and to Velvet's first talk.
func _add_level(level: Node) -> void:
	_level_slot.add_child(level)
	for node: Node in get_tree().get_nodes_in_group(PhaseExit.GROUP):
		if level.is_ancestor_of(node):
			(node as PhaseExit).reached.connect(_on_phase_exit_reached)
	for node: Node in get_tree().get_nodes_in_group(SavePoint.GROUP):
		if level.is_ancestor_of(node):
			(node as SavePoint).reached.connect(_on_save_point_reached)
	for node: Node in get_tree().get_nodes_in_group(CameraCutscene.GROUP):
		if level.is_ancestor_of(node):
			(node as CameraCutscene).event_marked.connect(_on_cutscene_seen)
	for node: Node in get_tree().get_nodes_in_group(Opening.GROUP):
		if level.is_ancestor_of(node):
			(node as Opening).finished.connect(_on_cutscene_seen)
	for node: Node in get_tree().get_nodes_in_group(Lesson.GROUP):
		if level.is_ancestor_of(node):
			(node as Lesson).finished.connect(_on_cutscene_seen)
	for node: Node in get_tree().get_nodes_in_group(TutorialDemon.GROUP):
		if level.is_ancestor_of(node):
			(node as TutorialDemon).met.connect(_on_cutscene_seen)


## The level leaves the tree at once and is freed at the end of the frame, so the level that comes
## next never shares a frame with it. The offers waiting on it go too: a balloon is part of the
## level, and one freed half way never says its lines are over.
func _clear_level() -> void:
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


## The game comes back on the next frame, not on this one. Resume and B fire on the frame their key
## comes up, which on a quick tap is also the frame it went down, and Jump and Interact read as just
## pressed all through that frame: the player would jump, or interact, as the game came back.
func _resume() -> void:
	_pause_menu.hide()
	get_tree().set_deferred(&"paused", false)


func _has_level() -> bool:
	return _level_slot.get_child_count() > 0
