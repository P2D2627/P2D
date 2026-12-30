# Checks the WindVent: a narrower vent blows stronger and a wider one weaker.
extends "res://tests/support/player_test.gd"

const VENT_SCENE: PackedScene = preload("res://scenes/objects/wind/wind_vent.tscn")
const ENEMY_LAYER: int = 4
## The mouth, high over the floor at y = 0; the column runs right from it, 128 px tall.
const MOUTH: Vector2 = Vector2(0.0, -3000.0)
const WIDTH: float = 128.0
## Where a vent is off every screen, and the frames of its gust it is watched there.
const FAR_AWAY: Vector2 = Vector2(20000.0, 30000.0)
const FAR_FRAMES: int = 10


func _initialize() -> void:
	make_platform(-4000.0, 4000.0, 0.0)
	var results: Array[bool] = []
	results.append(await _strength_goes_with_width())
	results.append(await _no_wind_before_the_gust())
	results.append(await _a_narrow_wall_shades_its_lanes())
	results.append(await _a_demon_shades_its_lanes())
	results.append(await _the_man_gets_the_gust())
	results.append(await _half_in_takes_part())
	results.append(await _the_gust_moves_its_particles())
	results.append(await _far_from_all_it_does_nothing_until_the_man_comes())
	finish(results)


## His feet alone in the column, the rest of him over it, he gets a third of the gust.
func _half_in_takes_part() -> bool:
	var player: Player = spawn_player(MOUTH + Vector2(600.0, -WIDTH / 2.0 + 20.0))
	put_a_stand_in(player)
	player.set_physics_process(false)
	var vent: WindVent = await _make_blowing_vent(player)
	await wait_frames(2)
	var wind: Vector2 = player.get_wind()
	vent.queue_free()
	await remove_player(player)
	return report(absf(wind.x - 200.0) < 1.0, "his feet alone in the column get %s" % wind)


func _strength_goes_with_width() -> bool:
	var vent: WindVent = VENT_SCENE.instantiate() as WindVent
	var strengths: Array[float] = []
	for width: float in [64.0, 128.0, 256.0]:
		vent.width = width
		strengths.append(vent.get_strength())
	vent.free()
	return report(is_equal_approx(strengths[0], 1200.0) and is_equal_approx(strengths[1], 600.0)
			and is_equal_approx(strengths[2], 300.0),
			"64, 128 and 256 px wide blow at %s px/s" % [strengths])


## While it rests and while it breathes in, nothing blows; once the gust is on, it does.
func _no_wind_before_the_gust() -> bool:
	var player: Player = spawn_player(Vector2(-2000.0, -100.0))
	var vent: WindVent = _make_vent(player)
	var point: Vector2 = MOUTH + Vector2(300.0, 0.0)
	var resting: bool = vent.get_phase() == WindVent.Phase.REST and vent.get_wind_at(point) == Vector2.ZERO
	await wait_until(func() -> bool: return vent.get_phase() == WindVent.Phase.WARN)
	var warning: bool = vent.get_wind_at(point) == Vector2.ZERO
	await wait_until(func() -> bool: return vent.get_phase() == WindVent.Phase.BLOW)
	await wait_frames(2)
	var wind: Vector2 = vent.get_wind_at(point)
	vent.queue_free()
	await remove_player(player)
	return report(resting and warning and wind.x > 590.0 and absf(wind.y) < 0.01,
			"resting %s, breathing in %s, then blowing %s" % [resting, warning, wind])


## A wall across the top half of the column, 400 px out: behind it the top half is still.
func _a_narrow_wall_shades_its_lanes() -> bool:
	var player: Player = spawn_player(Vector2(-2000.0, -100.0))
	var wall: StaticBody2D = make_wall(400.0, 440.0, MOUTH.y - WIDTH / 2.0 - 10.0, MOUTH.y)
	var vent: WindVent = await _make_blowing_vent(player)
	var behind_top: Vector2 = vent.get_wind_at(MOUTH + Vector2(800.0, -40.0))
	var behind_bottom: Vector2 = vent.get_wind_at(MOUTH + Vector2(800.0, 40.0))
	var before_top: Vector2 = vent.get_wind_at(MOUTH + Vector2(200.0, -40.0))
	var behind_mouth: Vector2 = vent.get_wind_at(MOUTH + Vector2(-100.0, 0.0))
	vent.queue_free()
	wall.queue_free()
	await remove_player(player)
	return report(behind_top == Vector2.ZERO and behind_bottom.x > 0.0 and before_top.x > 0.0
			and behind_mouth == Vector2.ZERO,
			"behind the wall, top %s and bottom %s; before it, top %s; behind the mouth %s"
			% [behind_top, behind_bottom, before_top, behind_mouth])


## A body on the enemy layer, as a glutton, across the whole column stops all of it behind it.
func _a_demon_shades_its_lanes() -> bool:
	var player: Player = spawn_player(Vector2(-2000.0, -100.0))
	var demon: StaticBody2D = make_wall(500.0, 560.0, MOUTH.y - 100.0, MOUTH.y + 100.0)
	demon.collision_layer = ENEMY_LAYER
	var vent: WindVent = await _make_blowing_vent(player)
	var behind: Vector2 = vent.get_wind_at(MOUTH + Vector2(900.0, 0.0))
	var before: Vector2 = vent.get_wind_at(MOUTH + Vector2(300.0, 0.0))
	vent.queue_free()
	demon.queue_free()
	await remove_player(player)
	return report(behind == Vector2.ZERO and before.x > 0.0,
			"behind a demon %s, before it %s" % [behind, before])


## The man falling through the column is blown right while the gust lasts, and not once it ends.
func _the_man_gets_the_gust() -> bool:
	# His feet 48 px under the column's middle: his 96 px body is all in its 128 px.
	var player: Player = spawn_player(MOUTH + Vector2(600.0, 48.0))
	put_a_stand_in(player)
	player.set_physics_process(false)
	var vent: WindVent = await _make_blowing_vent(player)
	await wait_frames(2)
	var during: Vector2 = player.get_wind()
	await wait_until(func() -> bool: return vent.get_phase() == WindVent.Phase.REST)
	await wait_frames(2)
	var after: Vector2 = player.get_wind()
	vent.queue_free()
	await remove_player(player)
	return report(during.x > 590.0 and after == Vector2.ZERO,
			"in the column the man gets %s, after the gust %s" % [during, after])


## In a gust its particles of air run on, frame after frame, away from the mouth.
func _the_gust_moves_its_particles() -> bool:
	var camera: Camera2D = Camera2D.new()
	camera.position = MOUTH
	root.add_child(camera)
	var player: Player = spawn_player(MOUTH + Vector2(-600.0, 400.0))
	put_a_stand_in(player)
	player.set_physics_process(false)
	var vent: WindVent = await _make_blowing_vent(player)
	var look: WindVentLook = vent.get_node("Look") as WindVentLook
	var before: PackedFloat32Array = (look.get("_along") as PackedFloat32Array).duplicate()
	await wait_frames(3)
	var after: PackedFloat32Array = look.get("_along")
	var moved: int = 0
	for i: int in mini(before.size(), after.size()):
		if not is_equal_approx(before[i], after[i]):
			moved += 1
	vent.queue_free()
	camera.queue_free()
	await remove_player(player)
	return report(before.size() > 0 and moved == before.size(),
			"in a gust %d of its %d particles moved in 3 frames" % [moved, before.size()])


## Far off the screen and with the man out of its column, a vent in a gust measures no lane and moves no
## particle; once the man is in the column, it blows on him as any other.
func _far_from_all_it_does_nothing_until_the_man_comes() -> bool:
	var player: Player = spawn_player(MOUTH + Vector2(-600.0, 400.0))
	put_a_stand_in(player)
	player.set_physics_process(false)
	var vent: WindVent = _make_vent(player)
	vent.position = MOUTH + FAR_AWAY
	var measured: int = 0
	var particles: int = 0
	await wait_until(func() -> bool: return vent.get_phase() == WindVent.Phase.BLOW)
	for _frame: int in FAR_FRAMES:
		await physics_frame
		for frame: int in vent.get(&"_lane_frames") as PackedInt64Array:
			measured += int(frame >= 0)
		particles += ((vent.get_node(^"Look") as WindVentLook).get(&"_along") as PackedFloat32Array).size()
	player.global_position = vent.position + Vector2(600.0, 48.0)
	await wait_frames(2)
	var wind: Vector2 = player.get_wind()
	var passed: bool = measured == 0 and particles == 0 and vent.get_phase() == WindVent.Phase.BLOW \
			and wind.x > 590.0
	vent.queue_free()
	await remove_player(player)
	return report(passed, "far off, in %d frames of a gust: %d lanes measured, %d particles; the man in it gets %s"
			% [FAR_FRAMES, measured, particles, wind])


## A vent at MOUTH blowing right, with a short loop: a moment's rest and warning, then a long gust.
func _make_vent(player: Player) -> WindVent:
	var vent: WindVent = VENT_SCENE.instantiate() as WindVent
	vent.player = player
	vent.position = MOUTH
	vent.rotation = PI / 2.0
	vent.width = WIDTH
	vent.rest_time = 0.1
	vent.warn_time = 0.2
	vent.blow_time = 1.0
	vent.ramp_time = 0.0
	root.add_child(vent)
	return vent


## _make_vent, then waits until its gust is on and its lanes are cast.
func _make_blowing_vent(player: Player) -> WindVent:
	var vent: WindVent = _make_vent(player)
	await wait_until(func() -> bool: return vent.get_phase() == WindVent.Phase.BLOW)
	await wait_frames(1)
	return vent
