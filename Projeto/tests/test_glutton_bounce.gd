# Checks the glutton as a trampoline (S3.27).
extends "res://tests/support/player_test.gd"

const GLUTTON_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/glutton.tscn")
const BOUNCE_PAD: NodePath = ^"%BouncePad"
const ONE_WAY_LAYER_NAME: String = "one_way_platform"
const PHYSICS_LAYERS: int = 32
const SPAWN_Y: float = -2.0
## How high over the glutton the man is dropped onto it.
const DROP_Y: float = -500.0
## Where the man starts running at the glutton's side from.
const RUN_FROM_X: float = -200.0
## How far off the throw's height, in px, the man's peak may be: the frame he is thrown on.
const HEIGHT_TOLERANCE: float = 4.0
const WAIT_FRAMES: int = 180
## The one-way platform of the case from below: higher than the man's own jump.
const SHELF_HALF_WIDTH: float = 150.0
const SHELF_TOP: float = -300.0
const SHELF_THICKNESS: float = 24.0
## Where the man jumps from under the shelf: beside the glutton.
const BESIDE_X: float = -54.0
const UNDER_X: float = 0.0
## How far across, in px, his run takes him at least on the way up the throw.
const STEER_DISTANCE: float = 100.0
## The vomit case: quick waits, three seconds of bouncing.
const QUICK_WAIT: float = 0.1
## Where the man is dropped onto the glutton, off its middle, on the slope of its round top.
const OFF_MIDDLE_XS: Array[float] = [20.0, 35.0, -40.0]
## How fast across, in px/s, a throw straight up may still carry him.
const STRAIGHT_SPEED: float = 1.0
## The leaning case: a second against its side.
const LEANING_FRAMES: int = 60
const BOUNCING_FRAMES: int = 180
const BESIDE_FLOOR_X: float = 250.0
## The press case: Jump pressed this many frames before he lands on it, or after it throws him.
const PRESS_FRAMES: int = 3
## The side case: frames watched after the jump up its side, and the one Jump is pressed again on.
const SIDE_JUMP_FRAMES: int = 20
const SIDE_JUMP_AGAIN_FRAME: int = 6
## Frames the glutton is left to settle after the first drop of the press case.
const SETTLE_FRAMES: int = 60
## The case of the same height: how far off its middle he falls, from how high, and how far apart, in px,
## the tops may be.
const SAME_HEIGHT_XS: Array[float] = [0.0, 30.0, -44.0, 50.0]
const SAME_HEIGHT_DROPS: Array[float] = [-130.0, -180.0, -307.0, -500.0, -900.0]
const SAME_HEIGHT_TOLERANCE: float = 3.0


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(await _landing_on_it_throws_him_up(true))
	results.append(await _landing_on_it_throws_him_up(false))
	results.append(await _a_jump_pressed_about_the_throw_never_takes_its_place(-PRESS_FRAMES))
	results.append(await _a_jump_pressed_about_the_throw_never_takes_its_place(PRESS_FRAMES))
	results.append(await _landing_off_its_middle_throws_him_straight_up())
	results.append(await _every_throw_tops_out_at_the_same_height())
	results.append(await _leaning_on_its_side_never_throws_him())
	results.append(await _its_side_is_no_wall())
	results.append(await _landing_on_it_he_steers_on_the_way_up())
	results.append(await _jumping_by_its_side_is_not_thrown_on_the_way_up())
	results.append(await _it_never_vomits_while_he_bounces_on_it())
	results.append(await _from_below_he_is_never_thrown(BESIDE_X, "beside it", true))
	results.append(await _from_below_he_is_never_thrown(UNDER_X, "right under it", false))
	finish(results)


## Dropped onto a glutton, the man is thrown Bounce Jump Share times his Jump Height up from where.
func _landing_on_it_throws_him_up(holds_jump: bool) -> bool:
	var ground: StaticBody2D = make_platform(-600.0, 600.0)
	var glutton: Glutton = await _spawn_glutton(Vector2(0.0, SPAWN_Y))
	var man: Player = spawn_player(Vector2(0.0, DROP_Y))
	put_a_stand_in(man).hold_jump = holds_jump
	var measured: Array[float] = await _throw_of(man, glutton)
	var share: float = glutton.stats.bounce_jump_share
	var jump_height: float = man.stats.jump_height
	await _clear([ground, glutton, man])
	var expected: float = share * jump_height
	return report(not measured.is_empty() and absf(measured[0] - expected) <= HEIGHT_TOLERANCE,
			"Landing on it, Jump held %s: thrown %s px up (%.2f x his %d px jump = %.0f)"
			% [holds_jump, _height_text(measured), share, jump_height, expected])


## Jump pressed frames before he lands on it (negative) or after it throws him: still its throw, not a jump.
func _a_jump_pressed_about_the_throw_never_takes_its_place(frames: int) -> bool:
	var ground: StaticBody2D = make_platform(-600.0, 600.0)
	var glutton: Glutton = await _spawn_glutton(Vector2(0.0, SPAWN_Y))
	var pad: BouncePad = glutton.get_node(BOUNCE_PAD) as BouncePad
	var thrown: Array[Vector2] = []
	pad.touched.connect(func(touched: Player) -> void:
		if thrown.is_empty():
			thrown.append(Vector2(Engine.get_physics_frames(), touched.position.y)))
	# A first drop finds the frame it throws him on; a second, the same, takes the press.
	var land_after: int = await _frames_to_be_thrown(thrown)
	thrown.clear()
	var man: Player = spawn_player(Vector2(0.0, DROP_Y))
	var stand_in: StandInInput = put_a_stand_in(man)
	stand_in.hold_jump = true
	var highest_y: float = INF
	for frame: int in WAIT_FRAMES:
		if frame == land_after + frames:
			stand_in.press_jump()
		await physics_frame
		if thrown.is_empty():
			continue
		highest_y = minf(highest_y, man.position.y)
		if frame > land_after + maxi(frames, 0) and man.velocity.y >= 0.0:
			break
	var measured: Array[float] = []
	if not thrown.is_empty():
		measured.append(thrown[0].y - highest_y)
	var share: float = glutton.stats.bounce_jump_share
	var jump_height: float = man.stats.jump_height
	await _clear([ground, glutton, man])
	var expected: float = share * jump_height
	var when: String = "%d frames before he lands on it" % -frames if frames < 0 \
			else "%d frames after it throws him" % frames
	return report(not measured.is_empty() and absf(measured[0] - expected) <= HEIGHT_TOLERANCE,
			"Jump pressed %s: thrown %s px up (%.0f expected, his own jump is %d)"
			% [when, _height_text(measured), expected, jump_height])


## Drops the man from DROP_Y with no press: the frames, from his first, until it throws him.
func _frames_to_be_thrown(thrown: Array[Vector2]) -> int:
	var man: Player = spawn_player(Vector2(0.0, DROP_Y))
	var first: int = Engine.get_physics_frames()
	await wait_until(func() -> bool: return not thrown.is_empty(), WAIT_FRAMES)
	var frames: int = int(thrown[0].x) - first if not thrown.is_empty() else -1
	await remove_player(man)
	await wait_frames(SETTLE_FRAMES)
	return frames


## Dropped onto the glutton off its middle, on the slope of its round top, with no run.
func _landing_off_its_middle_throws_him_straight_up() -> bool:
	var lines: PackedStringArray = []
	var all_straight: bool = true
	for x: float in OFF_MIDDLE_XS:
		var ground: StaticBody2D = make_platform(-600.0, 600.0)
		var glutton: Glutton = await _spawn_glutton(Vector2(0.0, SPAWN_Y))
		var man: Player = spawn_player(Vector2(x, DROP_Y))
		put_a_stand_in(man)
		var measured: Array[float] = await _throw_of(man, glutton)
		var expected: float = glutton.stats.bounce_jump_share * man.stats.jump_height
		if not measured.is_empty():
			# From its top, not from where on its slope he came down.
			measured[0] += glutton.position.y - KnockOff.box_of(glutton).size.y - measured[3]
		await _clear([ground, glutton, man])
		var straight: bool = not measured.is_empty() and absf(measured[1]) <= STRAIGHT_SPEED \
				and absf(measured[0] - expected) <= HEIGHT_TOLERANCE
		all_straight = all_straight and straight
		lines.append("%d px off: %s px up, %s px/s across %s" % [x, _height_text(measured),
				"%.0f" % measured[1] if not measured.is_empty() else "none", straight])
	return report(all_straight, "Landing off its middle: " + "; ".join(lines))


## From near and far falls, on its middle and its edges, each throw tops out at the same height over it.
func _every_throw_tops_out_at_the_same_height() -> bool:
	var ground: StaticBody2D = make_platform(-600.0, 600.0)
	var glutton: Glutton = await _spawn_glutton(Vector2(0.0, SPAWN_Y))
	var lowest: float = INF
	var highest: float = 0.0
	var missed: int = 0
	for x: float in SAME_HEIGHT_XS:
		for drop: float in SAME_HEIGHT_DROPS:
			var man: Player = spawn_player(Vector2(x, drop))
			put_a_stand_in(man)
			var measured: Array[float] = await _throw_of(man, glutton)
			if measured.is_empty():
				missed += 1
			else:
				var top: float = glutton.position.y - (measured[3] - measured[0])
				lowest = minf(lowest, top)
				highest = maxf(highest, top)
			await remove_player(man)
	await _clear([ground, glutton])
	return report(missed == 0 and highest - lowest <= SAME_HEIGHT_TOLERANCE,
			"%d falls at %s px across: each throw tops out %.1f to %.1f px over its feet, %d not thrown"
			% [SAME_HEIGHT_XS.size() * SAME_HEIGHT_DROPS.size(), SAME_HEIGHT_XS, lowest, highest, missed])


## Running into the glutton's side on its floor, the man leans on it, its body stopping him.
func _leaning_on_its_side_never_throws_him() -> bool:
	var ground: StaticBody2D = make_platform(-600.0, 600.0)
	var glutton: Glutton = await _spawn_glutton(Vector2(0.0, SPAWN_Y))
	var man: Player = await spawn_on_floor(Vector2(RUN_FROM_X, SPAWN_Y))
	put_a_stand_in(man).run_direction = 1.0
	var thrown: Array[bool] = [false]
	var note: Callable = func(_man: Player) -> void: thrown[0] = true
	(glutton.get_node(BOUNCE_PAD) as BouncePad).touched.connect(note)
	var on_floor: bool = true
	for _frame: int in LEANING_FRAMES:
		await physics_frame
		on_floor = on_floor and man.is_on_floor()
	var gap: float = glutton.position.x - glutton.get_half_size().x - (man.position.x
			+ body_size(man).x / 2.0)
	await _clear([ground, glutton, man])
	return report(not thrown[0] and on_floor and gap <= 1.0,
			"Leaning on its side for %d frames: thrown %s, on the floor all along %s, %.2f px from it"
			% [LEANING_FRAMES, thrown[0], on_floor, gap])


## Jumping up its side while running into it, Jump again: its side is no wall to slide or jump off.
func _its_side_is_no_wall() -> bool:
	var ground: StaticBody2D = make_platform(-600.0, 600.0)
	var glutton: Glutton = await _spawn_glutton(Vector2(0.0, SPAWN_Y))
	var man: Player = await spawn_on_floor(Vector2(RUN_FROM_X, SPAWN_Y))
	var stand_in: StandInInput = put_a_stand_in(man)
	stand_in.run_direction = 1.0
	stand_in.hold_jump = true
	var walls: Array[String] = []
	man.got_on_wall.connect(func() -> void: walls.append("on its side"))
	man.wall_jumped.connect(func(_late: int, _buffered: int) -> void: walls.append("wall jump"))
	await wait_frames(LEANING_FRAMES)
	stand_in.press_jump()
	var touched_in_air: bool = false
	for frame: int in SIDE_JUMP_FRAMES:
		await physics_frame
		if not man.is_on_floor() and man.is_on_wall():
			touched_in_air = true
		if frame == SIDE_JUMP_AGAIN_FRAME:
			stand_in.press_jump()
	await _clear([ground, glutton, man])
	return report(touched_in_air and walls.is_empty(),
			"Up its side, running into it, Jump again: touched it in the air %s; as a wall: %s"
			% [touched_in_air, walls])


## Jumping straight up right by the glutton's side, inside its pad's reach.
func _jumping_by_its_side_is_not_thrown_on_the_way_up() -> bool:
	var ground: StaticBody2D = make_platform(-600.0, 600.0)
	var glutton: Glutton = await _spawn_glutton(Vector2(0.0, SPAWN_Y))
	var probe: Player = PLAYER_SCENE.instantiate() as Player
	var man_half: float = body_size(probe).x / 2.0
	probe.free()
	var man: Player = await spawn_on_floor(Vector2(-(glutton.get_half_size().x + man_half + 1.0),
			SPAWN_Y))
	var thrown_rising: Array[bool] = [false]
	var note: Callable = func(touched: Player) -> void:
		thrown_rising[0] = thrown_rising[0] or touched.velocity.y < 0.0
	(glutton.get_node(BOUNCE_PAD) as BouncePad).touched.connect(note)
	var stand_in: StandInInput = put_a_stand_in(man)
	stand_in.hold_jump = true
	stand_in.press_jump()
	var rose: float = 0.0
	var floor_y: float = man.position.y
	for _frame: int in WAIT_FRAMES:
		await physics_frame
		rose = maxf(rose, floor_y - man.position.y)
		if man.velocity.y >= 0.0 and rose > 0.0:
			break
	var height: float = 2.0 * glutton.get_half_size().y
	await _clear([ground, glutton, man])
	return report(not thrown_rising[0] and rose >= height,
			"Jumping by its side: rose %.0f px, past its top, and thrown on the way up %s"
			% [rose, thrown_rising[0]])


## Dropped onto the glutton, the man is thrown from its top.
func _landing_on_it_he_steers_on_the_way_up() -> bool:
	var ground: StaticBody2D = make_platform(-600.0, 600.0)
	var glutton: Glutton = await _spawn_glutton(Vector2(0.0, SPAWN_Y))
	var man: Player = spawn_player(Vector2(0.0, DROP_Y))
	var stand_in: StandInInput = put_a_stand_in(man)
	var run: Callable = func(_man: Player) -> void: stand_in.run_direction = 1.0
	(glutton.get_node(BOUNCE_PAD) as BouncePad).touched.connect(run)
	var measured: Array[float] = await _throw_of(man, glutton)
	var expected: float = glutton.stats.bounce_jump_share * man.stats.jump_height
	var top: float = glutton.position.y - 2.0 * glutton.get_half_size().y
	await _clear([ground, glutton, man])
	var from_top: bool = not measured.is_empty() and measured[3] <= top + 1.0
	var high: bool = not measured.is_empty() and absf(measured[0] - expected) <= HEIGHT_TOLERANCE
	var steers: bool = not measured.is_empty() and measured[2] >= STEER_DISTANCE
	return report(from_top and high and steers,
			"Landing on it: thrown from its top %s, %s px up (%.0f expected) %s, and went %s px across on the way up %s"
			% [from_top, _height_text(measured), expected, high,
			"%.0f" % measured[2] if not measured.is_empty() else "none", steers])


## A glutton with quick waits never vomits while the man bounces on it, over its top.
func _it_never_vomits_while_he_bounces_on_it() -> bool:
	var ground: StaticBody2D = make_platform(-600.0, 600.0)
	var stats: GluttonStats = _standing_stats()
	stats.sight_distance = 900.0
	stats.spit_interval_min = QUICK_WAIT
	stats.spit_interval_max = QUICK_WAIT
	stats.warning_time = QUICK_WAIT
	var glutton: Glutton = await _spawn_glutton(Vector2(0.0, SPAWN_Y), stats, Glutton.ATTACK_SPIT)
	var warnings: Array[int] = [0]
	var count_warnings: Callable = func(_previous: Glutton.State, current: Glutton.State) -> void:
		if current == Glutton.State.WARNING:
			warnings[0] += 1
	glutton.state_changed.connect(count_warnings)
	var man: Player = spawn_player(Vector2(0.0, DROP_Y))
	put_a_stand_in(man)
	var bounces: Array[int] = [0]
	var count_bounces: Callable = func(_man: Player) -> void: bounces[0] += 1
	(glutton.get_node(BOUNCE_PAD) as BouncePad).touched.connect(count_bounces)
	await wait_frames(BOUNCING_FRAMES)
	var warned_while_bouncing: int = warnings[0]
	var quiet: bool = warned_while_bouncing == 0 and bounces[0] >= 2
	man.global_position = Vector2(BESIDE_FLOOR_X, SPAWN_Y)
	man.velocity = Vector2.ZERO
	var vomits_after: bool = await wait_until(func() -> bool: return warnings[0] > 0, WAIT_FRAMES)
	await _clear([ground, glutton, man])
	return report(quiet and vomits_after,
			"Bouncing on it for %d frames: bounced %d times, warned %d times %s; by its side, it vomits %s"
			% [BOUNCING_FRAMES, bounces[0], warned_while_bouncing, quiet, vomits_after])


## A glutton on a one-way platform higher than the man jumps: jumping from under the platform.
func _from_below_he_is_never_thrown(x: float, where: String, comes_in: bool) -> bool:
	var ground: StaticBody2D = make_platform(-600.0, 600.0)
	var shelf: StaticBody2D = _make_one_way_shelf()
	var glutton: Glutton = await _spawn_glutton(Vector2(0.0, SHELF_TOP + SPAWN_Y))
	var on_shelf: bool = absf(glutton.position.y - SHELF_TOP) <= 1.0
	var man: Player = await spawn_on_floor(Vector2(x, SPAWN_Y))
	var floor_y: float = man.position.y
	var pad: BouncePad = glutton.get_node(BOUNCE_PAD) as BouncePad
	var thrown: Array[bool] = [false]
	pad.touched.connect(func(_man: Player) -> void: thrown[0] = true)
	var stand_in: StandInInput = put_a_stand_in(man)
	stand_in.hold_jump = true
	stand_in.press_jump()
	var came_in: bool = false
	var highest: float = 0.0
	var left_floor: bool = false
	for _frame: int in WAIT_FRAMES:
		await physics_frame
		came_in = came_in or pad.overlaps_body(man)
		highest = maxf(highest, floor_y - man.position.y)
		left_floor = left_floor or not man.is_on_floor()
		if left_floor and man.is_on_floor():
			break
	var back_down: bool = man.is_on_floor() and absf(man.position.y - floor_y) <= 1.0
	var jump_height: float = man.stats.jump_height
	await _clear([ground, shelf, glutton, man])
	var own_jump: bool = highest <= jump_height + HEIGHT_TOLERANCE
	return report(on_shelf and came_in == comes_in and not thrown[0] and own_jump and back_down,
			"From below, %s: glutton on the shelf %s, he came into its pad %s, thrown %s, rose %.1f px (his jump %d) and landed back under the shelf %s"
			% [where, on_shelf, came_in, thrown[0], highest, jump_height, back_down])


## Waits for the glutton's pad to throw the man, and then for the top of the throw.
func _throw_of(man: Player, glutton: Glutton) -> Array[float]:
	var pad: BouncePad = glutton.get_node(BOUNCE_PAD) as BouncePad
	var thrown_at: Array[Vector2] = []
	var on_touched: Callable = func(touched: Player) -> void:
		if thrown_at.is_empty():
			thrown_at.append(touched.position)
	pad.touched.connect(on_touched)
	if not await wait_until(func() -> bool: return not thrown_at.is_empty(), WAIT_FRAMES):
		return []
	await physics_frame
	var across: float = man.velocity.x
	var highest_y: float = man.position.y
	for _frame: int in WAIT_FRAMES:
		highest_y = minf(highest_y, man.position.y)
		if man.velocity.y >= 0.0:
			break
		await physics_frame
	return [thrown_at[0].y - highest_y, across, man.position.x - thrown_at[0].x, thrown_at[0].y]


func _height_text(measured: Array[float]) -> String:
	return "%.1f" % measured[0] if not measured.is_empty() else "never"


## The level's stats for a glutton that stands where it is put.
func _standing_stats() -> GluttonStats:
	var stats: GluttonStats = (load("res://scenes/characters/demon/glutton/glutton_stats.tres")
			as GluttonStats).duplicate() as GluttonStats
	stats.patrol_width = 0.0
	stats.sight_distance = 1.0
	return stats


## A glutton at at with stats, by default _standing_stats(), and attacks, by default none.
func _spawn_glutton(at: Vector2, stats: GluttonStats = null, attacks: int = 0) -> Glutton:
	if stats == null:
		stats = _standing_stats()
	var glutton: Glutton = GLUTTON_SCENE.instantiate() as Glutton
	glutton.stats = stats
	glutton.attacks = attacks
	glutton.position = at
	root.add_child(glutton)
	await wait_until(glutton.is_on_floor)
	return glutton


## A one-way platform, as the levels' are, from -SHELF_HALF_WIDTH to SHELF_HALF_WIDTH.
func _make_one_way_shelf() -> StaticBody2D:
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(2.0 * SHELF_HALF_WIDTH, SHELF_THICKNESS)
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = shape
	collision.one_way_collision = true
	var shelf: StaticBody2D = StaticBody2D.new()
	shelf.collision_layer = _bit_of(ONE_WAY_LAYER_NAME)
	shelf.collision_mask = 0
	shelf.position = Vector2(0.0, SHELF_TOP + SHELF_THICKNESS / 2.0)
	shelf.add_child(collision)
	root.add_child(shelf)
	return shelf


func _bit_of(layer_name: String) -> int:
	for layer: int in range(1, PHYSICS_LAYERS + 1):
		if ProjectSettings.get_setting("layer_names/2d_physics/layer_%d" % layer, "") == layer_name:
			return 1 << (layer - 1)
	return 0


## Takes out what a case made at the end of the frame, and waits for it.
func _clear(nodes: Array[Node]) -> void:
	for node: Node in nodes:
		if is_instance_valid(node):
			node.queue_free()
	await physics_frame
