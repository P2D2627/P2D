# Checks what a wind does to the player, put on him with set_wind(), with no vent: in the air with no
# run, he is carried at the wind's speed; leaning against a wind as fast as the run, he falls straight;
# against a stronger one he still drifts, slower; standing on the floor, a wind no stronger than
# Ground Friction does not move him, and a stronger one pushes him at what it has over it; running
# against it on the floor, he keeps only Ground Drag's share of the top speed, less the push; in a
# wind the floor holds, a jump takes him off with it; a wind blowing up stronger than his weight
# turns a fall into a rise and lifts him off the floor with no jump, and a weaker one only slows his
# fall and leaves him standing; clear_wind() gives him his own run back; and a wind across, with a
# crumb of rounding up or down, never cuts a jump short.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_wind.gd
extends "res://tests/support/player_test.gd"

const SOURCE: StringName = &"test_wind"
## High enough that a case in the air never reaches the floor at y = 0.
const AIR_Y: float = -6000.0
## Physics frames for a speed to settle.
const SETTLE_FRAMES: int = 40
## How close, in px/s, a speed must come to what it aims at.
const SPEED_TOLERANCE: float = 5.0


func _initialize() -> void:
	make_platform(-4000.0, 4000.0, 0.0)
	var results: Array[bool] = []
	results.append(await _carried_with_no_run())
	results.append(await _leaning_against_falls_straight())
	results.append(await _a_stronger_wind_still_drifts())
	results.append(await _standing_on_the_floor_holds())
	results.append(await _a_strong_wind_pushes_on_the_floor())
	results.append(await _running_against_on_the_floor_slows())
	results.append(await _a_jump_takes_him_off_with_it())
	results.append(await _a_wind_blowing_up_lifts())
	results.append(await _a_weak_wind_up_slows_the_fall())
	results.append(await _a_strong_wind_up_lifts_off_the_floor())
	results.append(await _a_weak_wind_up_leaves_him_standing())
	results.append(await _clearing_gives_the_run_back())
	results.append(await _a_wind_across_keeps_the_jump())
	finish(results)


## In the air with no run, he ends up going across at the wind's speed.
func _carried_with_no_run() -> bool:
	var player: Player = spawn_player(Vector2(0.0, AIR_Y))
	put_a_stand_in(player)
	player.set_wind(SOURCE, Vector2(600.0, 0.0))
	await wait_frames(SETTLE_FRAMES)
	var speed: float = player.velocity.x
	await remove_player(player)
	return report(absf(speed - 600.0) < SPEED_TOLERANCE,
			"no run in a wind of 600 px/s carries him at %.1f px/s" % speed)


## Leaning against a wind as fast as the run, he falls straight down.
func _leaning_against_falls_straight() -> bool:
	var player: Player = spawn_player(Vector2(0.0, AIR_Y))
	var stand_in: StandInInput = put_a_stand_in(player)
	var top_speed: float = player.stats.max_run_speed
	stand_in.run_direction = -1.0
	player.set_wind(SOURCE, Vector2(top_speed, 0.0))
	await wait_frames(SETTLE_FRAMES)
	var speed: float = player.velocity.x
	await remove_player(player)
	return report(absf(speed) < SPEED_TOLERANCE,
			"leaning against a wind as fast as the run leaves %.1f px/s across" % speed)


## Against a wind twice the run, he drifts with it at the difference.
func _a_stronger_wind_still_drifts() -> bool:
	var player: Player = spawn_player(Vector2(0.0, AIR_Y))
	var stand_in: StandInInput = put_a_stand_in(player)
	var top_speed: float = player.stats.max_run_speed
	stand_in.run_direction = -1.0
	player.set_wind(SOURCE, Vector2(2.0 * top_speed, 0.0))
	await wait_frames(SETTLE_FRAMES)
	var speed: float = player.velocity.x
	await remove_player(player)
	return report(absf(speed - top_speed) < SPEED_TOLERANCE,
			"leaning against a wind twice the run drifts at %.1f px/s, %.0f expected" % [speed, top_speed])


## Standing on the floor, a wind no stronger than Ground Friction does not move him at all.
func _standing_on_the_floor_holds() -> bool:
	var player: Player = await spawn_on_floor(Vector2(0.0, -100.0))
	put_a_stand_in(player)
	var start_x: float = player.position.x
	var wind: float = player.stats.ground_friction
	player.set_wind(SOURCE, Vector2(wind, 0.0))
	await wait_frames(SETTLE_FRAMES)
	var moved: float = player.position.x - start_x
	await remove_player(player)
	return report(absf(moved) < 0.01, "standing in a wind of %.0f px/s moves him %.2f px" % [wind, moved])


## Standing on the floor, a stronger wind pushes him at what it has over Ground Friction.
func _a_strong_wind_pushes_on_the_floor() -> bool:
	var player: Player = await spawn_on_floor(Vector2(0.0, -100.0))
	put_a_stand_in(player)
	var expected: float = 900.0 - player.stats.ground_friction
	player.set_wind(SOURCE, Vector2(900.0, 0.0))
	await wait_frames(SETTLE_FRAMES)
	var speed: float = player.velocity.x
	var on_floor: bool = player.is_on_floor()
	await remove_player(player)
	return report(on_floor and absf(speed - expected) < SPEED_TOLERANCE,
			"standing in a wind of 900 px/s pushes him at %.1f px/s on the floor, %.0f expected"
			% [speed, expected])


## Running against the wind on the floor, he keeps only Ground Drag's share of the top speed, less
## what the wind has over Ground Friction.
func _running_against_on_the_floor_slows() -> bool:
	var player: Player = await spawn_on_floor(Vector2(0.0, -100.0))
	var stand_in: StandInInput = put_a_stand_in(player)
	var top_speed: float = player.stats.max_run_speed
	var wind: float = 600.0
	var share: float = maxf(player.stats.min_ground_share, 1.0 - wind * player.stats.ground_drag)
	var push: float = maxf(wind - player.stats.ground_friction, 0.0)
	var expected: float = -top_speed * share + push
	stand_in.run_direction = -1.0
	player.set_wind(SOURCE, Vector2(wind, 0.0))
	await wait_frames(SETTLE_FRAMES)
	var speed: float = player.velocity.x
	var on_floor: bool = player.is_on_floor()
	await remove_player(player)
	return report(on_floor and absf(speed - expected) < SPEED_TOLERANCE,
			"running against a wind of 600 px/s on the floor goes %.1f px/s, %.1f expected"
			% [speed, expected])


## Standing in a wind the floor holds, he stays put; a jump takes him off the floor and the wind
## carries him.
func _a_jump_takes_him_off_with_it() -> bool:
	var player: Player = await spawn_on_floor(Vector2(0.0, -100.0))
	var stand_in: StandInInput = put_a_stand_in(player)
	player.set_wind(SOURCE, Vector2(player.stats.ground_friction, 0.0))
	await wait_frames(SETTLE_FRAMES)
	var start_x: float = player.position.x
	stand_in.hold_jump = true
	stand_in.press_jump()
	var left: bool = await wait_until(func() -> bool: return not player.is_on_floor())
	await wait_frames(15)
	var moved: float = player.position.x - start_x
	var speed: float = player.velocity.x
	await remove_player(player)
	return report(left and moved > 1.0 and speed > 0.0,
			"a jump in a wind the floor holds goes %.1f px with it, at %.1f px/s" % [moved, speed])


## A wind blowing up stronger than his weight turns a fall into a rise at what it has over it.
func _a_wind_blowing_up_lifts() -> bool:
	var player: Player = spawn_player(Vector2(0.0, AIR_Y))
	put_a_stand_in(player)
	await wait_frames(10)
	var falling: bool = player.velocity.y > 0.0
	var expected: float = -900.0 + player.stats.body_weight
	player.set_wind(SOURCE, Vector2(0.0, -900.0))
	# The lift beats gravity by a few thousand px/s² only, so turning a fall around takes longer.
	await wait_frames(3 * SETTLE_FRAMES)
	var speed: float = player.velocity.y
	await remove_player(player)
	return report(falling and absf(speed - expected) < SPEED_TOLERANCE,
			"a wind of 900 px/s blowing up turns a fall into %.1f px/s, %.0f expected" % [speed, expected])


## A wind blowing up weaker than his weight only slows his fall, to what it lacks.
func _a_weak_wind_up_slows_the_fall() -> bool:
	var player: Player = spawn_player(Vector2(0.0, AIR_Y))
	put_a_stand_in(player)
	var expected: float = -300.0 + player.stats.body_weight
	player.set_wind(SOURCE, Vector2(0.0, -300.0))
	await wait_frames(3 * SETTLE_FRAMES)
	var speed: float = player.velocity.y
	await remove_player(player)
	return report(absf(speed - expected) < SPEED_TOLERANCE,
			"a wind of 300 px/s blowing up slows his fall to %.1f px/s, %.0f expected" % [speed, expected])


## Standing, with no jump, a wind blowing up stronger than his weight lifts him off the floor.
func _a_strong_wind_up_lifts_off_the_floor() -> bool:
	var player: Player = await spawn_on_floor(Vector2(0.0, -100.0))
	put_a_stand_in(player)
	var floor_y: float = player.position.y
	player.set_wind(SOURCE, Vector2(0.0, -900.0))
	await wait_frames(SETTLE_FRAMES)
	var risen: float = floor_y - player.position.y
	var on_floor: bool = player.is_on_floor()
	await remove_player(player)
	return report(not on_floor and risen > 50.0,
			"standing in a wind of 900 px/s blowing up lifts him %.1f px with no jump" % risen)


## Standing, a wind blowing up weaker than his weight leaves him on the floor.
func _a_weak_wind_up_leaves_him_standing() -> bool:
	var player: Player = await spawn_on_floor(Vector2(0.0, -100.0))
	put_a_stand_in(player)
	var floor_y: float = player.position.y
	player.set_wind(SOURCE, Vector2(0.0, -300.0))
	await wait_frames(SETTLE_FRAMES)
	var on_floor: bool = player.is_on_floor()
	var moved: float = player.position.y - floor_y
	await remove_player(player)
	return report(on_floor and absf(moved) < 0.01,
			"standing in a wind of 300 px/s blowing up, on the floor %s, moved %.2f px" % [on_floor, moved])


## Once the wind is cleared, the air run aims at the run's own speed again.
func _clearing_gives_the_run_back() -> bool:
	var player: Player = spawn_player(Vector2(0.0, AIR_Y))
	put_a_stand_in(player)
	player.set_wind(SOURCE, Vector2(600.0, 0.0))
	await wait_frames(SETTLE_FRAMES)
	player.clear_wind(SOURCE)
	await wait_frames(SETTLE_FRAMES)
	var speed: float = player.velocity.x
	var wind: Vector2 = player.get_wind()
	await remove_player(player)
	return report(wind == Vector2.ZERO and absf(speed) < SPEED_TOLERANCE,
			"with the wind cleared, he stops across at %.1f px/s" % speed)


## A wind across, with the crumb of speed up or down a vent turned a quarter leaves in it, never
## cuts a jump short.
func _a_wind_across_keeps_the_jump() -> bool:
	var player: Player = await spawn_on_floor(Vector2(0.0, -100.0))
	var stand_in: StandInInput = put_a_stand_in(player)
	player.set_wind(SOURCE, Vector2(600.0, 0.000026))
	stand_in.hold_jump = true
	stand_in.press_jump()
	var expected: float = player.stats.jump_height
	var height: float = await peak_height(player, player.position.y)
	await remove_player(player)
	return report(height > expected - 2.0,
			"a jump in a wind across peaks at %.1f px, %.0f expected" % [height, expected])
