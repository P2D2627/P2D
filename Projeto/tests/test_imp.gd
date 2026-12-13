# Checks the greed imp: it counts, warns, turns round, and hides its bag from the man it sees ahead.
extends "res://tests/support/player_test.gd"

const IMP_SCENE: PackedScene = preload("res://scenes/characters/demon/imp/imp.tscn")
## Where the imp stands.
const FLOOR_Y: float = 600.0
const IMP_X: float = 800.0
## Frames past a time, for the imp to answer.
const SPARE_FRAMES: int = 5

## Off, so the cases see the calm chase that follows it; test_imp_fury turns it on.
var _fury: bool = false


func _initialize() -> void:
	make_platform(0.0, 1900.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _alone_it_counts_warns_and_turns_round())
	results.append(await _the_man_ahead_makes_it_guard_until_he_is_gone())
	results.append(await _the_man_behind_it_is_not_seen())
	results.append(await _the_man_past_its_sight_is_not_seen())
	finish(results)


func _alone_it_counts_warns_and_turns_round() -> bool:
	var imp: Imp = await _add_imp(0.5)
	var seen: Array[Imp.State] = []
	imp.state_changed.connect(func(_from: Imp.State, to: Imp.State) -> void: seen.append(to))
	var first_facing: float = imp.get_facing()
	var frames: int = roundi((0.5 + imp.stats.look_time) * Engine.physics_ticks_per_second)
	await wait_frames(frames + SPARE_FRAMES)
	var passed: bool = first_facing == 1.0 and imp.get_facing() == -1.0 \
			and seen.slice(0, 2) == [Imp.State.LOOK, Imp.State.COUNT]
	imp.queue_free()
	return report(passed, "Alone: faced %+.0f, then %+.0f, through %s" % [first_facing, imp.get_facing(),
			seen.map(func(state: Imp.State) -> String: return Imp.State.keys()[state])])


func _the_man_ahead_makes_it_guard_until_he_is_gone() -> bool:
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(IMP_X + 200.0, FLOOR_Y))
	await wait_frames(SPARE_FRAMES)
	var guarding: bool = imp.get_state() == Imp.State.GUARD and not imp.get_node(^"%Bag").visible
	player.global_position.x = IMP_X + 1000.0
	await wait_frames(SPARE_FRAMES)
	var lingering: bool = imp.get_state() == Imp.State.GUARD
	await wait_frames(imp.stats.get_guard_frames() + SPARE_FRAMES)
	var back: bool = imp.get_state() == Imp.State.COUNT and imp.get_node(^"%Bag").visible
	await remove_player(player)
	imp.queue_free()
	return report(guarding and lingering and back,
			"Man 200 px ahead: guards %s; gone, still guards %s; %.1f s later counts again %s"
			% [guarding, lingering, imp.stats.guard_linger, back])


func _the_man_behind_it_is_not_seen() -> bool:
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(IMP_X - 100.0, FLOOR_Y))
	await wait_frames(SPARE_FRAMES)
	var state: Imp.State = imp.get_state()
	await remove_player(player)
	imp.queue_free()
	return report(state == Imp.State.COUNT, "Man 100 px behind it: %s" % Imp.State.keys()[state])


func _the_man_past_its_sight_is_not_seen() -> bool:
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(IMP_X + imp.stats.sight_distance + 60.0, FLOOR_Y))
	await wait_frames(SPARE_FRAMES)
	var state: Imp.State = imp.get_state()
	await remove_player(player)
	imp.queue_free()
	return report(state == Imp.State.COUNT, "Man just past its sight ahead: %s" % Imp.State.keys()[state])


## An imp standing still on the floor at x, facing right unless left, counting for count seconds each time.
func _add_imp(count: float, x: float = IMP_X, left: bool = false) -> Imp:
	var imp: Imp = IMP_SCENE.instantiate() as Imp
	# Headless nothing is drawn, so its on-screen switch would keep it stopped.
	imp.get_node(^"OnScreen").free()
	imp.stats = imp.stats.duplicate() as ImpStats
	imp.stats.count_time_min = count
	imp.stats.count_time_max = count
	imp.stats.patrol_width = 0.0
	if not _fury:
		imp.stats.fury_time = 0.0
	imp.position = Vector2(x, FLOOR_Y)
	imp.faces_left = left
	root.add_child(imp)
	await wait_frames(2)
	return imp
