# Checks the glutton's vomit (S3.28):
# - the spit's arc falls on its target, level with its mouth, below it and above it;
# - the spit takes Spit Damage from the man it hits and leaves no puddle;
# - on a floor, it leaves a puddle there that takes Puddle SP Per Second from the man in it and is
#   gone after Puddle Time;
# - the puddle spreads only over its surface: cut at a ledge's edge, and clinging to a wall;
# - what is left of it past an edge falls off and makes a puddle as wide on the floor below;
# - the pour's stream runs along the foot of its L and then falls with gravity; it lies in an L off
#   the edge of the glutton's floor, gets down to the man below only after a while, and goes on
#   taking SP after the mouth stops, until its last drop goes past him; it is then gone;
# - the glutton pours at an edge with no man about, and never away from an edge;
# - the raised crucifix's reach is a surface to the vomit: the stream stops at its edge, an umbrella,
#   splashing out once what was already inside, and falls on once it goes down; a spit, flung at it
#   or inside it as it goes up, bounces off and puddles outside its reach, hurting no one;
# - its Attacks switch holds: neither, only the spit, only the pour;
# - the vomit kills a man whose SP it runs out, the death put down to the vomit;
# - the glutton, its spit, its puddle and its pour are on the README's collision layers;
# - it only spits at a man in its Sight Distance.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_glutton_vomit.gd
extends "res://tests/support/player_test.gd"

const GLUTTON_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/glutton.tscn")
const SPIT_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/vomit_spit.tscn")
const PUDDLE_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/vomit_puddle.tscn")
const STATS_PATH: String = "res://scenes/characters/demon/glutton/glutton_stats.tres"
const POUR_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/vomit_pour.tscn")
const PHYSICS_LAYERS: int = 32
const SPAWN_Y: float = -2.0
const FLOOR_HALF_WIDTH: float = 1000.0
## The arc case: where the spit leaves from, and where it is aimed.
const ARC_FROM: Vector2 = Vector2.ZERO
const ARC_TARGETS: Array[Vector2] = [Vector2(400.0, 0.0), Vector2(300.0, 200.0),
		Vector2(-500.0, -150.0), Vector2(150.0, -60.0)]
## How far off, in px, the arc may fall from its target and peak from its height.
const ARC_TOLERANCE: float = 2.0
const ARC_FRAMES: int = 600
## Where a spit leaves from in the other cases: a glutton's mouth, over the floor at y = 0.
const MOUTH: Vector2 = Vector2(0.0, -64.0)
## Where the man stands, or the spit falls, along the floor.
const TARGET_X: float = 300.0
## How far, in px, the puddle may be from where the spit was aimed.
const PUDDLE_TOLERANCE: float = 4.0
const WAIT_FRAMES: int = 300
## Frames over which the SP lost is measured: one second.
const MEASURE_FRAMES: int = 60
## How far off its rate, in SP, the SP lost may be: a frame either way.
const SP_TOLERANCE: float = 0.5
## How many frames off Puddle Time the puddle may go.
const FRAME_TOLERANCE: int = 2
## The pour cases: a short one, to measure, and a long one, for the crucifix to stop.
const SHORT_POUR: float = 1.0
const LONG_POUR: float = 5.0
## The pour case of the switch: a short pour, and the frames watched, long enough for both waits.
const SWITCH_POUR: float = 0.3
const SWITCH_FRAMES: int = 150
## Seconds into the fall at which the stream's run along its L is checked.
const FALL_CHECK_TIME: float = 0.5
## How many frames off its sums the stream may get to the man: its shape follows its front on its
## own frame, and his body is found inside it on the next.
const POUR_FRAME_TOLERANCE: int = 3
## The pour cases' ledge: its end just past a glutton's front at x = 0, where its patrol stops it,
## short of where its stream falls, and the floor below it.
const LEDGE_RIGHT: float = 54.0
const LOWER_Y: float = 200.0
## The step-out case: how far the man steps aside, out from under the stream, and how far short of
## the floor its fall still is two frames after.
const STEP_OUT: float = 200.0
const STEP_OUT_FALL_MARGIN: float = 40.0
## The limit case: a floor far under the ledge, and the limit it is tried with.
const FAR_FLOOR_Y: float = 1600.0
const LIMITED_FALL: float = 1200.0
## A wall just past the ledge, inside the foot of a stream from a glutton at its edge.
const WALL_BY_LEDGE_LEFT: float = 60.0
const WALL_BY_LEDGE_WIDTH: float = 60.0
## The puddles' cases: a floor ending at EDGE_X, the spit falling EDGE_SHORT short of it; a wall
## from WALL_LEFT to WALL_RIGHT, the spit aimed past it at PAST_WALL_X.
const EDGE_X: float = 320.0
const EDGE_SHORT: float = 20.0
const WALL_LEFT: float = 400.0
const WALL_RIGHT: float = 460.0
const WALL_HEIGHT: float = 600.0
const PAST_WALL_X: float = 700.0
const LENGTH_TOLERANCE: float = 1.0
## The SP the man has left before the spit that kills him.
const LAST_SP: float = 15.0
## The sight case: a short sight, the man out of it and then inside it.
const SHORT_SIGHT: float = 300.0
const OUT_OF_SIGHT_X: float = 700.0
const IN_SIGHT_X: float = 250.0
const QUICK_WAIT: float = 0.1
## The crucifix cases: the floor far under the ledge, so its reach is well below the mouth; frames
## for it to be up and the stream to stop; how far off the top of its reach, in px, the stream may
## stop; the least share of Repel Radius the puddle of a spit pushed off is from the man; and the
## spit already inside its reach, from the crucifix, and its speed, at the man.
const REACH_FLOOR_Y: float = 600.0
const REACH_SETTLE_FRAMES: int = 10
const REACH_TOLERANCE: float = 3.0
const REACH_OUTSIDE_SHARE: float = 0.8
const INSIDE_SPIT_OFFSET: Vector2 = Vector2(120.0, -40.0)
const INSIDE_SPIT_VELOCITY: Vector2 = Vector2(-300.0, 0.0)
## The spit's radius, in px: a drop is out of the crucifix's reach once that far past it.
const SPIT_RADIUS: float = 12.0


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(_the_arc_falls_on_its_target())
	results.append(await _a_spit_on_the_man_takes_spit_damage())
	results.append(await _a_spit_on_the_floor_leaves_a_puddle_that_drains_and_goes())
	results.append(await _the_puddle_spreads_over_its_surface_only())
	results.append(await _what_is_left_past_an_edge_falls_and_puddles_below())
	results.append(_the_stream_runs_along_its_foot_and_then_falls())
	results.append(await _the_pour_falls_and_takes_its_sp_on_the_way())
	results.append(await _it_stops_on_him_and_falls_on_once_he_steps_out())
	results.append(await _with_no_limit_it_falls_to_a_far_floor())
	results.append(await _it_pours_with_no_man_about())
	results.append(await _it_never_pours_away_from_an_edge())
	results.append(await _it_never_pours_into_a_wall())
	results.append(await _the_crucifix_stops_the_pour_at_its_reach_and_sprays_it())
	results.append(await _the_crucifix_pushes_the_spit_off_to_puddle_outside_its_reach())
	results.append(await _its_attacks_switch_holds())
	results.append(await _the_vomit_kills_him_once_his_sp_runs_out())
	results.append(_the_vomit_is_on_the_readme_layers())
	results.append(await _it_vomits_only_at_a_man_in_its_sight())
	finish(results)


## Played out frame by frame as the spit moves, gravity before each move, the arc from ARC_FROM
## falls within ARC_TOLERANCE of each target and peaks Spit Arc Height over the higher of the two.
func _the_arc_falls_on_its_target() -> bool:
	var stats: GluttonStats = load(STATS_PATH) as GluttonStats
	var frame_time: float = 1.0 / Engine.physics_ticks_per_second
	var all_on: bool = true
	var lines: PackedStringArray = []
	for target: Vector2 in ARC_TARGETS:
		var speed: Vector2 = VomitSpit.get_launch_velocity(ARC_FROM, target, stats.spit_arc_height,
				stats.spit_gravity)
		var spot: Vector2 = ARC_FROM
		var peak_y: float = ARC_FROM.y
		var landing_x: float = INF
		for _frame: int in ARC_FRAMES:
			speed.y += stats.spit_gravity * frame_time
			var before: Vector2 = spot
			spot += speed * frame_time
			peak_y = minf(peak_y, spot.y)
			if speed.y > 0.0 and spot.y >= target.y:
				landing_x = lerpf(before.x, spot.x, (target.y - before.y) / (spot.y - before.y))
				break
		var expected_peak: float = minf(ARC_FROM.y, target.y) - stats.spit_arc_height
		var on: bool = absf(landing_x - target.x) <= ARC_TOLERANCE \
				and absf(peak_y - expected_peak) <= ARC_TOLERANCE
		all_on = all_on and on
		lines.append("%s: falls at x %.1f, peaks at y %.1f (%.0f) %s"
				% [target, landing_x, peak_y, expected_peak, on])
	return report(all_on, "Spit's arc: " + "; ".join(lines))


## A spit aimed at the feet of a man standing still takes Spit Damage from him, once, and leaves no
## puddle.
func _a_spit_on_the_man_takes_spit_damage() -> bool:
	var stats: GluttonStats = load(STATS_PATH) as GluttonStats
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await spawn_on_floor(Vector2(TARGET_X, SPAWN_Y))
	var lost: Array[float] = [0.0]
	man.soul_points.damaged.connect(func(amount: float) -> void: lost[0] += amount)
	var spit: VomitSpit = _fling(stats, man.global_position)
	var spit_ref: WeakRef = weakref(spit)
	var gone: bool = await wait_until(func() -> bool: return spit_ref.get_ref() == null,
			WAIT_FRAMES)
	await physics_frame
	var puddles: int = _puddles().size()
	await _clear([ground, man])
	return report(gone and absf(lost[0] - stats.spit_damage) <= 0.001 and puddles == 0,
			"Spit on the man: gone %s, took %.2f SP (Spit Damage %.0f), %d puddles left"
			% [gone, lost[0], stats.spit_damage, puddles])


## A spit that falls on a floor leaves a puddle where it was aimed; the man in it loses Puddle SP
## Per Second, and the puddle is gone Puddle Time after it came, and he loses no more.
func _a_spit_on_the_floor_leaves_a_puddle_that_drains_and_goes() -> bool:
	var stats: GluttonStats = load(STATS_PATH) as GluttonStats
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	_fling(stats, Vector2(TARGET_X, 0.0))
	var left: bool = await wait_until(func() -> bool: return not _puddles().is_empty(), WAIT_FRAMES)
	var puddle: VomitPuddle = _puddles()[0] if left else null
	var at: Vector2 = puddle.global_position if left else Vector2.INF
	var frames: int = 0
	var man: Player = spawn_player(Vector2(TARGET_X, SPAWN_Y))
	while not man.is_on_floor() and frames < WAIT_FRAMES:
		await physics_frame
		frames += 1
	await physics_frame
	frames += 1
	var before: float = man.soul_points.get_sp()
	await wait_frames(MEASURE_FRAMES)
	frames += MEASURE_FRAMES
	var lost: float = before - man.soul_points.get_sp()
	while is_instance_valid(puddle) and frames < 4 * WAIT_FRAMES:
		await physics_frame
		frames += 1
	var after_gone: float = man.soul_points.get_sp()
	await wait_frames(MEASURE_FRAMES)
	var lost_after: float = after_gone - man.soul_points.get_sp()
	await _clear([ground, man])
	var placed: bool = left and absf(at.x - TARGET_X) <= PUDDLE_TOLERANCE and absf(at.y) <= 1.0
	var drains: bool = absf(lost - stats.puddle_sp_per_second) <= SP_TOLERANCE
	var on_time: bool = absi(frames - stats.get_puddle_frames()) <= FRAME_TOLERANCE
	return report(placed and drains and on_time and lost_after == 0.0,
			"Spit on the floor: puddle at %s (aimed at x %d) %s; the man in it lost %.2f SP in a second (%.1f SP/s) %s; gone %d frames after it came (Puddle Time %d) %s, and he lost %.2f SP after"
			% [at, TARGET_X, placed, lost, stats.puddle_sp_per_second, drains, frames,
			stats.get_puddle_frames(), on_time, lost_after])


## Where a spit falls, the puddle spreads both ways along the floor: half Puddle Width each way in
## the middle of a floor; at a ledge's edge, only as far as the floor goes, never over the drop; on a
## wall, up and down it, clinging to its face, and never into the floor under it.
func _the_puddle_spreads_over_its_surface_only() -> bool:
	var stats: GluttonStats = load(STATS_PATH) as GluttonStats
	var half: float = stats.puddle_width / 2.0
	var middle: Rect2 = await _puddle_rect_after(stats, [Vector2(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)],
			Vector2(TARGET_X, 0.0))
	var at_edge: Rect2 = await _puddle_rect_after(stats, [Vector2(-FLOOR_HALF_WIDTH, EDGE_X)],
			Vector2(EDGE_X - EDGE_SHORT, 0.0))
	var on_wall: Rect2 = await _puddle_rect_after(stats, [Vector2(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)],
			Vector2(PAST_WALL_X, 0.0), true)
	var spread: bool = absf(middle.position.x - (TARGET_X - half)) <= PUDDLE_TOLERANCE \
			and absf(middle.end.x - (TARGET_X + half)) <= PUDDLE_TOLERANCE \
			and absf(middle.end.y) <= 1.0
	var cut: bool = absf(at_edge.end.x - EDGE_X) <= PUDDLE_TOLERANCE \
			and absf(at_edge.position.x - (EDGE_X - EDGE_SHORT - half)) <= PUDDLE_TOLERANCE
	var clings: bool = absf(on_wall.end.x - WALL_LEFT) <= 1.0 \
			and on_wall.size.x == VomitPuddle.HEIGHT and on_wall.size.y > VomitPuddle.HEIGHT \
			and on_wall.end.y <= 1.0
	return report(spread and cut and clings,
			"Puddles: mid-floor %s %s; at an edge at x %d %s, never past it %s; on a wall at x %d %s, clinging to it %s"
			% [middle, spread, EDGE_X, at_edge, cut, WALL_LEFT, on_wall, clings])


## A spit that falls EDGE_SHORT short of a ledge's edge: what is left of its puddle past the edge
## spills off it, falls, and makes a puddle as wide as that on the floor LOWER_Y below, past the
## edge; the man it falls on loses no SP to it.
func _what_is_left_past_an_edge_falls_and_puddles_below() -> bool:
	var stats: GluttonStats = load(STATS_PATH) as GluttonStats
	var made: Array[Node] = [make_platform(-FLOOR_HALF_WIDTH, EDGE_X),
			make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH, LOWER_Y)]
	_fling(stats, Vector2(EDGE_X - EDGE_SHORT, 0.0))
	var both: bool = await wait_until(func() -> bool: return _puddles().size() >= 2, WAIT_FRAMES)
	var top: Rect2 = Rect2()
	var below: Rect2 = Rect2()
	for puddle: VomitPuddle in _puddles():
		var rect: Rect2 = puddle.get_world_rect()
		if absf(rect.end.y) <= 1.0:
			top = rect
		elif absf(rect.end.y - LOWER_Y) <= 1.0:
			below = rect
	await _clear(made)
	var left_over: float = stats.puddle_width - top.size.x
	var fell: bool = both and below.size.x > 0.0 and absf(below.size.x - left_over) <= PUDDLE_TOLERANCE \
			and below.position.x >= EDGE_X
	return report(fell,
			"Past an edge at x %d: puddles made %s; on the ledge %s, %.0f px of %.0f, and below it %s, %.0f px past the edge %s"
			% [EDGE_X, both, top, top.size.x, stats.puddle_width, below, left_over, fell])


## The puddle a spit flung at target leaves, where it lies in the world, on floors from x to y of
## each of spans, at y = 0, and with a wall, a wall from WALL_LEFT to WALL_RIGHT up from the floor.
func _puddle_rect_after(stats: GluttonStats, spans: Array, target: Vector2,
		with_wall: bool = false) -> Rect2:
	var made: Array[Node] = []
	for span: Vector2 in spans:
		made.append(make_platform(span.x, span.y))
	if with_wall:
		made.append(make_wall(WALL_LEFT, WALL_RIGHT, -WALL_HEIGHT))
	_fling(stats, target)
	var left: bool = await wait_until(func() -> bool: return not _puddles().is_empty(), WAIT_FRAMES)
	var rect: Rect2 = _puddles()[0].get_world_rect() if left else Rect2()
	await _clear(made)
	return rect


## The stream's front and tail along its L: at Pour Speed along the foot, Pour Reach long, and past
## it a fall from no speed down at Pour Gravity.
func _the_stream_runs_along_its_foot_and_then_falls() -> bool:
	var stats: GluttonStats = load(STATS_PATH) as GluttonStats
	var foot_time: float = stats.pour_reach / stats.pour_speed
	var at_foot: float = VomitPour.distance_at(foot_time, stats.pour_speed, stats.pour_gravity,
			stats.pour_reach)
	var half_way: float = VomitPour.distance_at(foot_time / 2.0, stats.pour_speed,
			stats.pour_gravity, stats.pour_reach)
	var falling: float = VomitPour.distance_at(foot_time + FALL_CHECK_TIME, stats.pour_speed,
			stats.pour_gravity, stats.pour_reach)
	var expected_fall: float = stats.pour_reach \
			+ stats.pour_gravity * FALL_CHECK_TIME * FALL_CHECK_TIME / 2.0
	var right: bool = absf(at_foot - stats.pour_reach) <= 0.01 \
			and absf(half_way - stats.pour_reach / 2.0) <= 0.01 \
			and absf(falling - expected_fall) <= 0.01
	return report(right,
			"Stream along its L: %.1f px half way along its foot (%.1f), %.1f px at its end (%.0f), %.1f px %.1f s into the fall (%.1f)"
			% [half_way, stats.pour_reach / 2.0, at_foot, stats.pour_reach, falling,
			FALL_CHECK_TIME, expected_fall])


## A glutton at the edge of a ledge that only pours, with the man on the floor below where its
## stream falls: the stream leaves its mouth and lies in an L, ahead of the mouth and then down onto
## his head, where it stops, never falling through him; he loses SP only once its front gets down to
## him, and goes on losing it after the mouth stops, until the last drop lands on him; in all, Pour
## SP Per Second times Pour Time; and the stream is gone once its tail is down.
func _the_pour_falls_and_takes_its_sp_on_the_way() -> bool:
	var stats: GluttonStats = _pouring_stats(SHORT_POUR)
	var floors: Array[Node] = _make_ledge()
	var glutton: Glutton = await _spawn_glutton(stats, Glutton.ATTACK_POUR)
	var man: Player = await spawn_on_floor(Vector2(_stream_x(glutton, stats), LOWER_Y + SPAWN_Y))
	var start_sp: float = man.soul_points.get_sp()
	var pouring: bool = await wait_until(
			func() -> bool: return glutton.get_state() == Glutton.State.POUR, WAIT_FRAMES)
	# One pour is measured: switched off now, it pours no other after this one.
	glutton.attacks = 0
	var mouth: Vector2 = glutton.get_mouth_position()
	var stream: VomitPour = _streams()[0] if not _streams().is_empty() else null
	var frames_to_him: int = 0
	while man.soul_points.get_sp() == start_sp and frames_to_him < WAIT_FRAMES:
		await physics_frame
		frames_to_him += 1
	var pieces: Array[Rect2] = []
	var all_down: Callable = func() -> bool:
		return is_instance_valid(stream) and stream.get_front() >= stream.get_length()
	await wait_until(all_down, WAIT_FRAMES)
	if is_instance_valid(stream):
		pieces = stream.get_world_pieces()
	await wait_until(func() -> bool: return glutton.get_state() != Glutton.State.POUR, WAIT_FRAMES)
	var at_mouth_stop: float = man.soul_points.get_sp()
	var gone: bool = await wait_until(func() -> bool: return _streams().is_empty(), WAIT_FRAMES)
	var lost: float = start_sp - man.soul_points.get_sp()
	var lost_after_stop: float = at_mouth_stop - man.soul_points.get_sp()
	var head_y: float = man.position.y - body_size(man).y
	var expected_frames: int = _frames_to_fall(stats, head_y - mouth.y)
	floors.append_array([glutton, man])
	await _clear(floors)
	var late: bool = absi(frames_to_him - expected_frames) <= POUR_FRAME_TOLERANCE
	# He is in the stream from its front landing on his head to its tail landing there: Pour Time.
	var expected: float = stats.pour_sp_per_second * SHORT_POUR
	var half: float = stats.pour_width / 2.0
	var foot: Rect2 = pieces[0] if pieces.size() == 2 else Rect2()
	var drop: Rect2 = pieces[1] if pieces.size() == 2 else Rect2()
	var column_x: float = mouth.x + stats.pour_reach
	var l_shape: bool = absf(foot.position.x - mouth.x) <= 1.0 and absf(foot.end.x - column_x) <= 1.0 \
			and absf(foot.get_center().y - mouth.y) <= 1.0 and absf(foot.size.y - 2.0 * half) <= 1.0 \
			and absf(drop.get_center().x - column_x) <= 1.0 and absf(drop.position.y - mouth.y) <= 1.0 \
			and absf(drop.end.y - (head_y + VomitPour.CONTACT_DEPTH)) <= LENGTH_TOLERANCE
	return report(pouring and l_shape and late and absf(lost - expected) <= SP_TOLERANCE
			and lost_after_stop > 0.0 and gone,
			"Pour off a ledge, %.1f s: poured %s; an L, foot %s and fall %s %s; got to him %d frames after it started (%d expected) %s; he lost %.2f SP (%.1f expected), %.2f of it after the mouth stopped; gone %s"
			% [SHORT_POUR, pouring, foot, drop, l_shape, frames_to_him, expected_frames, late, lost,
			expected, lost_after_stop, gone])


## The man under a long pour: the stream stops on his head; once he steps out from under it, it
## falls on from there, a frame at a time, not at once, down to the floor.
func _it_stops_on_him_and_falls_on_once_he_steps_out() -> bool:
	var stats: GluttonStats = _pouring_stats(LONG_POUR)
	var floors: Array[Node] = _make_ledge()
	var glutton: Glutton = await _spawn_glutton(stats, Glutton.ATTACK_POUR)
	var man: Player = await spawn_on_floor(Vector2(_stream_x(glutton, stats), LOWER_Y + SPAWN_Y))
	var head_y: float = man.position.y - body_size(man).y
	await wait_until(func() -> bool: return not _streams().is_empty(), WAIT_FRAMES)
	var stream: VomitPour = _streams()[0] if not _streams().is_empty() else null
	var down: Callable = func() -> bool:
		return is_instance_valid(stream) and stream.get_front() >= stream.get_length()
	await wait_until(down, WAIT_FRAMES)
	var on_him: float = _drop_end(stream)
	man.global_position.x += STEP_OUT
	await physics_frame
	await physics_frame
	var just_after: float = _drop_end(stream)
	await wait_until(down, WAIT_FRAMES)
	var on_floor: float = _drop_end(stream)
	floors.append_array([glutton, man])
	await _clear(floors)
	var stopped: bool = absf(on_him - (head_y + VomitPour.CONTACT_DEPTH)) <= LENGTH_TOLERANCE
	var falls_on: bool = just_after < LOWER_Y - STEP_OUT_FALL_MARGIN
	var to_floor: bool = absf(on_floor - (LOWER_Y + VomitPour.CONTACT_DEPTH)) <= LENGTH_TOLERANCE
	return report(stopped and falls_on and to_floor,
			"Pour on the man: stopped on his head at y %.0f (head %.0f) %s; stepped out, it was at y %.0f two frames on, still falling %s, and then down at y %.0f (floor %d) %s"
			% [on_him, head_y, stopped, just_after, falls_on, on_floor, LOWER_Y, to_floor])


## How far down, in the world, the stream's fall reaches now; 0 with none.
func _drop_end(stream: VomitPour) -> float:
	if not is_instance_valid(stream):
		return 0.0
	return stream.get_world_pieces()[1].end.y


## Off a ledge FAR_FLOOR_Y above the floor, past the old 1200 px: with no Pour Max Length the
## stream falls all the way down to the floor; with Pour Max Length LIMITED_FALL, it stops that far
## down from the mouth, in the air.
func _with_no_limit_it_falls_to_a_far_floor() -> bool:
	var lengths: Array[float] = []
	for limit: float in [0.0, LIMITED_FALL]:
		var stats: GluttonStats = _pouring_stats(SHORT_POUR)
		stats.pour_max_length = limit
		var floors: Array[Node] = [make_platform(-FLOOR_HALF_WIDTH, LEDGE_RIGHT),
				make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH, FAR_FLOOR_Y)]
		var glutton: Glutton = await _spawn_glutton(stats, Glutton.ATTACK_POUR)
		var mouth_y: float = glutton.get_mouth_position().y
		await wait_until(func() -> bool: return not _streams().is_empty(), WAIT_FRAMES)
		lengths.append(_streams()[0].get_length() - stats.pour_reach if not _streams().is_empty()
				else -1.0)
		lengths.append(FAR_FLOOR_Y - mouth_y + VomitPour.CONTACT_DEPTH)
		floors.append(glutton)
		await _clear(floors)
	var endless: bool = absf(lengths[0] - lengths[1]) <= LENGTH_TOLERANCE
	var limited: bool = absf(lengths[2] - LIMITED_FALL) <= LENGTH_TOLERANCE
	return report(endless and limited,
			"Pour off a ledge %d px high: with no limit it fell %.0f px (%.0f to the floor) %s; limited to %d px it fell %.0f px %s"
			% [FAR_FLOOR_Y, lengths[0], lengths[1], endless, LIMITED_FALL, lengths[2], limited])


## A glutton at the edge of a ledge that only pours pours with no man anywhere: the pour needs none.
func _it_pours_with_no_man_about() -> bool:
	var stats: GluttonStats = _pouring_stats(SHORT_POUR)
	var floors: Array[Node] = _make_ledge()
	var glutton: Glutton = await _spawn_glutton(stats, Glutton.ATTACK_POUR)
	var poured: bool = await wait_until(
			func() -> bool: return glutton.get_state() == Glutton.State.POUR, WAIT_FRAMES)
	floors.append(glutton)
	await _clear(floors)
	return report(poured, "No man about, at a ledge's edge: poured %s" % poured)


## On flat floor, with no edge for its stream to fall off, a glutton that only pours never does.
func _it_never_pours_away_from_an_edge() -> bool:
	var stats: GluttonStats = _pouring_stats(SHORT_POUR)
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var glutton: Glutton = await _spawn_glutton(stats, Glutton.ATTACK_POUR)
	var seen: Array[Glutton.State] = _states_seen(glutton)
	await wait_frames(2 * MEASURE_FRAMES)
	await _clear([ground, glutton])
	return report(not seen.has(Glutton.State.POUR) and not seen.has(Glutton.State.WARNING),
			"Only pouring, on flat floor: warned %s, poured %s"
			% [seen.has(Glutton.State.WARNING), seen.has(Glutton.State.POUR)])


## At a ledge's edge with a wall just past it, in the way of the foot of its L, a glutton that only
## pours never does: it never pours into a wall.
func _it_never_pours_into_a_wall() -> bool:
	var stats: GluttonStats = _pouring_stats(SHORT_POUR)
	var floors: Array[Node] = _make_ledge()
	floors.append(make_wall(WALL_BY_LEDGE_LEFT, WALL_BY_LEDGE_LEFT + WALL_BY_LEDGE_WIDTH,
			-WALL_HEIGHT, LOWER_Y))
	var glutton: Glutton = await _spawn_glutton(stats, Glutton.ATTACK_POUR)
	var seen: Array[Glutton.State] = _states_seen(glutton)
	await wait_frames(2 * MEASURE_FRAMES)
	floors.append(glutton)
	await _clear(floors)
	return report(not seen.has(Glutton.State.POUR),
			"Only pouring, a wall %d px past its mouth: poured %s"
			% [WALL_BY_LEDGE_LEFT - 50, seen.has(Glutton.State.POUR)])


## The man stands under the stream, far below the ledge, and raises his crucifix once it hurts him:
## the stream's fall stops at the edge of the crucifix's reach, as on a floor, an umbrella over him,
## and what of it was already inside splashes out once, as harmless spray; it takes no more SP
## from him. Let down, it falls on from there onto him, and hurts
## him again.
func _the_crucifix_stops_the_pour_at_its_reach_and_sprays_it() -> bool:
	var stats: GluttonStats = _pouring_stats(LONG_POUR)
	var floors: Array[Node] = [make_platform(-FLOOR_HALF_WIDTH, LEDGE_RIGHT),
			make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH, REACH_FLOOR_Y)]
	var glutton: Glutton = await _spawn_glutton(stats, Glutton.ATTACK_POUR)
	var man: Player = await spawn_on_floor(Vector2(_stream_x(glutton, stats),
			REACH_FLOOR_Y + SPAWN_Y))
	var stand_in: StandInInput = put_a_stand_in(man)
	var crucifix: Crucifix = man.get_node(^"Crucifix") as Crucifix
	var start_sp: float = man.soul_points.get_sp()
	var hit: bool = await wait_until(func() -> bool: return man.soul_points.get_sp() < start_sp,
			WAIT_FRAMES)
	stand_in.crucifix_held = true
	await wait_until(crucifix.is_raised, MEASURE_FRAMES)
	await wait_frames(REACH_SETTLE_FRAMES)
	var streams: Array[VomitPour] = _streams()
	var stream: VomitPour = streams[0] if not streams.is_empty() else null
	var top: float = crucifix.global_position.y - crucifix.stats.repel_radius + VomitPour.CONTACT_DEPTH
	var landed_at: float = _drop_end(stream)
	var at_the_edge: bool = absf(landed_at - top) <= REACH_TOLERANCE \
			and stream != null and stream.is_held_off()
	var held_sp: float = man.soul_points.get_sp()
	var lowest_sp: float = held_sp
	var spray: Array[VomitSpit] = []
	var watch: Array[bool] = [true, false]
	var splashed_late: bool = false
	for frame: int in MEASURE_FRAMES:
		await physics_frame
		lowest_sp = minf(lowest_sp, man.soul_points.get_sp())
		for drop: VomitSpit in _spits():
			if drop not in spray:
				spray.append(drop)
				watch[0] = watch[0] and drop.is_spill()
				splashed_late = splashed_late or frame > 0
		_watch_flung_off(spray, crucifix, watch)
	var kept_off: bool = lowest_sp >= held_sp
	var sprays_off: bool = watch[0] and not watch[1]
	var sprayed: bool = spray.size() > 1 and sprays_off and not splashed_late
	stand_in.crucifix_held = false
	await wait_until(func() -> bool: return not crucifix.is_raised(), MEASURE_FRAMES)
	var let_down_sp: float = man.soul_points.get_sp()
	var hurt_again: bool = await wait_until(
			func() -> bool: return man.soul_points.get_sp() < let_down_sp, WAIT_FRAMES)
	floors.append_array([glutton, man])
	await _clear(floors)
	return report(hit and at_the_edge and sprayed and kept_off and hurt_again,
			"Pour and the crucifix: hurt first %s; stopped at y %.1f (edge of its reach %.1f) %s; splashed %d drops once %s, all harmless and out for good %s; no SP lost %s; let down, hurt again %s"
			% [hit, landed_at, top, at_the_edge, spray.size(), not splashed_late, sprays_off, kept_off,
			hurt_again])


## Marks, in watch[1], any of drops that has been out of crucifix's reach and is back in it: what
## the crucifix flings off never comes back. A drop is out once its body is past the reach.
func _watch_flung_off(drops: Array[VomitSpit], crucifix: Crucifix, watch: Array[bool]) -> void:
	for drop: VomitSpit in drops:
		if not is_instance_valid(drop) or drop.is_queued_for_deletion():
			continue
		var gap: float = drop.global_position.distance_to(crucifix.global_position)
		var outside: bool = gap > crucifix.stats.repel_radius + SPIT_RADIUS
		if outside:
			drop.set_meta(&"was_out", true)
		elif drop.has_meta(&"was_out") and gap < crucifix.stats.repel_radius:
			watch[1] = true


## The spits in root, spray included.
func _spits() -> Array[VomitSpit]:
	var found: Array[VomitSpit] = []
	for child: Node in root.get_children():
		if child is VomitSpit and not child.is_queued_for_deletion():
			found.append(child as VomitSpit)
	return found


## The man's crucifix up, a spit flung at him from outside its radius, and one already inside it
## going at him: neither takes SP from him; each bounces off the edge of the crucifix's reach, never
## back in it, and makes a puddle on the floor, outside it.
func _the_crucifix_pushes_the_spit_off_to_puddle_outside_its_reach() -> bool:
	var lines: PackedStringArray = []
	var all_right: bool = true
	for inside: bool in [false, true]:
		var stats: GluttonStats = load(STATS_PATH) as GluttonStats
		var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
		var man: Player = await spawn_on_floor(Vector2(TARGET_X, SPAWN_Y))
		var stand_in: StandInInput = put_a_stand_in(man)
		var crucifix: Crucifix = man.get_node(^"Crucifix") as Crucifix
		stand_in.crucifix_held = true
		await wait_until(crucifix.is_raised, MEASURE_FRAMES)
		await wait_frames(REACH_SETTLE_FRAMES)
		var start_sp: float = man.soul_points.get_sp()
		var spit: VomitSpit = null
		if inside:
			spit = SPIT_SCENE.instantiate() as VomitSpit
			spit.position = crucifix.global_position + INSIDE_SPIT_OFFSET
			root.add_child(spit)
			spit.launch(stats, INSIDE_SPIT_VELOCITY)
		else:
			spit = _fling(stats, man.global_position)
		var watch: Array[bool] = [true, false]
		var puddled: bool = false
		for _frame: int in WAIT_FRAMES:
			await physics_frame
			_watch_flung_off([spit], crucifix, watch)
			if not _puddles().is_empty():
				puddled = true
				break
		var once: bool = not watch[1]
		var lost: bool = man.soul_points.get_sp() < start_sp
		var gap: float = absf(_puddles()[0].global_position.x - man.global_position.x) \
				if puddled else 0.0
		var outside: bool = gap >= crucifix.stats.repel_radius * REACH_OUTSIDE_SHARE
		stand_in.crucifix_held = false
		var nodes: Array[Node] = [ground, man]
		nodes.append_array(_puddles())
		await _clear(nodes)
		var right: bool = puddled and not lost and outside and once
		all_right = all_right and right
		lines.append("%s: puddle %s, %.0f px from him, outside %s, never back in its reach %s, SP lost %s"
				% ["already inside" if inside else "flung from outside", puddled, gap, outside, once,
				lost])
	return report(all_right, "Spit and the crucifix: " + "; ".join(lines))


## On a ledge's edge, with the man in its sight below where its stream falls and quick waits, a
## glutton with no attacks never vomits, one that only spits never pours, and one that only pours
## never spits.
func _its_attacks_switch_holds() -> bool:
	var lines: PackedStringArray = []
	var all_right: bool = true
	for attacks: int in [0, Glutton.ATTACK_SPIT, Glutton.ATTACK_POUR]:
		var stats: GluttonStats = _pouring_stats(SWITCH_POUR)
		stats.spit_interval_min = QUICK_WAIT
		stats.spit_interval_max = QUICK_WAIT
		var floors: Array[Node] = _make_ledge()
		var glutton: Glutton = await _spawn_glutton(stats, attacks)
		var man: Player = await spawn_on_floor(Vector2(_stream_x(glutton, stats),
				LOWER_Y + SPAWN_Y))
		var seen: Array[Glutton.State] = _states_seen(glutton)
		await wait_frames(SWITCH_FRAMES)
		floors.append_array([glutton, man])
		await _clear(floors)
		var spat: bool = seen.has(Glutton.State.SPIT)
		var poured: bool = seen.has(Glutton.State.POUR)
		var right: bool = spat == (attacks & Glutton.ATTACK_SPIT != 0) \
				and poured == (attacks & Glutton.ATTACK_POUR != 0)
		all_right = all_right and right
		lines.append("attacks %d: spat %s, poured %s %s" % [attacks, spat, poured, right])
	return report(all_right, "Attacks switch: " + "; ".join(lines))


## With LAST_SP left, a spit of Spit Damage kills the man, and his death is put down to the vomit.
func _the_vomit_kills_him_once_his_sp_runs_out() -> bool:
	var stats: GluttonStats = load(STATS_PATH) as GluttonStats
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await spawn_on_floor(Vector2(TARGET_X, SPAWN_Y))
	man.soul_points.take_damage(man.soul_points.get_sp() - LAST_SP)
	_fling(stats, man.global_position)
	var died: bool = await wait_until(man.is_dead, WAIT_FRAMES)
	var cause: StringName = man.get_death_cause()
	await _clear([ground, man])
	return report(died and cause == SpDrainArea.VOMIT_CAUSE,
			"Spit of %.0f SP on a man with %.0f: dead %s, of '%s'"
			% [stats.spit_damage, LAST_SP, died, cause])


## The README's layers: the glutton's body on enemy, against world, player and one-way platforms;
## what its vomit hurts with on enemy_hitbox, looking for the man's body on player; the spit itself
## on no layer, against world and one-way platforms, and the stream landing on those and the man;
## the Repellables of the glutton, the spit and the stream on repellable, looking for nothing; its
## sight and its bounce pad looking for the man on player.
func _the_vomit_is_on_the_readme_layers() -> bool:
	var glutton: Glutton = GLUTTON_SCENE.instantiate() as Glutton
	var spit: VomitSpit = SPIT_SCENE.instantiate() as VomitSpit
	var puddle: VomitPuddle = PUDDLE_SCENE.instantiate() as VomitPuddle
	var pour: VomitPour = POUR_SCENE.instantiate() as VomitPour
	var world: int = _bit_of("world")
	var player: int = _bit_of("player")
	var one_way: int = _bit_of("one_way_platform")
	var hurts: int = _bit_of("enemy_hitbox")
	var repellable: Area2D = glutton.get_node(^"%Repellable") as Area2D
	var checks: Dictionary[String, bool] = {
		"body": glutton.collision_layer == _bit_of("enemy")
				and glutton.collision_mask == world | player | one_way,
		"pour": _is_on(pour, hurts, player)
				and (pour.get_node(^"Landing") as ShapeCast2D).collision_mask
						== world | player | one_way,
		"spit": spit.collision_layer == 0 and spit.collision_mask == world | one_way,
		"spit's hit": _is_on(spit.get_node(^"HitArea") as Area2D, hurts, player),
		"puddle": _is_on(puddle, hurts, player),
		"repellable": repellable.collision_layer == _bit_of("repellable")
				and repellable.collision_mask == 0,
		"spit's repellable": _is_repellable(spit.get_node(^"Repellable") as Area2D),
		"pour's repellable": _is_repellable(pour.get_node(^"Repellable") as Area2D),
		"sight": _is_on(glutton.get_node(^"%SightArea") as Area2D, 0, player),
		"bounce pad": _is_on(glutton.get_node(^"%BouncePad") as Area2D, 0, player),
	}
	glutton.free()
	spit.free()
	puddle.free()
	pour.free()
	return report(not checks.values().has(false), "Collision layers as in the README: %s" % checks)


## A glutton with a short sight and quick waits never vomits at a man out of its sight; once he is
## inside it, it warns and spits, and the spit takes Spit Damage from him.
func _it_vomits_only_at_a_man_in_its_sight() -> bool:
	var stats: GluttonStats = (load(STATS_PATH) as GluttonStats).duplicate() as GluttonStats
	stats.patrol_width = 0.0
	stats.sight_distance = SHORT_SIGHT
	stats.spit_interval_min = QUICK_WAIT
	stats.spit_interval_max = 2.0 * QUICK_WAIT
	stats.warning_time = QUICK_WAIT
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var glutton: Glutton = await _spawn_glutton(stats, Glutton.ATTACK_SPIT)
	var man: Player = await spawn_on_floor(Vector2(OUT_OF_SIGHT_X, SPAWN_Y))
	var warnings: Array[int] = [0]
	var count_warnings: Callable = func(_previous: Glutton.State, current: Glutton.State) -> void:
		if current == Glutton.State.WARNING:
			warnings[0] += 1
	glutton.state_changed.connect(count_warnings)
	var lost: Array[float] = [0.0]
	man.soul_points.damaged.connect(func(amount: float) -> void: lost[0] += amount)
	await wait_frames(2 * MEASURE_FRAMES)
	var quiet: bool = warnings[0] == 0 and lost[0] == 0.0
	man.global_position = Vector2(IN_SIGHT_X, man.global_position.y)
	var hit: bool = await wait_until(func() -> bool: return lost[0] > 0.0, WAIT_FRAMES)
	await _clear([ground, glutton, man])
	return report(quiet and hit and warnings[0] >= 1 and absf(lost[0] - stats.spit_damage) <= 0.001,
			"Sight of %d px: with the man %d px off, no warning and no SP lost %s; %d px off, warned %d times and he lost %.1f SP %s"
			% [SHORT_SIGHT, OUT_OF_SIGHT_X, quiet, IN_SIGHT_X, warnings[0], lost[0], hit])


## A spit flung from MOUTH at target, in root, with stats.
func _fling(stats: GluttonStats, target: Vector2) -> VomitSpit:
	var spit: VomitSpit = SPIT_SCENE.instantiate() as VomitSpit
	spit.position = MOUTH
	root.add_child(spit)
	spit.launch_at(stats, target)
	return spit


## The puddles in root, where spits flung by _fling leave them.
func _puddles() -> Array[VomitPuddle]:
	var found: Array[VomitPuddle] = []
	for child: Node in root.get_children():
		if child is VomitPuddle and not child.is_queued_for_deletion():
			found.append(child as VomitPuddle)
	return found


## Stats for a glutton that stands where it is put and pours soon and often, pour_time seconds at a
## time.
func _pouring_stats(pour_time: float) -> GluttonStats:
	var stats: GluttonStats = (load(STATS_PATH) as GluttonStats).duplicate() as GluttonStats
	stats.patrol_width = 0.0
	stats.pour_interval_min = QUICK_WAIT
	stats.pour_interval_max = QUICK_WAIT
	stats.warning_time = QUICK_WAIT
	stats.pour_time = pour_time
	return stats


## How many physics frames the stream takes from the mouth to drop px below it, Pour Reach ahead:
## its front played out on the frames the stream runs on.
func _frames_to_fall(stats: GluttonStats, drop: float) -> int:
	var frame_time: float = 1.0 / Engine.physics_ticks_per_second
	var frames: int = 0
	while VomitPour.distance_at(frames * frame_time, stats.pour_speed, stats.pour_gravity,
			stats.pour_reach) < stats.pour_reach + drop and frames < WAIT_FRAMES:
		frames += 1
	return frames


## The streams in root, where gluttons put them.
func _streams() -> Array[VomitPour]:
	var found: Array[VomitPour] = []
	for child: Node in root.get_children():
		if child is VomitPour and not child.is_queued_for_deletion():
			found.append(child as VomitPour)
	return found


## Every state glutton changes to from now on, as it changes to it.
func _states_seen(glutton: Glutton) -> Array[Glutton.State]:
	var seen: Array[Glutton.State] = []
	var note: Callable = func(_previous: Glutton.State, current: Glutton.State) -> void:
		seen.append(current)
	glutton.state_changed.connect(note)
	return seen


## A ledge whose top is at y = 0 and whose right end is LEDGE_RIGHT, just past the front of a
## glutton put at x = 0, and a floor LOWER_Y under it, reaching past the ledge's end.
func _make_ledge() -> Array[Node]:
	return [make_platform(-FLOOR_HALF_WIDTH, LEDGE_RIGHT),
			make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH, LOWER_Y)]


## Where along the floor the stream of a glutton facing right falls: Pour Reach past its mouth.
func _stream_x(glutton: Glutton, stats: GluttonStats) -> float:
	return glutton.get_mouth_position().x + stats.pour_reach


## A glutton at x = 0, facing right, with stats and attacks, once it has landed.
func _spawn_glutton(stats: GluttonStats, attacks: int) -> Glutton:
	var glutton: Glutton = GLUTTON_SCENE.instantiate() as Glutton
	glutton.stats = stats
	glutton.attacks = attacks
	glutton.position = Vector2(0.0, SPAWN_Y)
	root.add_child(glutton)
	await wait_until(glutton.is_on_floor)
	return glutton


## True when area is on layer and looks on mask.
func _is_on(area: Area2D, layer: int, mask: int) -> bool:
	return area != null and area.collision_layer == layer and area.collision_mask == mask


func _bit_of(layer_name: String) -> int:
	for layer: int in range(1, PHYSICS_LAYERS + 1):
		if ProjectSettings.get_setting("layer_names/2d_physics/layer_%d" % layer, "") == layer_name:
			return 1 << (layer - 1)
	return 0


## Takes out what a case made, and every spit and puddle left in root, at the end of the frame, and
## waits for it.
func _clear(nodes: Array[Node]) -> void:
	for child: Node in root.get_children():
		if child is VomitSpit or child is VomitPuddle or child is VomitPour:
			nodes.append(child)
	for node: Node in nodes:
		if is_instance_valid(node):
			node.queue_free()
	await physics_frame


## True when area is on the repellable layer, looking for nothing, as the crucifix finds it.
func _is_repellable(area: Area2D) -> bool:
	return area.collision_layer == _bit_of("repellable") and area.collision_mask == 0 \
			and not area.monitoring
