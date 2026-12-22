extends "res://tests/support/menu_test.gd"

const ROOM_PATH: String = "res://scenes/levels/test_room/test_room.tscn"
const FADE_TIME: float = 0.5
const HOLD_TIME: float = 0.4
const FRAME_SLACK: int = 4
const MS_PER_SECOND: float = 1000.0
const LONG_PUT_IN_MSEC: int = 300
const LONG_FIRST_FRAME_MSEC: int = 300
const SHORT_PUT_IN_MSEC: int = 100
const SHORT_FIRST_FRAME_MSEC: int = 100
const WAIT_LIMIT_FACTOR: int = 3

var _put_in_msec: int = 0
var _first_frame_msec: int = 0
var _entered_on_frames: Array[int] = []


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _a_level_longer_to_assemble_than_the_hold_wakes_at_once())
	results.append(await _a_level_quicker_to_assemble_waits_only_for_the_rest())
	results.append(await _a_phase_change_counts_the_assembly_too())
	results.append(await _a_quicker_phase_change_waits_only_for_the_rest())
	finish(results)


func _a_level_longer_to_assemble_than_the_hold_wakes_at_once() -> bool:
	var main: Node = await _new_main_timed(LONG_PUT_IN_MSEC, LONG_FIRST_FRAME_MSEC)
	await tap(KEY_ENTER)
	var held: int = await _frames_held(main, func() -> bool: return levels_in(main) == 1)
	await remove_main(main)
	return report(held >= 0 and held <= FRAME_SLACK,
			("From the menu, a level put in in %d ms with a first frame %d ms long, under a hold of %.1f s:"
			+ " black for %d frames more (expected at most %d)")
			% [LONG_PUT_IN_MSEC, LONG_FIRST_FRAME_MSEC, HOLD_TIME, held, FRAME_SLACK])


func _a_level_quicker_to_assemble_waits_only_for_the_rest() -> bool:
	var main: Node = await _new_main_timed(SHORT_PUT_IN_MSEC, SHORT_FIRST_FRAME_MSEC)
	await tap(KEY_ENTER)
	var held: int = await _frames_held(main, func() -> bool: return levels_in(main) == 1)
	await remove_main(main)
	var expected: int = _rest_of_the_hold(SHORT_PUT_IN_MSEC, SHORT_FIRST_FRAME_MSEC)
	return report(held >= 0 and absi(held - expected) <= FRAME_SLACK,
			("From the menu, a level put in in %d ms with a first frame %d ms long, under a hold of %.1f s:"
			+ " black for %d frames more (expected ~%d)")
			% [SHORT_PUT_IN_MSEC, SHORT_FIRST_FRAME_MSEC, HOLD_TIME, held, expected])


func _a_phase_change_counts_the_assembly_too() -> bool:
	var held: int = await _frames_held_in_a_phase_change(LONG_PUT_IN_MSEC, LONG_FIRST_FRAME_MSEC)
	return report(held >= 0 and held <= FRAME_SLACK,
			("A phase change to a level put in in %d ms with a first frame %d ms long, under a hold of"
			+ " %.1f s: black for %d frames more (expected at most %d)")
			% [LONG_PUT_IN_MSEC, LONG_FIRST_FRAME_MSEC, HOLD_TIME, held, FRAME_SLACK])


func _a_quicker_phase_change_waits_only_for_the_rest() -> bool:
	var held: int = await _frames_held_in_a_phase_change(SHORT_PUT_IN_MSEC, SHORT_FIRST_FRAME_MSEC)
	var expected: int = _rest_of_the_hold(SHORT_PUT_IN_MSEC, SHORT_FIRST_FRAME_MSEC)
	return report(held >= 0 and absi(held - expected) <= FRAME_SLACK,
			("A phase change to a level put in in %d ms with a first frame %d ms long, under a hold of"
			+ " %.1f s: black for %d frames more (expected ~%d)")
			% [SHORT_PUT_IN_MSEC, SHORT_FIRST_FRAME_MSEC, HOLD_TIME, held, expected])


func _frames_held_in_a_phase_change(put_in_msec: int, first_frame_msec: int) -> int:
	var main: Node = await _new_main_timed(put_in_msec, first_frame_msec)
	await tap(KEY_ENTER)
	if not await wait_for_the_change(main) or levels_in(main) != 1:
		await remove_main(main)
		return -1
	var before: int = level_in(main).get_instance_id()
	main.call(&"_change_phase", ROOM_PATH, &"", FADE_TIME, HOLD_TIME)
	var held: int = await _frames_held(main, func() -> bool:
			return level_in(main) != null and level_in(main).get_instance_id() != before)
	await remove_main(main)
	return held


func _rest_of_the_hold(put_in_msec: int, first_frame_msec: int) -> int:
	var assembly: float = (put_in_msec + first_frame_msec) / MS_PER_SECOND
	return ceili((HOLD_TIME - assembly) * Engine.physics_ticks_per_second)


func _new_main_timed(put_in_msec: int, first_frame_msec: int) -> Node:
	_put_in_msec = put_in_msec
	_first_frame_msec = first_frame_msec
	_entered_on_frames.clear()
	var room: LevelEntry = LevelEntry.new()
	room.title = "Test room"
	room.scene = load(ROOM_PATH) as PackedScene
	var levels: Array[LevelEntry] = [room]
	var main: Node = await new_main(levels)
	main.set(&"menu_fade_time", FADE_TIME)
	main.set(&"menu_hold_time", HOLD_TIME)
	main.set(&"drawn_frame", process_frame)
	main.set(&"clock", _frame_clock)
	main.get_node(^"%LevelSlot").child_entered_tree.connect(_on_level_entered)
	return main


func _frames_held(main: Node, entered: Callable) -> int:
	var fade_frames: int = ceili(FADE_TIME * Engine.physics_ticks_per_second)
	var hold_frames: int = ceili(HOLD_TIME * Engine.physics_ticks_per_second)
	if await _frames_until(entered, fade_frames * WAIT_LIMIT_FACTOR, Engine.get_physics_frames()) < 0:
		return -1
	return await _frames_until(func() -> bool: return _fade_alpha(main) < 1.0,
			hold_frames * WAIT_LIMIT_FACTOR, Engine.get_physics_frames())


func _frame_clock() -> int:
	var now: int = Engine.get_process_frames()
	var assembled: int = 0
	for frame: int in _entered_on_frames:
		assembled += _put_in_msec + (_first_frame_msec if now > frame else 0)
	return roundi(now * MS_PER_SECOND / Engine.physics_ticks_per_second) + assembled


func _on_level_entered(_level: Node) -> void:
	_entered_on_frames.append(Engine.get_process_frames())


func _fade_alpha(main: Node) -> float:
	return (main.get_node(^"%Fade") as ColorRect).color.a


func _frames_until(condition: Callable, most: int, start: int) -> int:
	for _frame: int in most:
		await physics_frame
		if condition.call():
			return Engine.get_physics_frames() - start
	return -1
