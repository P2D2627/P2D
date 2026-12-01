# Checks the WindVent: a narrower vent blows stronger and a wider one weaker; it blows nothing while
# it rests or breathes in, only once the gust starts; a wall narrower than the column shades only the
# lanes behind it, and the wind goes past its side; a body on the enemy layer, as a glutton, shades
# its lanes too; nothing blows behind the mouth; and the man in the column gets the gust, and loses
# it once it ends. The vent is turned a quarter, so it blows right, and nothing falls into it.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_wind_vent.gd
extends "res://tests/support/player_test.gd"

const VENT_SCENE: PackedScene = preload("res://scenes/objects/wind/wind_vent.tscn")
const ENEMY_LAYER: int = 4
## The mouth, high over the floor at y = 0; the column runs right from it, 128 px tall.
const MOUTH: Vector2 = Vector2(0.0, -3000.0)
const WIDTH: float = 128.0


func _initialize() -> void:
	make_platform(-4000.0, 4000.0, 0.0)
	var results: Array[bool] = []
	results.append(await _strength_goes_with_width())
	results.append(await _no_wind_before_the_gust())
	results.append(await _a_narrow_wall_shades_its_lanes())
	results.append(await _a_demon_shades_its_lanes())
	results.append(await _the_man_gets_the_gust())
	results.append(await _half_in_takes_part())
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


## A wall across the top half of the column, 400 px out: behind it the top half is still, the bottom
## half blows on past it, and in front of it both do. Behind the mouth nothing blows.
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


## A vent at MOUTH blowing right, with a short loop: a moment's rest and warning, then a long gust,
## at full strength at once.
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
