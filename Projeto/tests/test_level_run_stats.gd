# Checks that level 1 tells RunStats where the man is and where he dies.
extends "res://tests/support/player_test.gd"

const LEVEL_1: PackedScene = preload("res://scenes/levels/lust/level1.tscn")
const PHASE_2_EVENT: StringName = &"lust_phase_2_reached"
const PHASE_3_EVENT: StringName = &"lust_phase_3_reached"
## Frames for the level to settle after it is added.
const SETTLE_FRAMES: int = 3
## Frames of the time cases: a second at --fixed-fps 60.
const TIME_FRAMES: int = 60
## How far the time counted can be from the frames' time: up to a frame either way.
const TIME_TOLERANCE: float = 1.5 / 60.0
## Two of level 1's camera zones that overlap: the knot is the smaller.
const POCKET: StringName = &"ZoneP2PocketB"
const KNOT: StringName = &"ZoneP2CorridorKnot"
## A floor in the knot only, and one in the part the knot and the pocket share.
const KNOT_ONLY: Vector2 = Vector2(14214.0, 9119.0)
const KNOT_AND_POCKET: Vector2 = Vector2(13830.0, 9119.0)

var _stats: GameRunStats
var _progress: GameProgress


func _initialize() -> void:
	# The autoloads' @onready values are set only after the first frame.
	await process_frame
	_stats = root.get_node(^"RunStats") as GameRunStats
	_progress = root.get_node(^"GameState") as GameProgress
	var results: Array[bool] = []
	results.append(await _fresh_it_is_phase_1_of_level1())
	results.append(await _a_reached_save_starts_in_its_phase())
	results.append(await _walking_into_phase_2s_save_moves_him_on())
	results.append(await _a_death_counts_in_the_zone_the_camera_shows())
	results.append(await _outside_every_zone_a_death_counts_in_a_cell())
	results.append(await _time_counts_in_the_phase_but_not_while_paused())
	results.append(_run_stats_says_when_an_offer_is_due_and_keeps_it())
	results.append(_each_phase_starts_its_count_over_but_a_continue_does_not())
	finish(results)


## In phase 2, deaths in one zone bring death_offer_due once, for that zone.
func _run_stats_says_when_an_offer_is_due_and_keeps_it() -> bool:
	_stats.reset()
	_stats.enter(&"a_level", 2)
	var due: Array[StringName] = []
	var on_due: Callable = func(zone: StringName) -> void: due.append(zone)
	_stats.death_offer_due.connect(on_due)
	for death: int in 30:
		_stats.record_death(&"pit")
	_stats.death_offer_due.disconnect(on_due)
	var data: Dictionary = _stats.to_save()
	_stats.reset()
	_stats.from_save(data)
	var kept: bool = _stats.has_death_offer() and _stats.get_death_offer_zone() == &"pit"
	_stats.enter(&"another_level", 1)
	var started_over: bool = not _stats.has_death_offer()
	_stats.reset()
	return report(due == [&"pit"] and kept and started_over,
			"RunStats: offers due %s (expected one, at pit), kept by a save %s, another level starts over %s"
			% [due, kept, started_over])


func _fresh_it_is_phase_1_of_level1() -> bool:
	_progress.reset()
	_stats.reset()
	var level: Level = await _add_level()
	var passed: bool = _stats.get_level() == &"level1" and _stats.get_phase() == 1
	await _remove(level)
	return report(passed, "fresh, it is phase %d of %s" % [_stats.get_phase(), _stats.get_level()])


func _a_reached_save_starts_in_its_phase() -> bool:
	_progress.reset()
	_stats.reset()
	_progress.mark_event(PHASE_2_EVENT)
	var level: Level = await _add_level()
	var in_2: int = _stats.get_phase()
	await _remove(level)
	_progress.mark_event(PHASE_3_EVENT)
	level = await _add_level()
	var in_3: int = _stats.get_phase()
	await _remove(level)
	return report(in_2 == 2 and in_3 == 3, "with a phase's save reached, it starts there (%d, %d)"
			% [in_2, in_3])


func _walking_into_phase_2s_save_moves_him_on() -> bool:
	_progress.reset()
	_stats.reset()
	var level: Level = await _add_level()
	var save: SavePoint = level.get_node(^"Phase2Save") as SavePoint
	# The middle of its area, which need not be at the node.
	level.player.global_position = (save.get_node(^"CollisionShape2D") as Node2D).global_position
	await wait_frames(SETTLE_FRAMES)
	var phase: int = _stats.get_phase()
	await _remove(level)
	return report(phase == 2, "walking into phase 2's save moves him to phase %d" % phase)


## Walking from the corridor knot into the part it shares with pocket B, the camera shows pocket B.
func _a_death_counts_in_the_zone_the_camera_shows() -> bool:
	_progress.reset()
	_stats.reset()
	var level: Level = await _add_level()
	var camera: GameCamera = level.get_node(^"GameCamera") as GameCamera
	level.player.global_position = KNOT_ONLY
	await wait_frames(SETTLE_FRAMES)
	level.player.global_position = KNOT_AND_POCKET
	await wait_frames(SETTLE_FRAMES)
	var shown: StringName = StringName(camera.get_zone_name())
	var smallest: StringName = _smallest_zone_at(level, level.player.global_position)
	var set_up: bool = shown == POCKET and smallest == KNOT
	level.player.die()
	var passed: bool = (set_up and _stats.deaths_in_phase(1) == 1 and _stats.last_zone() == shown
			and _stats.same_spot_deaths() == 1)
	await _remove(level)
	return report(passed, ("a death counts in phase 1, in the zone the camera shows (%s; the camera "
			+ "shows %s, the smallest zone is %s, expected %s and %s)")
			% [_stats.last_zone(), shown, smallest, POCKET, KNOT])


func _outside_every_zone_a_death_counts_in_a_cell() -> bool:
	_progress.reset()
	_stats.reset()
	var level: Level = await _add_level()
	var far: Vector2 = Vector2(-100000.0, -100000.0)
	var zone: StringName = level.zone_at(far)
	await _remove(level)
	return report(String(zone).begins_with("cell_"), "outside every zone, a death counts in %s" % zone)


## A second of frames counts about a second in phase 1, a paused second adds nothing.
func _time_counts_in_the_phase_but_not_while_paused() -> bool:
	_progress.reset()
	_stats.reset()
	var level: Level = await _add_level()
	var start: float = _stats.phase_seconds()
	var zone: StringName = level.zone_at(level.player.global_position)
	var zone_start: float = _stats.zone_seconds(zone)
	await wait_frames(TIME_FRAMES)
	var running: float = _stats.phase_seconds() - start
	var in_zone: float = _stats.zone_seconds(zone) - zone_start
	paused = true
	var before_pause: float = _stats.phase_seconds()
	await wait_frames(TIME_FRAMES)
	var while_paused: float = _stats.phase_seconds() - before_pause
	paused = false
	await _remove(level)
	var before_copy: float = _stats.phase_seconds()
	level = await _add_level()
	var kept: bool = _stats.phase_seconds() >= before_copy
	await _remove(level)
	var second: float = TIME_FRAMES / 60.0
	return report(absf(running - second) < TIME_TOLERANCE and absf(in_zone - second) < TIME_TOLERANCE
			and while_paused == 0.0 and kept,
			("time in the phase: %.3f s in %d frames (expected %.3f), in its zone %s %.3f s, %.3f s "
			+ "while paused, kept by a "
			+ "new copy %s") % [running, TIME_FRAMES, second, zone, in_zone, while_paused, kept])


func _add_level() -> Level:
	var level: Level = LEVEL_1.instantiate() as Level
	root.add_child(level)
	await wait_frames(SETTLE_FRAMES)
	return level


func _remove(level: Level) -> void:
	level.queue_free()
	await wait_frames(2)


func _smallest_zone_at(level: Level, point: Vector2) -> StringName:
	var best: CameraZone = null
	for node: Node in level.find_children("*", "Area2D", true, false):
		var zone: CameraZone = node as CameraZone
		if zone != null and zone.has_point(point) and (best == null or zone.get_area() < best.get_area()):
			best = zone
	return StringName(best.name) if best != null else &""


## A new phase starts the count of deaths over; a shortcut taken stays taken; a save keeps the phase, so a Continue is no new phase.
func _each_phase_starts_its_count_over_but_a_continue_does_not() -> bool:
	_stats.reset()
	_stats.enter(&"a_level", 2)
	for death: int in 30:
		_stats.record_death(&"pit")
	var pressure_before: float = _stats.get_death_offer_pacer().get_pressure()
	var data: Dictionary = _stats.to_save()
	_stats.reset()
	_stats.from_save(data)
	_stats.enter(&"a_level", 2)
	var kept_on_continue: bool = _stats.has_death_offer() and _stats.get_phase() == 2
	_stats.enter(&"a_level", 3)
	var pacer: DeathOfferPacer = _stats.get_death_offer_pacer()
	var started_over: bool = not _stats.has_death_offer() and is_zero_approx(pacer.get_pressure())
	_stats.close_death_offers()
	_stats.enter(&"a_level", 4)
	var still_closed: bool = _stats.get_death_offer_pacer().is_closed()
	_stats.reset()
	return report(pressure_before > 0.0 and kept_on_continue and started_over and still_closed,
			"RunStats by phase: kept on Continue %s, new phase starts over %s, a taken shortcut stays taken %s"
			% [kept_on_continue, started_over, still_closed])
