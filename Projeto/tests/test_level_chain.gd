# Checks the run's climb from one level to the next, in the main scene, with three empty levels. The
# end of a level of the run leads to the next level with Continues Run, behind the level's fade: the
# screen goes black in Level Fade Time, the next one comes in on black, frozen, with the word in
# the corner, for Level Hold Time, and the black lifts in Level Fade Time. The save follows it
# there, with what the run marked and no arrival point; Continue comes back to it, and goes on past
# a level saved done. The end of the last level, of a level whose next levels are off, or of any
# level in a First Level Only build, goes back to the main menu, with what the end marked kept in
# the save; so does the end of a level outside the run, with nothing saved. Two ends at once climb
# one level, and a window that loses the focus on the way pauses the game once the next level is
# in. The main scene's own list climbs Lust, Gluttony and Greed, in that order, each named by its
# title in the save's list, and Lust is done by the event its director marks.
# The tests use a save file of their own.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_level_chain.gd
extends "res://tests/support/menu_test.gd"

const SAVE_PATH: String = "user://test_level_chain.cfg"
const LEVEL_PATHS: PackedStringArray = [
	"res://tests/support/chain/level_a.tscn",
	"res://tests/support/chain/level_b.tscn",
	"res://tests/support/chain/level_c.tscn",
]
const LEVEL_NAMES: Array[StringName] = [&"ChainLevelA", &"ChainLevelB", &"ChainLevelC"]
## The game's own run, as the main scene's Levels has it, and the titles the save's list shows.
const RUN_PATHS: PackedStringArray = [
	"res://scenes/levels/lust/level1_lit.tscn",
	"res://scenes/levels/gluttony/level2_lit.tscn",
	"res://scenes/levels/greed/level3_lit.tscn",
]
const RUN_TITLES: PackedStringArray = ["Level 1: Lust", "Level 2: Gluttony", "Level 3: Greed"]
const DIRECTOR_PATH: String = "res://scenes/characters/demon/asmodeus_director.gd"
const AN_EVENT: StringName = &"an_event"
## What a level's end marks just before it ends, which the save must keep.
const AT_THE_END: StringName = &"at_the_end"
## The event that says A is done, as lust_done says Lust is.
const A_DONE: StringName = &"a_done"
## An ArrivalPoint named before an end, as Lust's director names the tent: the next level starts at
## its start all the same.
const AN_ARRIVAL: StringName = &"an_arrival"
## Physics frames to wait for a level change: both fades and the black between, with room to spare.
const CHANGE_FRAMES: int = 300
## Physics frames to wait for the save's word to go, before a level ends.
const WORD_FRAMES: int = 300
## Physics frames after a level's end in which the save must stay as it was: well inside the fade.
const UNTOUCHED_FRAMES: int = 3
## Frames a fade or the hold may be off by, at 60 frames a second: a tween or a timer ends on a
## frame, and the checks look once per frame.
const FRAME_SLACK: int = 3
## Frames to watch once a change is over, for a second end that would start another.
const AFTER_FRAMES: int = 20


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	results.append(await _the_run_climbs_level_by_level_and_the_save_follows())
	results.append(await _continue_comes_back_to_the_level_reached())
	results.append(await _continue_past_a_level_done_goes_on_to_the_next())
	results.append(await _the_end_of_a_goes_to_the_menu(false, false,
			"Next levels off"))
	results.append(await _the_end_of_a_goes_to_the_menu(true, true,
			"First Level Only, next levels on"))
	results.append(await _a_level_outside_the_run_ends_to_the_menu_and_saves_nothing())
	results.append(await _two_ends_at_once_climb_one_level())
	results.append(await _losing_the_focus_on_the_way_pauses_once_the_level_is_in())
	results.append(await _the_game_s_own_run_goes_lust_gluttony_greed())
	_delete_save()
	_progress().reset()
	_run_stats().reset()
	SaveFile.default_path = ""
	finish(results)


## A, B and C in the run. Each end leads on to the next level, through the level's fade and hold,
## and the next one is saved with what the run marked and no arrival point, though the end named
## one; the end of C goes back to the menu, with C and what its end marked kept in the save.
func _the_run_climbs_level_by_level_and_the_save_follows() -> bool:
	_delete_save()
	var main: Node = await _main_in_a_new_game(_entries(true, true))
	var outcomes: PackedStringArray = []
	var all_good: bool = _is_in(main, 0)
	_progress().mark_event(AN_EVENT)
	for index: int in [1, 2]:
		_progress().arrival_point = AN_ARRIVAL
		var change: Dictionary = await _end_the_level_and_wait_for(main, index)
		var at_it: bool = _saved_scene() == LEVEL_PATHS[index]
		var marked: bool = _saved_events().has(String(AN_EVENT))
		var at_its_start: bool = _saved_arrival().is_empty()
		all_good = all_good and not change.values().has(false) and at_it and marked and at_its_start
		outcomes.append("%s: %s; saved there %s, marked %s, at its start %s"
				% [LEVEL_NAMES[index], change, at_it, marked, at_its_start])
	_progress().mark_event(AT_THE_END)
	if level_in(main) != null:
		_exit_of(level_in(main)).lead_on()
	var to_the_menu: bool = await wait_until(func() -> bool:
		return level_in(main) == null and _menu_shown(main), CHANGE_FRAMES)
	var kept: bool = _saved_scene() == LEVEL_PATHS[2] and _saved_events().has(String(AT_THE_END))
	await remove_main(main)
	_progress().reset()
	return report(all_good and to_the_menu and kept,
			"Climb from %s: %s; the end of C goes to the menu %s, C kept with its end %s"
			% [LEVEL_NAMES[0], "; ".join(outcomes), to_the_menu, kept])


## On to B, then to the menu: Continue brings him back to B.
func _continue_comes_back_to_the_level_reached() -> bool:
	_delete_save()
	var main: Node = await _main_in_a_new_game(_entries(true, true))
	var change: Dictionary = await _end_the_level_and_wait_for(main, 1)
	main.call(&"_on_main_menu_requested")
	await wait_for_the_change(main)
	await process_frame
	_main_menu(main).continue_requested.emit()
	await wait_for_the_change(main)
	var back: bool = await wait_until(func() -> bool: return _is_in(main, 1), CHANGE_FRAMES)
	await remove_main(main)
	_progress().reset()
	return report(change.came_in and back,
			"Continue: on to B %s, then back to B from the menu %s" % [change.came_in, back])


## A saved done, as by a build where it was the run's last or by a quit before its exit led on:
## Continue goes on to B, saved there at its start. Not done, or with no level after it, Continue
## comes back to A.
func _continue_past_a_level_done_goes_on_to_the_next() -> bool:
	var done: Dictionary = await _continue_from_a(true, true)
	var not_done: Dictionary = await _continue_from_a(true, false)
	var no_next: Dictionary = await _continue_from_a(false, true)
	return report(done.into == 1 and done.saved == 1 and done.at_its_start and not_done.into == 0
			and no_next.into == 0,
			("Continue from A saved: done, into B %s, saved at B %s, at its start %s; not done, "
			+ "back to A %s; done with no level after it, back to A %s") % [done.into == 1,
			done.saved == 1, done.at_its_start, not_done.into == 0, no_next.into == 0])


## A's end goes back to the menu, with A and what its end marked kept in the save: with B and C
## off (next_on false), as a build that leaves them out, or in a First Level Only build.
func _the_end_of_a_goes_to_the_menu(next_on: bool, first_level_only: bool, what: String) -> bool:
	_delete_save()
	var main: Node = await _main_in_a_new_game(_entries(true, next_on))
	main.set(&"first_level_only", first_level_only)
	_progress().mark_event(AT_THE_END)
	_exit_of(level_in(main)).lead_on()
	var to_the_menu: bool = await wait_until(func() -> bool:
		return level_in(main) == null and _menu_shown(main), CHANGE_FRAMES)
	var kept: bool = _saved_scene() == LEVEL_PATHS[0] and _saved_events().has(String(AT_THE_END))
	await remove_main(main)
	_progress().reset()
	return report(to_the_menu and kept,
			"%s: the end of A goes to the menu %s, A kept with its end %s"
			% [what, to_the_menu, kept])


## A outside the run, as a room for development, with B and C on after it: its end goes back to the
## menu, and no save is written.
func _a_level_outside_the_run_ends_to_the_menu_and_saves_nothing() -> bool:
	_delete_save()
	var main: Node = await _main_in_a_new_game(_entries(false, true))
	var started: bool = _is_in(main, 0)
	_exit_of(level_in(main)).lead_on()
	var to_the_menu: bool = await wait_until(func() -> bool:
		return level_in(main) == null and _menu_shown(main), CHANGE_FRAMES)
	var nothing_saved: bool = not SaveFile.new().exists()
	await remove_main(main)
	_progress().reset()
	return report(started and to_the_menu and nothing_saved,
			"Outside the run: A starts %s, its end goes to the menu %s, nothing saved %s"
			% [started, to_the_menu, nothing_saved])


## Two ends of A on the same frame, as from two last exits: one climb, to B, and none after it.
func _two_ends_at_once_climb_one_level() -> bool:
	_delete_save()
	var main: Node = await _main_in_a_new_game(_entries(true, true))
	main.call(&"_finish_level")
	main.call(&"_finish_level")
	var into_b: bool = await wait_until(func() -> bool:
		return _is_in(main, 1) and not _changing(main), CHANGE_FRAMES)
	await wait_frames(AFTER_FRAMES)
	var stays: bool = _is_in(main, 1) and not _changing(main)
	await remove_main(main)
	_progress().reset()
	return report(into_b and stays,
			"Two ends of A at once: into B %s, and B stays %s" % [into_b, stays])


## The window loses the focus on the black between A and B: the change goes on, and the game pauses
## once B is in. Lost and got back on the way to C, the game runs on.
func _losing_the_focus_on_the_way_pauses_once_the_level_is_in() -> bool:
	_delete_save()
	var main: Node = await _main_in_a_new_game(_entries(true, true))
	_exit_of(level_in(main)).lead_on()
	await wait_until(func() -> bool: return _is_in(main, 1), CHANGE_FRAMES)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var not_on_the_way: bool = not paused
	var over: bool = await wait_until(func() -> bool: return not _changing(main), CHANGE_FRAMES)
	var paused_once_in: bool = over and paused and _is_in(main, 1)
	main.call(&"_resume")
	await wait_frames(2)
	_exit_of(level_in(main)).lead_on()
	await wait_until(func() -> bool: return _is_in(main, 2), CHANGE_FRAMES)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var over_again: bool = await wait_until(func() -> bool: return not _changing(main),
			CHANGE_FRAMES)
	await wait_frames(2)
	var runs_on: bool = over_again and not paused
	await remove_main(main)
	_progress().reset()
	return report(not_on_the_way and paused_once_in and runs_on,
			("Focus lost on the way: no pause on the way %s, paused once B is in %s; lost and got "
			+ "back on the way to C, runs on %s") % [not_on_the_way, paused_once_in, runs_on])


## The game's own list: a new game starts Lust, its end leads to Gluttony and that one's to Greed,
## each saved there and named in the save's list by its title; the end of Greed goes back to the
## menu. Lust's entry is done by the event its director marks at the end.
func _the_game_s_own_run_goes_lust_gluttony_greed() -> bool:
	_delete_save()
	var main: Node = await new_main()
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	await wait_for_the_change(main)
	var outcomes: PackedStringArray = []
	var all_good: bool = level_in(main) != null and level_in(main).scene_file_path == RUN_PATHS[0]
	var done_by: StringName = _director_s_done_event(level_in(main))
	var done_as_its_director: bool = (not done_by.is_empty()
			and done_by == _done_event_in_levels(main, RUN_PATHS[0]))
	for index: int in range(1, RUN_PATHS.size()):
		main.call(&"_finish_level")
		var came_in: bool = await wait_until(func() -> bool:
			return (level_in(main) != null and level_in(main).scene_file_path == RUN_PATHS[index]
					and is_zero_approx(_fade(main).color.a)), CHANGE_FRAMES)
		var saved: bool = SaveFile.new().read().get("scene", "") == RUN_PATHS[index]
		var title: String = main.call(&"_title_of", RUN_PATHS[index])
		all_good = all_good and came_in and saved and title == RUN_TITLES[index]
		outcomes.append("%s in %s, saved %s, titled \"%s\"" % [RUN_TITLES[index], came_in, saved,
				title])
	main.call(&"_finish_level")
	var to_the_menu: bool = await wait_until(func() -> bool:
		return level_in(main) == null and _menu_shown(main), CHANGE_FRAMES)
	await remove_main(main)
	_progress().reset()
	return report(all_good and done_as_its_director and to_the_menu,
			("The game's run from Lust: %s; the end of Greed goes to the menu %s; Lust's entry "
			+ "done by %s, as its director marks %s") % ["; ".join(outcomes), to_the_menu, done_by,
			done_as_its_director])


## Ends the level in the slot, once the word of the last save has gone, and follows the change to
## the level at index, frame by frame. Gives, by name: the word gone before the end (quiet), the
## save untouched as the screen goes black (the level done is never saved, so Continue never brings
## him back to it), black in Level Fade Time (out), the level in, on black, frozen, the word seen
## while black, black for Level Hold Time (hold), clear again in Level Fade Time (back), and running
## then. With no level in the slot, all false.
func _end_the_level_and_wait_for(main: Node, index: int) -> Dictionary:
	var outcome: Dictionary = {"quiet": false, "untouched": false, "out": false, "came_in": false,
			"on_black": false, "frozen": false, "word": false, "hold": false, "back": false,
			"runs": false}
	if level_in(main) == null:
		return outcome
	var per_second: float = Engine.physics_ticks_per_second
	var fade_frames: int = roundi(float(main.get(&"level_fade_time")) * per_second)
	var hold_frames: int = roundi(float(main.get(&"level_hold_time")) * per_second)
	var indicator: SaveIndicator = main.get_node(^"%SaveIndicator") as SaveIndicator
	outcome.quiet = await wait_until(func() -> bool: return not indicator.is_showing(), WORD_FRAMES)
	var save_before: String = FileAccess.get_file_as_string(SaveSlots.path_of(1))
	_exit_of(level_in(main)).lead_on()
	var frames: int = 0
	while not _is_in(main, index) and frames < CHANGE_FRAMES:
		await physics_frame
		frames += 1
		if frames == UNTOUCHED_FRAMES:
			outcome.untouched = FileAccess.get_file_as_string(SaveSlots.path_of(1)) == save_before
	outcome.came_in = _is_in(main, index)
	if not outcome.came_in:
		return outcome
	outcome.out = absi(frames - fade_frames) <= FRAME_SLACK
	outcome.on_black = is_equal_approx(_fade(main).color.a, 1.0)
	outcome.frozen = not level_in(main).can_process()
	frames = 0
	while is_equal_approx(_fade(main).color.a, 1.0) and frames < CHANGE_FRAMES:
		# The word fades in: it is seen while the screen is still black.
		outcome.word = outcome.word or indicator.is_showing()
		await physics_frame
		frames += 1
	outcome.hold = absi(frames - hold_frames) <= FRAME_SLACK
	frames = 0
	while not is_zero_approx(_fade(main).color.a) and frames < CHANGE_FRAMES:
		await physics_frame
		frames += 1
	outcome.back = absi(frames - fade_frames) <= FRAME_SLACK
	outcome.runs = level_in(main) != null and level_in(main).can_process()
	return outcome


## A new game in A, saved there done (with the end's arrival point, as Lust's director leaves the
## tent) or not, then Continue from the menu, with B and C in the run if next_on. Gives the index of
## the level he comes into (into) and of the one saved (saved), -1 for none, and whether the save
## has no arrival point (at_its_start).
func _continue_from_a(next_on: bool, done: bool) -> Dictionary:
	_delete_save()
	var entries: Array[LevelEntry] = _entries(true, next_on)
	entries[0].done_event = A_DONE
	var main: Node = await _main_in_a_new_game(entries)
	if done:
		_progress().mark_event(A_DONE)
	if done and next_on:
		# Only where he goes on past A: A has no such point to put him at.
		_progress().arrival_point = AN_ARRIVAL
	main.call(&"_save_the_current_phase")
	main.call(&"_on_main_menu_requested")
	await wait_for_the_change(main)
	_progress().reset()
	await process_frame
	_main_menu(main).continue_requested.emit()
	await wait_for_the_change(main)
	await wait_until(func() -> bool: return level_in(main) != null, CHANGE_FRAMES)
	var outcome: Dictionary = {
		"into": LEVEL_NAMES.find(level_in(main).name) if level_in(main) != null else -1,
		"saved": LEVEL_PATHS.find(_saved_scene()),
		"at_its_start": _saved_arrival().is_empty(),
	}
	await remove_main(main)
	_progress().reset()
	return outcome


## A main scene with the entries, in a new game of the first: Enter opens the list, Enter picks it.
func _main_in_a_new_game(entries: Array[LevelEntry]) -> Node:
	var main: Node = await new_main(entries)
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	await wait_for_the_change(main)
	return main


## The three levels, in order: A in the menu, starting the game if starts_game; B and C out of the
## menu, in the run if next_on.
func _entries(starts_game: bool, next_on: bool) -> Array[LevelEntry]:
	var entries: Array[LevelEntry] = []
	for index: int in LEVEL_PATHS.size():
		var entry: LevelEntry = LevelEntry.new()
		entry.title = String(LEVEL_NAMES[index])
		entry.scene = load(LEVEL_PATHS[index]) as PackedScene
		if index == 0:
			entry.starts_game = starts_game
		else:
			entry.in_menu = false
			entry.continues_run = next_on
		entries.append(entry)
	return entries


func _is_in(main: Node, index: int) -> bool:
	return level_in(main) != null and level_in(main).name == LEVEL_NAMES[index]


func _exit_of(level: Node) -> PhaseExit:
	return level.get_node(^"PhaseExit") as PhaseExit


func _fade(main: Node) -> ColorRect:
	return main.get_node(^"%Fade") as ColorRect


func _menu_shown(main: Node) -> bool:
	return (main.get_node(^"%MainMenu") as CanvasLayer).visible


func _main_menu(main: Node) -> MainMenu:
	return main.get_node(^"%MainMenu") as MainMenu


## True from a phase's exit, or a level's end, until the next one is in and the screen clear.
func _changing(main: Node) -> bool:
	return bool(main.get(&"_changing_phase"))


func _saved_scene() -> String:
	return SaveFile.new().read().get("scene", "")


func _saved_events() -> PackedStringArray:
	return SaveFile.new().read().get("state", {}).get("events", PackedStringArray())


## The arrival point in the save; "none" with no save, so an empty one means the save has none.
func _saved_arrival() -> String:
	return SaveFile.new().read().get("state", {}).get("arrival_point", "none")


## The Done Event of the AsmodeusDirector in level; empty with none.
func _director_s_done_event(level: Node) -> StringName:
	if level == null:
		return &""
	var director_script: Script = load(DIRECTOR_PATH) as Script
	for node: Node in level.find_children("*", "", true, false):
		if node.get_script() == director_script:
			return node.get(&"done_event")
	return &""


## The Done Event of the entry of main's Levels with the scene at scene_path; empty with none.
func _done_event_in_levels(main: Node, scene_path: String) -> StringName:
	for entry: LevelEntry in main.get(&"levels"):
		if entry != null and entry.scene != null and entry.scene.resource_path == scene_path:
			return entry.done_event
	return &""


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _run_stats() -> GameRunStats:
	return root.get_node(^"RunStats") as GameRunStats


## Deletes every slot, with its run's numbers and any copy left of them.
func _delete_save() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)
