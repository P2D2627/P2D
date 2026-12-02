# Checks Footsteps. A step frame counts once, also when a slow frame skips over it, and starting the
# walk on one counts; a foot plays only after the other. In player.tscn: running, each step plays on one of Step Frames, 3 and 9, one
# Step Length apart; standing still and running in the air play none, and landing while running
# plays none on the landing. Double Layer picks the set, the six _d files or the six single ones,
# each step one of them at random, all six heard; each step's pitch stays within Pitch Variation, 4%,
# either way, and the node's own pitch stays at 1. Step Frames changed while running are heard at
# once. The steps go to their own bus, PlayerFootsteps, which reaches SFX, and the node stops playing once the last step's file is over.
# With the crucifix up, cross_walk's steps play on its own frames, 1 and 5. Raising or lowering it
# at any moment of the stride, every foot planted is heard once: each step is half a step to a step
# and a half from the one before, never two at once, never one missing. Stopping forgets the foot
# heard last, Step Frames changed while running are heard from the next one reached, and Cross Step
# Frames name the same feet as Step Frames through Cross Walk Lead.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_footsteps.gd
extends "res://tests/support/player_test.gd"

const BusRoute = preload("res://tests/support/bus_route.gd")
const FLOOR_LEFT: float = -2000.0
const FLOOR_RIGHT: float = 6000.0
## Where a run starts: near the floor's left end, so a long run stays on it.
const RUN_START: Vector2 = Vector2(FLOOR_LEFT + 200.0, -2.0)
## High above the floor: running from there never touches it in QUIET_FRAMES.
const HIGH_UP: Vector2 = Vector2(0.0, -5000.0)
## The step frames and the pitch variation the README of the sounds asks for.
const EXPECTED_STEP_FRAMES: Array[int] = [3, 9]
const EXPECTED_PITCH_VARIATION: float = 0.04
## Files in each set.
const SET_SIZE: int = 6
## Frames of a run: four seconds, about ten steps.
const RUN_FRAMES: int = 240
## Frames to stand still, or to fall, while no step may play.
const QUIET_FRAMES: int = 60
## Frames of running before the jump, to be at top speed.
const RUN_UP_FRAMES: int = 30
## Frames of running before Step Frames change, and after.
const BEFORE_CHANGE_FRAMES: int = 60
const AFTER_CHANGE_FRAMES: int = 120
## Steps at the start of a run left out of the spacing, while he speeds up.
const SPEED_UP_STEPS: int = 2
## How far two steps may be from Step Length apart, in px: a frame of the walk only changes on a
## drawn frame, 12 px of running apart at top speed, and the speed it reads is a frame old.
const STEP_SPACING_TOLERANCE: float = 30.0
## Steps played at once to read the picks and the pitches. The seed makes them repeatable.
const PICKS: int = 120
const RANDOM_SEED: int = 2026
## Rounding room for the pitch limits.
const LIMIT_TOLERANCE: float = 0.0001
## Frames after the last step to wait for the node to stop: past the longest file at the lowest
## pitch, 0.72 s / 0.96, with room.
const STOP_FRAMES: int = 60
## Frames for a removed player's sounds to end before the run quits, or they are reported as leaks.
const QUIT_FRAMES: int = 30
## A frame before any frame of the walk, for the cases that start from it.
const BEFORE_THE_WALK: int = Footsteps.NOT_WALKING
## cross_walk's frames where a step plays: its art plants a foot on 1 and on 5.
const EXPECTED_CROSS_STEP_FRAMES: Array[int] = [1, 5]
## Frames with the crucifix up to hear cross_walk's steps: four seconds, two or three steps at its
## speed, short of the crucifix's five seconds of charge.
const CROSS_UP_FRAMES: int = 240
## Runs of the sweep of swaps. Each run raises the crucifix Raise Shift Frames later than the one
## before, so the 24 cover 48 frames, more than walk's loop at top speed (440 px at 600 px/s, 44
## frames); and keeps it up Lower Shift Frames longer, so they cover 184 frames, more than
## cross_walk's loop at a quarter of that speed (176 frames). The longest stays up 214 frames, short
## of the charge.
const SWEEP_RUNS: int = 24
const RAISE_SHIFT_FRAMES: int = 2
const FIRST_UP_FRAMES: int = 30
const LOWER_SHIFT_FRAMES: int = 8
## Frames of running after the crucifix comes down, for the steps after it to be heard.
const AFTER_LOWER_FRAMES: int = 90
## Least and most a step may be from the one before, in Step Lengths: cross_walk's own steps are
## 0.89 and 1.11 (4 and 5 of its 9 frames); a step heard twice comes under the least, a step missed
## near 2.
const LEAST_STEP: float = 0.5
const MOST_STEP: float = 1.5
## What the first step after going again shows while none was heard.
const NONE_HEARD: int = -1
## How far, in walk's frames, a foot of cross_walk carried through Cross Walk Lead may land from the
## same foot of walk: their art plants the feet a third of a frame apart.
const HALF_A_FRAME: float = 0.5


func _initialize() -> void:
	await process_frame
	make_platform(FLOOR_LEFT, FLOOR_RIGHT)
	var results: Array[bool] = []
	results.append(_a_step_frame_counts_once_even_when_skipped())
	results.append(_feet_take_turns())
	results.append(await _running_steps_play_on_the_step_frames_a_step_length_apart())
	results.append(await _with_the_crucifix_up_steps_play_on_its_walk_step_frames())
	results.append(await _standing_still_and_running_in_the_air_play_no_steps())
	results.append(await _landing_while_running_plays_no_step_on_the_landing())
	results.append(await _with_the_crucifix_up_cross_walk_steps_on_its_frames())
	results.append(await _swapping_the_walks_mid_stride_hears_each_foot_once())
	results.append(await _double_layer_picks_the_set_and_every_file_is_heard())
	results.append(await _each_step_pitch_stays_within_the_variation())
	results.append(await _step_frames_changed_while_running_are_heard_at_once())
	results.append(await _stopping_forgets_the_foot_heard_last())
	results.append(await _cross_step_frames_pair_the_feet_with_the_lead())
	results.append(await _the_node_stops_once_the_last_step_is_over())
	await wait_frames(QUIT_FRAMES)
	finish(results)


func _a_step_frame_counts_once_even_when_skipped() -> bool:
	var steps: Array[int] = [3, 9]
	# [last frame, frame, expected foot], in a walk of 12 frames: 0 is the foot on 3, 1 on 9.
	var cases: Array[Array] = [
		[BEFORE_THE_WALK, 3, 0],
		[BEFORE_THE_WALK, 0, Footsteps.NO_FOOT],
		[2, 3, 0],
		[3, 3, Footsteps.NO_FOOT],
		[3, 4, Footsteps.NO_FOOT],
		[1, 5, 0],
		[4, 8, Footsteps.NO_FOOT],
		[8, 10, 1],
		[11, 2, Footsteps.NO_FOOT],
		[10, 4, 0],
		[2, 10, 1],
		[8, 4, 0],
	]
	var wrong: Array[String] = []
	for case: Array in cases:
		var foot: int = Footsteps.reached_foot(case[0], case[1], 12, steps)
		if foot != case[2]:
			wrong.append("%d -> %d gave %d" % [case[0], case[1], foot])
	return report(wrong.is_empty(), "Step frames %s reached once, skipped or not: wrong %s"
			% [steps, wrong])


## A foot plays only after the other: the foot heard last, reached again on a swap, stays quiet.
func _feet_take_turns() -> bool:
	var none: int = Footsteps.NO_FOOT
	# [foot reached, foot heard last, feet in the loop, expected]
	var cases: Array[Array] = [
		[0, none, 2, true],
		[1, 0, 2, true],
		[0, 1, 2, true],
		[0, 0, 2, false],
		[1, 1, 2, false],
		[none, 0, 2, false],
		[none, none, 2, false],
		[0, 0, 1, true],
	]
	var wrong: Array[String] = []
	for case: Array in cases:
		var plays: bool = Footsteps.takes_turn(case[0], case[1], case[2])
		if plays != case[3]:
			wrong.append("foot %d after %d of %d gave %s" % [case[0], case[1], case[2], plays])
	return report(wrong.is_empty(), "Feet take turns, %d cases: wrong %s" % [cases.size(), wrong])


func _running_steps_play_on_the_step_frames_a_step_length_apart() -> bool:
	var player: Player = await spawn_on_floor(RUN_START)
	if player == null:
		return report(false, "Steps: the player never landed")
	var stand_in: StandInInput = put_a_stand_in(player)
	var footsteps: Footsteps = _footsteps(player)
	var animation: PlayerAnimation = player.get_node(^"PlayerAnimation") as PlayerAnimation
	var sprite: AnimatedSprite2D = player.get_node(^"Sprite") as AnimatedSprite2D
	var step_x: Array[float] = []
	var off_frames: Array[String] = []
	footsteps.step_played.connect(func(_stream: AudioStream, _pitch: float) -> void:
		step_x.append(player.position.x)
		if sprite.animation != PlayerAnimation.WALK or sprite.frame not in footsteps.step_frames:
			off_frames.append("%s %d" % [sprite.animation, sprite.frame]))
	stand_in.run_direction = 1.0
	await wait_frames(RUN_FRAMES)
	stand_in.run_direction = 0.0
	var worst: float = 0.0
	for i: int in range(SPEED_UP_STEPS + 1, step_x.size()):
		worst = maxf(worst, absf(step_x[i] - step_x[i - 1] - animation.step_length))
	var enough: bool = step_x.size() > SPEED_UP_STEPS + 2
	var frames_ok: bool = footsteps.step_frames == EXPECTED_STEP_FRAMES
	var step_frames: Array[int] = footsteps.step_frames
	await remove_player(player)
	return report(frames_ok and enough and off_frames.is_empty()
			and worst <= STEP_SPACING_TOLERANCE,
			"Steps on Step Frames %s (expected %s): %d over the run, off them %s, spacing off Step Length by %.1f px at most"
			% [step_frames, EXPECTED_STEP_FRAMES, step_x.size(), off_frames, worst])


## Walking with the crucifix up, the steps play on crucifix_walk's Crucifix Step Frames, 1 and 5,
## one Crucifix Step Length apart.
func _with_the_crucifix_up_steps_play_on_its_walk_step_frames() -> bool:
	var player: Player = await spawn_on_floor(RUN_START)
	if player == null:
		return report(false, "Steps with the crucifix: the player never landed")
	var stand_in: StandInInput = put_a_stand_in(player)
	var footsteps: Footsteps = _footsteps(player)
	var animation: PlayerAnimation = player.get_node(^"PlayerAnimation") as PlayerAnimation
	var sprite: AnimatedSprite2D = player.get_node(^"Sprite") as AnimatedSprite2D
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	stand_in.crucifix_held = true
	await wait_until(crucifix.is_raised, QUIET_FRAMES)
	var step_x: Array[float] = []
	var off_frames: Array[String] = []
	footsteps.step_played.connect(func(_stream: AudioStream, _pitch: float) -> void:
		step_x.append(player.position.x)
		if sprite.animation != PlayerAnimation.CRUCIFIX_WALK \
				or sprite.frame not in footsteps.crucifix_step_frames:
			off_frames.append("%s %d" % [sprite.animation, sprite.frame]))
	stand_in.run_direction = 1.0
	await wait_frames(RUN_FRAMES)
	stand_in.run_direction = 0.0
	stand_in.crucifix_held = false
	var worst: float = 0.0
	for i: int in range(SPEED_UP_STEPS + 1, step_x.size()):
		worst = maxf(worst, absf(step_x[i] - step_x[i - 1] - animation.crucifix_step_length))
	var enough: bool = step_x.size() > SPEED_UP_STEPS + 2
	var frames: Array[int] = footsteps.crucifix_step_frames
	await remove_player(player)
	return report(enough and off_frames.is_empty() and worst <= STEP_SPACING_TOLERANCE,
			"Steps with the crucifix on %s: %d over the walk, off them %s, spacing off Crucifix Step Length by %.1f px at most"
			% [frames, step_x.size(), off_frames, worst])


func _standing_still_and_running_in_the_air_play_no_steps() -> bool:
	var player: Player = await spawn_on_floor(RUN_START)
	if player == null:
		return report(false, "Quiet: the player never landed to stand still")
	var standing: Array[int] = [0]
	_footsteps(player).step_played.connect(func(_stream: AudioStream, _pitch: float) -> void:
		standing[0] += 1)
	await wait_frames(QUIET_FRAMES)
	await remove_player(player)
	var falling_player: Player = spawn_player(HIGH_UP)
	var stand_in: StandInInput = put_a_stand_in(falling_player)
	var falling: Array[int] = [0]
	_footsteps(falling_player).step_played.connect(
			func(_stream: AudioStream, _pitch: float) -> void: falling[0] += 1)
	stand_in.run_direction = 1.0
	await wait_frames(QUIET_FRAMES)
	var stayed_in_the_air: bool = not falling_player.is_on_floor()
	await remove_player(falling_player)
	return report(standing[0] == 0 and falling[0] == 0 and stayed_in_the_air,
			"Standing still: %d steps; running in the air: %d steps (expected 0 and 0)"
			% [standing[0], falling[0]])


## The walk starts from its first frame on landing, which is not a step frame, so the landing sound
## is not crowded by a step.
func _landing_while_running_plays_no_step_on_the_landing() -> bool:
	var player: Player = await spawn_on_floor(RUN_START)
	if player == null:
		return report(false, "Landing: the player never landed")
	var stand_in: StandInInput = put_a_stand_in(player)
	stand_in.run_direction = 1.0
	await wait_frames(RUN_UP_FRAMES)
	stand_in.hold_jump = true
	stand_in.press_jump()
	var in_air: bool = await wait_until(
			func() -> bool: return player.get_state() == Player.State.IN_AIR)
	var steps: Array[int] = [0]
	_footsteps(player).step_played.connect(func(_stream: AudioStream, _pitch: float) -> void:
		steps[0] += 1)
	var landed: bool = await wait_until(
			func() -> bool: return player.get_state() == Player.State.ON_FLOOR)
	await process_frame
	await process_frame
	var on_landing: int = steps[0]
	stand_in.run_direction = 0.0
	await remove_player(player)
	return report(in_air and landed and on_landing == 0,
			"Landing while running: in the air %s, landed %s, steps on the landing %d (expected 0)"
			% [in_air, landed, on_landing])


func _with_the_crucifix_up_cross_walk_steps_on_its_frames() -> bool:
	var player: Player = await spawn_on_floor(RUN_START)
	if player == null:
		return report(false, "Crucifix steps: the player never landed")
	var stand_in: StandInInput = put_a_stand_in(player)
	var sprite: AnimatedSprite2D = player.get_node(^"Sprite") as AnimatedSprite2D
	var heard_on: Array[int] = []
	_footsteps(player).step_played.connect(func(_stream: AudioStream, _pitch: float) -> void:
		if sprite.animation == PlayerAnimation.CROSS_WALK:
			heard_on.append(sprite.frame))
	stand_in.run_direction = 1.0
	await wait_frames(RUN_UP_FRAMES)
	stand_in.crucifix_held = true
	await wait_frames(CROSS_UP_FRAMES)
	var walked_with_it: bool = sprite.animation == PlayerAnimation.CROSS_WALK
	stand_in.crucifix_held = false
	stand_in.run_direction = 0.0
	await remove_player(player)
	var on_its_frames: bool = true
	for frame: int in heard_on:
		on_its_frames = on_its_frames and frame in EXPECTED_CROSS_STEP_FRAMES
	for frame: int in EXPECTED_CROSS_STEP_FRAMES:
		on_its_frames = on_its_frames and frame in heard_on
	return report(walked_with_it and on_its_frames,
			("Crucifix up for %d frames: walking in cross_walk %s, steps on its frames %s (expected "
			+ "each on %s, all heard)") % [CROSS_UP_FRAMES, walked_with_it, heard_on,
			EXPECTED_CROSS_STEP_FRAMES])


## Run after run, the crucifix goes up a little later in walk's loop and comes down a little later
## in cross_walk's, so every frame of both is on screen at some swap; in every run each step is
## between Least Step and Most Step from the one before, and on a step frame of the walk it is heard
## in.
func _swapping_the_walks_mid_stride_hears_each_foot_once() -> bool:
	var raised_on: Array[int] = []
	var lowered_on: Array[int] = []
	var wrong: Array[String] = []
	var shortest: float = INF
	var longest: float = 0.0
	var walk_frames: int = 0
	var cross_walk_frames: int = 0
	for run: int in SWEEP_RUNS:
		var player: Player = await spawn_on_floor(RUN_START)
		if player == null:
			return report(false, "Swaps: the player never landed in run %d" % run)
		var stand_in: StandInInput = put_a_stand_in(player)
		var sprite: AnimatedSprite2D = player.get_node(^"Sprite") as AnimatedSprite2D
		var step_length: float = (player.get_node(^"PlayerAnimation") as PlayerAnimation).step_length
		walk_frames = sprite.sprite_frames.get_frame_count(PlayerAnimation.WALK)
		cross_walk_frames = sprite.sprite_frames.get_frame_count(PlayerAnimation.CROSS_WALK)
		var step_x: Array[float] = []
		var off_frames: Array[String] = []
		_footsteps(player).step_played.connect(func(_stream: AudioStream, _pitch: float) -> void:
			step_x.append(player.position.x)
			if not _on_a_step_frame(sprite):
				off_frames.append("%s %d" % [sprite.animation, sprite.frame]))
		stand_in.run_direction = 1.0
		await wait_frames(RUN_UP_FRAMES + run * RAISE_SHIFT_FRAMES)
		if sprite.animation == PlayerAnimation.WALK:
			raised_on.append(sprite.frame)
		stand_in.crucifix_held = true
		await wait_frames(FIRST_UP_FRAMES + run * LOWER_SHIFT_FRAMES)
		if sprite.animation == PlayerAnimation.CROSS_WALK:
			lowered_on.append(sprite.frame)
		stand_in.crucifix_held = false
		await wait_frames(AFTER_LOWER_FRAMES)
		stand_in.run_direction = 0.0
		await remove_player(player)
		var odd_gaps: Array[String] = []
		for i: int in range(1, step_x.size()):
			var gap: float = (step_x[i] - step_x[i - 1]) / step_length
			shortest = minf(shortest, gap)
			longest = maxf(longest, gap)
			if gap < LEAST_STEP or gap > MOST_STEP:
				odd_gaps.append("%.2f after step %d" % [gap, i])
		if not odd_gaps.is_empty() or not off_frames.is_empty() or step_x.size() < 2:
			wrong.append("run %d: %d steps, gaps %s, off a step frame %s" % [run, step_x.size(),
					odd_gaps, off_frames])
	var walk_missed: Array[int] = _frames_not_in(raised_on, walk_frames)
	var cross_walk_missed: Array[int] = _frames_not_in(lowered_on, cross_walk_frames)
	return report(wrong.is_empty() and walk_missed.is_empty() and cross_walk_missed.is_empty(),
			("Swaps in %d runs: steps %.2f to %.2f Step Lengths apart (expected %.1f to %.1f); "
			+ "walk frames never raised from %s, cross_walk frames never lowered from %s%s")
			% [SWEEP_RUNS, shortest, longest, LEAST_STEP, MOST_STEP, walk_missed,
			cross_walk_missed, "" if wrong.is_empty() else "; " + "; ".join(wrong)])


## Each set is the six files of its kind, and every step comes from the set Double Layer picks.
func _double_layer_picks_the_set_and_every_file_is_heard() -> bool:
	seed(RANDOM_SEED)
	var player: Player = await spawn_on_floor(RUN_START)
	if player == null:
		return report(false, "Sets: the player never landed")
	var footsteps: Footsteps = _footsteps(player)
	var files_ok: bool = (footsteps.single_sounds.size() == SET_SIZE
			and footsteps.double_sounds.size() == SET_SIZE)
	for sound: AudioStream in footsteps.single_sounds:
		files_ok = files_ok and not sound.resource_path.get_file().begins_with("footstep_d_")
	for sound: AudioStream in footsteps.double_sounds:
		files_ok = files_ok and sound.resource_path.get_file().begins_with("footstep_d_")
	var off_by_default: bool = not footsteps.double_layer
	var heard: Array[AudioStream] = []
	footsteps.step_played.connect(func(stream: AudioStream, _pitch: float) -> void:
		heard.append(stream))
	var first_voice: int = footsteps.play_step()
	for _pick: int in PICKS - 1:
		footsteps.play_step()
	var single_ok: bool = _all_from(heard, footsteps.single_sounds)
	var single_used: int = _used(heard, footsteps.single_sounds)
	heard.clear()
	footsteps.double_layer = true
	for _pick: int in PICKS:
		footsteps.play_step()
	var double_ok: bool = _all_from(heard, footsteps.double_sounds)
	var double_used: int = _used(heard, footsteps.double_sounds)
	var on_sfx: bool = footsteps.bus == &"PlayerFootsteps" and BusRoute.reaches(footsteps.bus, &"SFX")
	await remove_player(player)
	return report(files_ok and off_by_default and single_ok and double_ok
			and single_used == SET_SIZE and double_used == SET_SIZE and on_sfx
			and first_voice != AudioStreamPlaybackPolyphonic.INVALID_ID,
			"Sets of %d (single, then _d) %s, Double Layer off by default %s; off: all single %s, %d used; on: all _d %s, %d used; on PlayerFootsteps into SFX %s; first step played %s"
			% [SET_SIZE, files_ok, off_by_default, single_ok, single_used, double_ok, double_used,
			on_sfx, first_voice != AudioStreamPlaybackPolyphonic.INVALID_ID])


## Every step's pitch is within Pitch Variation either way, both ways are heard, and the node's own
## pitch, which would also move the tails still sounding, stays at 1.
func _each_step_pitch_stays_within_the_variation() -> bool:
	seed(RANDOM_SEED)
	var player: Player = await spawn_on_floor(RUN_START)
	if player == null:
		return report(false, "Pitch: the player never landed")
	var footsteps: Footsteps = _footsteps(player)
	var variation: float = footsteps.pitch_variation
	var lowest: Array[float] = [INF]
	var highest: Array[float] = [-INF]
	footsteps.step_played.connect(func(_stream: AudioStream, pitch: float) -> void:
		lowest[0] = minf(lowest[0], pitch)
		highest[0] = maxf(highest[0], pitch))
	for _pick: int in PICKS:
		footsteps.play_step()
	var own_pitch: float = footsteps.pitch_scale
	await remove_player(player)
	var in_range: bool = (lowest[0] >= 1.0 - variation - LIMIT_TOLERANCE
			and highest[0] <= 1.0 + variation + LIMIT_TOLERANCE)
	var both_ways: bool = lowest[0] < 1.0 - variation / 2.0 and highest[0] > 1.0 + variation / 2.0
	return report(is_equal_approx(variation, EXPECTED_PITCH_VARIATION) and in_range and both_ways
			and own_pitch == 1.0,
			"Pitch Variation %.3f (expected %.3f): %d steps from %.4f to %.4f, in range %s, both ways %s; own pitch %.2f"
			% [variation, EXPECTED_PITCH_VARIATION, PICKS, lowest[0], highest[0], in_range,
			both_ways, own_pitch])


## As in the Remote tab: Step Frames set while he runs are the ones heard from then on.
func _step_frames_changed_while_running_are_heard_at_once() -> bool:
	var player: Player = await spawn_on_floor(RUN_START)
	if player == null:
		return report(false, "Live change: the player never landed")
	var stand_in: StandInInput = put_a_stand_in(player)
	var footsteps: Footsteps = _footsteps(player)
	var sprite: AnimatedSprite2D = player.get_node(^"Sprite") as AnimatedSprite2D
	stand_in.run_direction = 1.0
	await wait_frames(BEFORE_CHANGE_FRAMES)
	var new_frames: Array[int] = [0, 6]
	var changed_on: int = sprite.frame
	footsteps.step_frames = new_frames
	var frames: Array[int] = []
	footsteps.step_played.connect(func(_stream: AudioStream, _pitch: float) -> void:
		frames.append(sprite.frame))
	await wait_frames(AFTER_CHANGE_FRAMES)
	stand_in.run_direction = 0.0
	var walk_frames: int = sprite.sprite_frames.get_frame_count(PlayerAnimation.WALK)
	await remove_player(player)
	var all_new: bool = not frames.is_empty()
	for frame: int in frames:
		all_new = all_new and frame in new_frames
	var next_new: int = changed_on
	for offset: int in range(1, walk_frames + 1):
		next_new = posmod(changed_on + offset, walk_frames)
		if next_new in new_frames:
			break
	var first_heard: bool = not frames.is_empty() and frames[0] == next_new
	return report(all_new and first_heard,
			("Step Frames changed to %s on frame %d while running: steps on %s (expected the first "
			+ "on %d)") % [new_frames, changed_on, frames, next_new])


## Stopping forgets the foot heard last: run until the first step, on 3, stop until he stands, and
## run again; the walk starts over from its first frame, and its first 3 is heard.
func _stopping_forgets_the_foot_heard_last() -> bool:
	var player: Player = await spawn_on_floor(RUN_START)
	if player == null:
		return report(false, "Stop and go: the player never landed")
	var stand_in: StandInInput = put_a_stand_in(player)
	var sprite: AnimatedSprite2D = player.get_node(^"Sprite") as AnimatedSprite2D
	var heard_on: Array[int] = []
	_footsteps(player).step_played.connect(func(_stream: AudioStream, _pitch: float) -> void:
		heard_on.append(sprite.frame))
	stand_in.run_direction = 1.0
	var stepped: bool = await wait_until(func() -> bool: return not heard_on.is_empty())
	stand_in.run_direction = 0.0
	var stood: bool = await wait_until(
			func() -> bool: return sprite.animation == PlayerAnimation.IDLE)
	var before_going: int = heard_on.size()
	stand_in.run_direction = 1.0
	await wait_until(func() -> bool: return (heard_on.size() > before_going
			or sprite.animation == PlayerAnimation.WALK and sprite.frame > EXPECTED_STEP_FRAMES[0]))
	stand_in.run_direction = 0.0
	await remove_player(player)
	var first_again: int = heard_on[before_going] if heard_on.size() > before_going else NONE_HEARD
	return report(stepped and stood and before_going == 1
			and first_again == EXPECTED_STEP_FRAMES[0],
			("Stop and go: stepped %s, stood %s, steps before going again %d (expected 1), the first "
			+ "after on %d (expected %d)") % [stepped, stood, before_going, first_again,
			EXPECTED_STEP_FRAMES[0]])


## Cross Step Frames name the feet in the order of Step Frames: carried through Cross Walk Lead, each
## falls within half a frame of walk's step frame for the same foot.
func _cross_step_frames_pair_the_feet_with_the_lead() -> bool:
	var player: Player = spawn_player(HIGH_UP)
	var footsteps: Footsteps = _footsteps(player)
	var animation: PlayerAnimation = player.get_node(^"PlayerAnimation") as PlayerAnimation
	var frames: SpriteFrames = (player.get_node(^"Sprite") as AnimatedSprite2D).sprite_frames
	var walk_frames: int = frames.get_frame_count(PlayerAnimation.WALK)
	var cross_walk_frames: int = frames.get_frame_count(PlayerAnimation.CROSS_WALK)
	var ahead: float = animation.cross_walk_lead / walk_frames
	var paired: bool = footsteps.cross_step_frames.size() == footsteps.step_frames.size()
	var worst: float = 0.0
	for foot: int in mini(footsteps.cross_step_frames.size(), footsteps.step_frames.size()):
		var carried: float = PlayerAnimation.carried_position(footsteps.cross_step_frames[foot],
				cross_walk_frames, walk_frames, ahead)
		var off: float = fposmod(carried - footsteps.step_frames[foot], walk_frames)
		worst = maxf(worst, minf(off, walk_frames - off))
	var cross_step_frames: Array[int] = footsteps.cross_step_frames
	await remove_player(player)
	return report(paired and worst <= HALF_A_FRAME,
			("Cross Step Frames %s through Cross Walk Lead: %.2f of walk's frames at most from Step "
			+ "Frames (expected %.1f at most)") % [cross_step_frames, worst, HALF_A_FRAME])


func _the_node_stops_once_the_last_step_is_over() -> bool:
	var player: Player = await spawn_on_floor(RUN_START)
	if player == null:
		return report(false, "Stop: the player never landed")
	var footsteps: Footsteps = _footsteps(player)
	var still_before: bool = not footsteps.playing
	footsteps.play_step()
	var playing_on_the_step: bool = footsteps.playing
	await wait_frames(STOP_FRAMES)
	var stopped_after: bool = not footsteps.playing
	await remove_player(player)
	return report(still_before and playing_on_the_step and stopped_after,
			"Footsteps: still before any step %s, playing on a step %s, stopped %d frames later %s"
			% [still_before, playing_on_the_step, STOP_FRAMES, stopped_after])


## True when every stream in heard is one of sounds.
func _all_from(heard: Array[AudioStream], sounds: Array[AudioStream]) -> bool:
	for stream: AudioStream in heard:
		if stream not in sounds:
			return false
	return not heard.is_empty()


## True when sprite shows a step frame of the walk it plays: walk's or cross_walk's.
func _on_a_step_frame(sprite: AnimatedSprite2D) -> bool:
	match sprite.animation:
		PlayerAnimation.WALK:
			return sprite.frame in EXPECTED_STEP_FRAMES
		PlayerAnimation.CROSS_WALK:
			return sprite.frame in EXPECTED_CROSS_STEP_FRAMES
	return false


## The frames of a loop of frame_count frames that are not in seen.
func _frames_not_in(seen: Array[int], frame_count: int) -> Array[int]:
	var missed: Array[int] = []
	for frame: int in frame_count:
		if frame not in seen:
			missed.append(frame)
	return missed


## How many of sounds are in heard.
func _used(heard: Array[AudioStream], sounds: Array[AudioStream]) -> int:
	var used: int = 0
	for sound: AudioStream in sounds:
		if sound in heard:
			used += 1
	return used


func _footsteps(player: Player) -> Footsteps:
	return player.get_node(^"Footsteps") as Footsteps
