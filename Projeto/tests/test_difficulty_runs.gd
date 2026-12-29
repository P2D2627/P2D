extends "res://tests/support/menu_test.gd"

const GateCheckpoint = preload("res://scenes/objects/gates/gate_checkpoint.gd")
const SAVE_PATH: String = "user://test_difficulty_runs.cfg"
const TEST_ROOM_PATH: String = "res://scenes/levels/test_room/test_room.tscn"
const LEVEL_1_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const UNLOCKER_PATH: NodePath = ^"GateUnlockers/UnlockerB"
const GATE_PATH: NodePath = ^"Gates/GateB"
const HATCH_PATH: NodePath = ^"Gates/P3Gate1"
const PHASE_2_SAVE_PATH: NodePath = ^"Phase2Save"
const PHASE_3_SAVE_PATH: NodePath = ^"Phase3Save"
const PHASE_2_EVENTS: PackedStringArray = ["tutorial_done", "lust_phase_2_reached"]
const NEAR: float = 24.0
const BY_THE_GATE: float = 192.0
const CUTSCENE_FRAMES: int = 600
const PASS_FRAMES: int = 180
const FAR_ABOVE: float = 960.0
## Frames at a spot, more than the checkpoint's settle time of 0.3 s.
const SETTLE_FRAMES: int = 40


func _initialize() -> void:
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	results.append(await _a_hardcore_death_ends_the_run())
	results.append(await _a_hardcore_death_left_for_the_menu_stays_fallen())
	results.append(await _a_hardcore_restart_with_the_man_alive_goes_on())
	results.append(await _a_save_after_a_hardcore_death_leaves_it_fallen())
	results.append(await _a_hardcore_death_as_the_level_fades_in_stays_black())
	results.append(await _in_easy_passing_a_gate_is_where_he_comes_back())
	results.append(await _in_easy_continue_after_a_gate_is_there())
	results.append(await _in_easy_only_passing_through_the_open_gate_saves())
	results.append(await _in_easy_turning_back_through_the_gate_saves_nothing())
	results.append(await _in_easy_falling_through_a_hatch_saves_as_he_passes())
	results.append(await _in_easy_a_gate_no_longer_there_leaves_him_at_the_save_point())
	results.append(await _in_easy_every_gate_of_the_level_saves_where_he_passes())
	results.append(await _in_normal_passing_a_gate_saves_nothing())
	_delete_slots()
	_progress().reset()
	(root.get_node(^"RunStats") as GameRunStats).reset()
	SaveFile.default_path = ""
	finish(results)


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _delete_slots() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)


func _die(level: Node) -> void:
	((level as Level).player.get_node(^"GrabEscape") as GrabEscape).died.emit()


func _die_and_wait_for_the_new_copy(main: Node) -> Level:
	var level: Node = level_in(main)
	var level_id: int = level.get_instance_id()
	_die(level)
	await wait_until(func() -> bool:
		var now: Node = level_in(main)
		return now != null and now.get_instance_id() != level_id)
	return level_in(main) as Level


func _test_room_levels() -> Array[LevelEntry]:
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Level 1: Lust"
	entry.scene = load(TEST_ROOM_PATH) as PackedScene
	entry.starts_game = true
	var levels: Array[LevelEntry] = [entry]
	return levels


func _start_a_hardcore_game(main: Node) -> void:
	var menu: MainMenu = main.get_node(^"%MainMenu") as MainMenu
	menu.difficulty_chosen.emit(GameProgress.Difficulty.HARDCORE)
	menu.level_chosen.emit(0)


func _main_in_a_hardcore_game() -> Node:
	var main: Node = await new_main(_test_room_levels())
	_start_a_hardcore_game(main)
	await wait_for_the_change(main)
	return main


func _run_over_and_in_the_menu(main: Node) -> bool:
	return await wait_until(func() -> bool:
		return not main.call(&"is_changing") and levels_in(main) == 0)


func _a_hardcore_death_ends_the_run() -> bool:
	_delete_slots()
	var main: Node = await _main_in_a_hardcore_game()
	var in_hardcore: bool = _progress().difficulty == GameProgress.Difficulty.HARDCORE
	var standing: bool = (await player_on_the_floor(main)) != null
	var run_over: Label = main.get_node(^"%RunOver") as Label
	_die(level_in(main))
	var said: bool = await wait_until(run_over.is_visible_in_tree)
	var level_gone: bool = levels_in(main) == 0
	var fallen_at_once: bool = SaveSlots.summary_of(1).state == SaveSlots.State.FALLEN
	var over: bool = await wait_until(func() -> bool: return not main.call(&"is_changing"))
	var menu: MainMenu = main.get_node(^"%MainMenu") as MainMenu
	var back_in_the_menu: bool = (menu.visible and levels_in(main) == 0 and not run_over.visible
			and has_focus(main_menu_node(main, ^"%PlayButton"))
			and not (main_menu_node(main, ^"%ContinueButton") as Control).visible)
	var summary: SaveSlots.Summary = SaveSlots.summary_of(1)
	var kept: bool = (summary.state == SaveSlots.State.FALLEN and summary.deaths == 1
			and summary.difficulty == GameProgress.Difficulty.HARDCORE)
	var slot_says: bool = (main_menu_node(main, ^"%SlotButtons").get_child(0) as Button).text.contains(
			MainMenu.FALLEN_SLOT_TEXT)
	await remove_main(main)
	_delete_slots()
	return report(in_hardcore and standing and said and level_gone and fallen_at_once and over
			and back_in_the_menu and kept and slot_says,
			("Hardcore death: in Hardcore %s, standing %s, the line on black %s with the level gone "
			+ "%s, the slot fallen at once %s, over %s, back in the menu on New Game with no Continue "
			+ "%s, the slot keeps its death %s and says Fallen %s")
			% [in_hardcore, standing, said, level_gone, fallen_at_once, over, back_in_the_menu, kept,
			slot_says])


func _a_hardcore_death_left_for_the_menu_stays_fallen() -> bool:
	_delete_slots()
	var main: Node = await _main_in_a_hardcore_game()
	await player_on_the_floor(main)
	_die(level_in(main))
	main.call(&"_on_main_menu_requested")
	var over: bool = await wait_until(func() -> bool:
		return not main.call(&"is_changing") and levels_in(main) == 0)
	var fallen: bool = SaveSlots.summary_of(1).state == SaveSlots.State.FALLEN
	var no_continue: bool = not (main_menu_node(main, ^"%ContinueButton") as Control).visible
	await remove_main(main)
	_delete_slots()
	return report(over and fallen and no_continue,
			("Hardcore death, then Main Menu before the restart: in the menu %s, the slot fallen %s, "
			+ "no Continue %s") % [over, fallen, no_continue])


func _a_hardcore_restart_with_the_man_alive_goes_on() -> bool:
	_delete_slots()
	var main: Node = await _main_in_a_hardcore_game()
	var first: Node = level_in(main)
	var first_id: int = first.get_instance_id()
	await player_on_the_floor(main)
	(first as Level).restart_requested.emit()
	var again: bool = await wait_until(func() -> bool:
		var now: Node = level_in(main)
		return now != null and now.get_instance_id() != first_id)
	var run_over: Label = main.get_node(^"%RunOver") as Label
	var going_on: bool = (not run_over.visible
			and SaveSlots.summary_of(1).state == SaveSlots.State.READY)
	await remove_main(main)
	_delete_slots()
	return report(again and going_on,
			"Hardcore restart alive, as a debug jump: the level starts over %s, the run goes on %s"
			% [again, going_on])


func _a_save_after_a_hardcore_death_leaves_it_fallen() -> bool:
	_delete_slots()
	var main: Node = await _main_in_a_hardcore_game()
	await player_on_the_floor(main)
	_die(level_in(main))
	main.call(&"_on_cutscene_seen")
	main.call(&"_on_phase_exit_reached", TEST_ROOM_PATH)
	var over: bool = await _run_over_and_in_the_menu(main)
	var fallen: bool = SaveSlots.summary_of(1).state == SaveSlots.State.FALLEN
	var no_continue: bool = not (main_menu_node(main, ^"%ContinueButton") as Control).visible
	await remove_main(main)
	_delete_slots()
	return report(over and fallen and no_continue,
			("Hardcore death, then a save and a phase exit before the restart: the run ends %s, the "
			+ "slot fallen %s, no Continue %s") % [over, fallen, no_continue])


func _a_hardcore_death_as_the_level_fades_in_stays_black() -> bool:
	_delete_slots()
	var main: Node = await new_main(_test_room_levels())
	var fade: ColorRect = main.get_node(^"%Fade") as ColorRect
	var run_over: Label = main.get_node(^"%RunOver") as Label
	_start_a_hardcore_game(main)
	var fading_in: bool = await wait_until(func() -> bool:
		return levels_in(main) == 1 and main.call(&"is_changing") and fade.color.a < 1.0)
	_die(level_in(main))
	var said: bool = await wait_until(run_over.is_visible_in_tree)
	var held: bool = said
	var frames: int = ceili(float(main.get(&"run_over_time")) * Engine.physics_ticks_per_second)
	for frame: int in frames + CHANGE_MARGIN:
		if not run_over.visible:
			break
		held = held and main.call(&"is_changing") and fade.color.a > 0.99
		await physics_frame
	var over: bool = await _run_over_and_in_the_menu(main)
	var fallen: bool = SaveSlots.summary_of(1).state == SaveSlots.State.FALLEN
	await remove_main(main)
	_delete_slots()
	return report(fading_in and said and held and over and fallen,
			("Hardcore death as the level fades in: dead while it fades in %s, the line shown %s on "
			+ "black with the input held all along %s, then the menu %s, the slot fallen %s")
			% [fading_in, said, held, over, fallen])


func _write_phase_2_save(mode: GameProgress.Difficulty, arrival: StringName) -> void:
	_progress().reset()
	_progress().difficulty = mode
	for event: String in PHASE_2_EVENTS:
		_progress().mark_event(StringName(event))
	_progress().arrival_point = arrival
	_progress().arrival_spot = Vector2.ONE if not arrival.is_empty() else Vector2.ZERO
	SaveSlots.file_of(1).write(LEVEL_1_PATH, _progress().to_save(), 2)
	_progress().reset()


func _main_at_phase_2(mode: GameProgress.Difficulty, arrival: StringName = &"") -> Node:
	_delete_slots()
	_write_phase_2_save(mode, arrival)
	return await _continue_level_1()


func _continue_level_1() -> Node:
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Level 1: Lust"
	entry.scene = load(LEVEL_1_PATH) as PackedScene
	entry.starts_game = true
	var levels: Array[LevelEntry] = [entry]
	var main: Node = await new_main(levels)
	(main.get_node(^"%MainMenu") as MainMenu).load_slot_chosen.emit(1)
	await wait_for_the_change(main)
	return main


func _light_gate_b(level: Node) -> bool:
	var unlocker: GateUnlocker = level.get_node(UNLOCKER_PATH) as GateUnlocker
	unlocker.activate()
	var cutscene: CameraCutscene = unlocker.cutscene
	return await wait_until(func() -> bool:
		return ((level.get_node(GATE_PATH) as Gate).is_unlocked()
				and (cutscene == null or not cutscene.is_playing())), CUTSCENE_FRAMES)


func _near(level: Node, spot: Vector2) -> bool:
	return (level as Level).player.global_position.distance_to(spot) < NEAR


func _saved_state() -> Dictionary:
	return SaveSlots.file_of(1).read().get("state", {}) as Dictionary


func _side_of_gate_b(level: Node, shut_at: Vector2) -> float:
	return signf((level as Level).player.global_position.x - shut_at.x)


func _put_by_gate_b(level: Node, shut_at: Vector2, side: float, above: float = 0.0) -> void:
	var player: Player = (level as Level).player
	var gate: Gate = level.get_node(GATE_PATH) as Gate
	var reach: float = (gate.get_node(^"Checkpoint") as GateCheckpoint).reach
	var away: float = gate.width_tiles * Gate.TILE / 2.0 + reach / 2.0
	player.global_position = Vector2(shut_at.x + side * away, shut_at.y - 1.0 - above)
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()


func _pass_gate_b(level: Node, shut_at: Vector2) -> void:
	_put_by_gate_b(level, shut_at, -_side_of_gate_b(level, shut_at))


func _in_easy_passing_a_gate_is_where_he_comes_back() -> bool:
	var main: Node = await _main_at_phase_2(GameProgress.Difficulty.EASY)
	var level: Node = level_in(main)
	var gate: Gate = level.get_node(GATE_PATH) as Gate
	var shut_at: Vector2 = gate.global_position
	var id: StringName = GateCheckpoint.id_of(gate, level)
	var lit: bool = await _light_gate_b(level)
	var lighting_saves_nothing: bool = _saved_state().get("arrival_point") == ""
	_pass_gate_b(level, shut_at)
	var saved: bool = await wait_until(func() -> bool:
		return _saved_state().get("arrival_point") == String(id), PASS_FRAMES)
	var state: Dictionary = _saved_state()
	var spot: Vector2 = state.get("arrival_spot", Vector2.INF) as Vector2
	var by_the_gate: bool = (absf(spot.x - shut_at.x) < BY_THE_GATE
			and (state.get("events", PackedStringArray()) as PackedStringArray).has(String(id)))
	level = await _die_and_wait_for_the_new_copy(main)
	await wait_frames(2)
	var back_at: Vector2 = (level as Level).player.position if level != null else Vector2.INF
	var back_there: bool = back_at.distance_to(spot) < NEAR
	var still_open: bool = (level != null and (level.get_node(GATE_PATH) as Gate).is_unlocked()
			and (level.get_node(UNLOCKER_PATH) as GateUnlocker).is_activated())
	var phase_3: SavePoint = level.get_node(PHASE_3_SAVE_PATH) as SavePoint
	_progress().mark_event(phase_3.event)
	phase_3.reached.emit()
	var cleared: bool = _saved_state().get("arrival_point") == ""
	level = await _die_and_wait_for_the_new_copy(main)
	await wait_frames(2)
	var at_the_save_point: bool = (level != null and _near(level,
			(level.get_node(PHASE_3_SAVE_PATH) as SavePoint).respawn.global_position))
	var open_after: bool = level != null and (level.get_node(GATE_PATH) as Gate).is_unlocked()
	await remove_main(main)
	_delete_slots()
	return report(lit and lighting_saves_nothing and saved and by_the_gate and back_there
			and still_open and cleared and at_the_save_point and open_after,
			("Easy: gate B lit %s saves nothing %s; passing it saves %s (%s) at %s, by the gate %s; "
			+ "after a death he is there %s (at %s) with gate B open and the statue lit %s; a save "
			+ "point after it takes over %s, so the next death is at that save point %s, gate B still "
			+ "open %s")
			% [lit, lighting_saves_nothing, saved, id, spot, by_the_gate, back_there, back_at,
			still_open, cleared, at_the_save_point, open_after])


func _in_easy_continue_after_a_gate_is_there() -> bool:
	var main: Node = await _main_at_phase_2(GameProgress.Difficulty.EASY)
	var level: Node = level_in(main)
	var gate: Gate = level.get_node(GATE_PATH) as Gate
	var shut_at: Vector2 = gate.global_position
	var id: StringName = GateCheckpoint.id_of(gate, level)
	var lit: bool = await _light_gate_b(level)
	_pass_gate_b(level, shut_at)
	var saved: bool = await wait_until(func() -> bool:
		return _saved_state().get("arrival_point") == String(id), PASS_FRAMES)
	var spot: Vector2 = _saved_state().get("arrival_spot", Vector2.INF) as Vector2
	await remove_main(main)
	main = await _continue_level_1()
	level = level_in(main)
	var farthest: float = INF
	if level != null:
		farthest = 0.0
		for frame: int in PASS_FRAMES:
			farthest = maxf(farthest, (level as Level).player.position.distance_to(spot))
			await physics_frame
	var still_open: bool = (level != null and (level.get_node(GATE_PATH) as Gate).is_unlocked()
			and (level.get_node(UNLOCKER_PATH) as GateUnlocker).is_activated())
	await remove_main(main)
	_delete_slots()
	return report(lit and saved and farthest < NEAR and still_open,
			("Easy, Continue after gate B: lit %s, passing it saves %s at %s; after Continue he stays "
			+ "there for %d frames %s (at most %.1f px away), with gate B open and the statue lit %s")
			% [lit, saved, spot, PASS_FRAMES, farthest < NEAR, farthest, still_open])


func _in_easy_only_passing_through_the_open_gate_saves() -> bool:
	var main: Node = await _main_at_phase_2(GameProgress.Difficulty.EASY)
	var level: Node = level_in(main)
	var gate: Gate = level.get_node(GATE_PATH) as Gate
	var shut_at: Vector2 = gate.global_position
	var lit: bool = await _light_gate_b(level)
	var start_side: float = _side_of_gate_b(level, shut_at)
	_put_by_gate_b(level, shut_at, -start_side, FAR_ABOVE)
	await wait_frames(2)
	_put_by_gate_b(level, shut_at, -start_side)
	await wait_frames(PASS_FRAMES)
	var far_saves_nothing: bool = _saved_state().get("arrival_point") == ""
	_put_by_gate_b(level, shut_at, start_side)
	await physics_frame
	await physics_frame
	gate.lock()
	await wait_frames(PASS_FRAMES)
	var locked_saves_nothing: bool = _saved_state().get("arrival_point") == ""
	await remove_main(main)
	_delete_slots()
	return report(lit and far_saves_nothing and locked_saves_nothing,
			("Easy, only through the open gate: gate B lit %s; crossing its line %s px above it saves "
			+ "nothing %s; passing it as it locks saves nothing %s")
			% [lit, FAR_ABOVE, far_saves_nothing, locked_saves_nothing])


func _in_easy_turning_back_through_the_gate_saves_nothing() -> bool:
	var main: Node = await _main_at_phase_2(GameProgress.Difficulty.EASY)
	var level: Node = level_in(main)
	var gate: Gate = level.get_node(GATE_PATH) as Gate
	var shut_at: Vector2 = gate.global_position
	var id: StringName = GateCheckpoint.id_of(gate, level)
	var lit: bool = await _light_gate_b(level)
	var start_side: float = _side_of_gate_b(level, shut_at)
	_put_by_gate_b(level, shut_at, start_side)
	await wait_frames(2)
	_put_by_gate_b(level, shut_at, -start_side)
	await physics_frame
	await physics_frame
	_put_by_gate_b(level, shut_at, start_side)
	await wait_frames(PASS_FRAMES)
	var back_saves_nothing: bool = _saved_state().get("arrival_point") == ""
	_put_by_gate_b(level, shut_at, -start_side)
	var saved: bool = await wait_until(func() -> bool:
		return _saved_state().get("arrival_point") == String(id), PASS_FRAMES)
	var spot: Vector2 = _saved_state().get("arrival_spot", Vector2.INF) as Vector2
	var beyond: bool = signf(spot.x - shut_at.x) == -start_side
	await remove_main(main)
	_delete_slots()
	return report(lit and back_saves_nothing and saved and beyond,
			("Easy, turning back: gate B lit %s; through it and back before the save saves nothing %s; "
			+ "through it again saves %s at %s, beyond it %s")
			% [lit, back_saves_nothing, saved, spot, beyond])


func _in_easy_falling_through_a_hatch_saves_as_he_passes() -> bool:
	var main: Node = await _main_at_phase_2(GameProgress.Difficulty.EASY)
	var level: Node = level_in(main)
	var hatch: Gate = level.get_node(HATCH_PATH) as Gate
	var shut: Rect2 = hatch.shut_rect()
	var id: StringName = GateCheckpoint.id_of(hatch, level)
	hatch.open_now()
	var player: Player = (level as Level).player
	player.global_position = Vector2(shut.get_center().x, shut.position.y - 2.0 * Gate.TILE)
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	var saved: bool = await wait_until(func() -> bool:
		return _saved_state().get("arrival_point") == String(id), PASS_FRAMES)
	var in_the_air: bool = not player.is_on_floor() and player.global_position.y < shut.end.y + 2.0 * Gate.TILE
	var spot: Vector2 = _saved_state().get("arrival_spot", Vector2.INF) as Vector2
	level = await _die_and_wait_for_the_new_copy(main)
	var highest: float = INF
	var lowest: float = -INF
	for frame: int in PASS_FRAMES:
		await physics_frame
		if frame >= SETTLE_FRAMES:
			highest = minf(highest, (level as Level).player.global_position.y)
			lowest = maxf(lowest, (level as Level).player.global_position.y)
	var back_below: bool = (spot.y > shut.end.y and absf(highest - spot.y) < NEAR
			and absf(lowest - spot.y) < NEAR and not (level as Level).player.is_dead())
	await remove_main(main)
	_delete_slots()
	return report(saved and in_the_air and back_below,
			("Easy, down through the hatch %s: saves as he passes %s, still in the air %s; after a death "
			+ "he stands on the floor below it, at %s, %s")
			% [id, saved, in_the_air, spot, back_below])


func _in_easy_every_gate_of_the_level_saves_where_he_passes() -> bool:
	var main: Node = await _main_at_phase_2(GameProgress.Difficulty.EASY)
	var level: Node = level_in(main)
	level.get_node(^"Dogs").process_mode = Node.PROCESS_MODE_DISABLED
	var wrong: PackedStringArray = []
	var gates: Array[Node] = level.get_node(^"Gates").get_children()
	for node: Node in gates:
		var gate: Gate = node as Gate
		var id: StringName = GateCheckpoint.id_of(gate, level)
		var shut: Rect2 = gate.shut_rect()
		gate.open_now()
		var player: Player = (level as Level).player
		if gate.slide_way == Gate.SlideWay.UP:
			var away: float = shut.size.x / 2.0 + (gate.get_node(^"Checkpoint") as GateCheckpoint).reach / 2.0
			for side: float in [-1.0, 1.0]:
				_put_the_man(player, Vector2(shut.get_center().x + side * away, shut.end.y - 1.0))
				# He may start on this side: then the first move across is the pass, and it saves here.
				if await wait_until(func() -> bool: return _saved_state().get("arrival_point") == String(id),
						SETTLE_FRAMES):
					break
		else:
			_put_the_man(player, Vector2(shut.get_center().x, shut.position.y - 2.0 * Gate.TILE))
		var saved: bool = await wait_until(func() -> bool:
			return _saved_state().get("arrival_point") == String(id), PASS_FRAMES)
		if not saved:
			wrong.append("%s (man at %s, floor %s, dead %s, gate %s, open %s)" % [gate.name,
					player.global_position, player.is_on_floor(), player.is_dead(), shut, gate.is_unlocked()])
		else:
			_progress().arrival_point = &""
	await remove_main(main)
	_delete_slots()
	return report(not gates.is_empty() and wrong.is_empty(),
			"Easy, every gate of level 1 (%d) saves where he passes it; those that did not: %s"
			% [gates.size(), wrong])


func _put_the_man(player: Player, feet: Vector2) -> void:
	player.global_position = feet
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()


func _in_easy_a_gate_no_longer_there_leaves_him_at_the_save_point() -> bool:
	var gone: StringName = StringName(GateCheckpoint.ID_PREFIX + "level1_lit/Gates/GateGone")
	var main: Node = await _main_at_phase_2(GameProgress.Difficulty.EASY, gone)
	await wait_frames(2)
	var level: Node = level_in(main)
	var at_phase_2: bool = (level != null and _near(level,
			(level.get_node(PHASE_2_SAVE_PATH) as SavePoint).respawn.global_position))
	var forgotten: bool = _progress().arrival_point.is_empty()
	await remove_main(main)
	_delete_slots()
	return report(at_phase_2 and forgotten,
			"Easy, a saved gate no longer in the level: at phase 2's save point %s, the gate forgotten %s"
			% [at_phase_2, forgotten])


func _in_normal_passing_a_gate_saves_nothing() -> bool:
	var main: Node = await _main_at_phase_2(GameProgress.Difficulty.NORMAL)
	var level: Node = level_in(main)
	var gate: Gate = level.get_node(GATE_PATH) as Gate
	var shut_at: Vector2 = gate.global_position
	var before: String = FileAccess.get_file_as_string(SaveSlots.path_of(1))
	var lit: bool = await _light_gate_b(level)
	_pass_gate_b(level, shut_at)
	await wait_frames(PASS_FRAMES)
	var unsaved: bool = FileAccess.get_file_as_string(SaveSlots.path_of(1)) == before
	level = await _die_and_wait_for_the_new_copy(main)
	await wait_frames(2)
	var at_phase_2: bool = (level != null and _near(level,
			(level.get_node(PHASE_2_SAVE_PATH) as SavePoint).respawn.global_position))
	var shut_again: bool = (level != null and not (level.get_node(GATE_PATH) as Gate).is_unlocked()
			and not (level.get_node(UNLOCKER_PATH) as GateUnlocker).is_activated())
	await remove_main(main)
	_delete_slots()
	return report(lit and unsaved and at_phase_2 and shut_again,
			("Normal: gate B lit and passed %s with nothing saved %s; after a death back at phase 2's save "
			+ "point %s with gate B shut and the statue dark %s")
			% [lit, unsaved, at_phase_2, shut_again])
