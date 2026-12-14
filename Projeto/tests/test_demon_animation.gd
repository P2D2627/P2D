# Checks DemonAnimation and the dog's drawing in demon.tscn.
extends "res://tests/support/player_test.gd"

const DEMON_SCENE: PackedScene = preload("res://scenes/characters/demon/demon.tscn")
const FLOOR_LEFT: float = -2000.0
const FLOOR_RIGHT: float = 2000.0
const START: Vector2 = Vector2(0.0, -2.0)
## Where the man stands for the demon to see him and chase him.
const SEEN_X: float = 300.0
## Speeds above Walk Max Speed, between it and Run Min Speed, and below Run Min Speed, in px/s.
const FAST: float = 400.0
const PATROL: float = 150.0
const SLOW: float = 5.0
const RUN_MIN_SPEED: float = 20.0
const WALK_MAX_SPEED: float = 250.0
## The run's frames as drawn in dog_movement.png.
const RUN_FRAMES: int = 8
const WALK_FRAMES: int = 8
const IDLE_FRAMES: int = 4
const SETTLE_FRAMES: int = 10
## Frames given to the demon to see the man and run after him.
const CHASE_FRAMES: int = 60
## The demon's states by how they show.
const STANDING: Array[Demon.State] = [Demon.State.IDLE, Demon.State.ALERT, Demon.State.WARNING,
		Demon.State.REPELLED, Demon.State.STUNNED, Demon.State.GRAB, Demon.State.CHARMED]
const WALKING: Array[Demon.State] = [Demon.State.CHASE, Demon.State.PATROL, Demon.State.RETURN,
		Demon.State.SEARCH, Demon.State.RETREAT, Demon.State.OUT_OF_REACH]
const LEAPING: Array[Demon.State] = [Demon.State.LUNGE, Demon.State.THROWN, Demon.State.JUMP,
		Demon.State.DROP]
const DOG_STATS: DemonStats = preload("res://scenes/characters/demon/lust_demon_stats.tres")
const JUMPING_STATS: DemonStats = preload(
		"res://scenes/characters/demon/jumping_demon_stats.tres")
const LUNGE_MAN_X: float = 420.0
const DROP_MAN_X: float = 500.0
const THROW_MAN_X: float = 700.0
const SHELF_LEFT: float = -2000.0
const SHELF_RIGHT: float = 200.0
const SHELF_HEIGHT: float = 200.0
const ON_SHELF_X: float = -100.0
const CHASE_BEFORE_THROW_FRAMES: int = 40
const LEAP_WATCH_FRAMES: int = 300
const LEAP_SEED: int = 11
const LANDING_TOLERANCE_FRAMES: int = 1
const RISE_SPEED: float = -400.0
const FALL_SPEED: float = 400.0
const NEAR_TOP_SPEED: float = 100.0
const TOP_BAND: float = 120.0
const STEP_LEFT: float = 300.0
const STEP_HEIGHT: float = 96.0
const ON_STEP_X: float = 450.0
const GOES_ON: Array[String] = ["run", "walk", "idle"]
const TAKE_OFF_POSE: String = "run"


func _initialize() -> void:
	await process_frame
	make_platform(FLOOR_LEFT, FLOOR_RIGHT)
	var results: Array[bool] = []
	results.append(_every_state_is_shown())
	results.append(_each_state_floor_and_speed_gives_its_pose())
	results.append(_in_the_air_on_landing_and_after_the_pose_follows_its_speeds())
	results.append(_the_run_plays_one_loop_per_stride())
	results.append(await _in_the_scene_the_dog_lies_down_stands_and_runs())
	results.append(await _the_dog_keeps_its_size_and_takes_the_stand_in_s_tint())
	results.append(await _a_lunge_rises_tops_falls_lands_and_stands())
	results.append(await _a_drop_runs_to_the_edge_rises_tops_falls_and_runs_on())
	results.append(await _thrown_off_it_rises_tops_falls_lands_and_stands())
	results.append(await _a_jump_up_a_step_rises_and_goes_on_in_order())
	finish(results)


## No state is left out of the three lists, so a new one has to be given its pose.
func _every_state_is_shown() -> bool:
	var missing: Array[String] = []
	for state: int in Demon.State.values():
		if state not in STANDING and state not in WALKING and state not in LEAPING:
			missing.append(Demon.State.find_key(state))
	return report(missing.is_empty(), "Every state has a pose%s"
			% ("" if missing.is_empty() else ": missing " + ", ".join(missing)))


func _each_state_floor_and_speed_gives_its_pose() -> bool:
	# [state, on the floor, speed across, pose]
	var cases: Array[Array] = []
	for state: Demon.State in STANDING:
		cases.append([state, true, 0.0, DemonAnimation.Pose.IDLE])
		cases.append([state, true, FAST, DemonAnimation.Pose.IDLE])
		cases.append([state, false, 0.0, DemonAnimation.Pose.LEAP])
	for state: Demon.State in WALKING:
		cases.append([state, true, 0.0, DemonAnimation.Pose.IDLE])
		cases.append([state, true, SLOW, DemonAnimation.Pose.IDLE])
		cases.append([state, true, PATROL, DemonAnimation.Pose.WALK])
		cases.append([state, true, -PATROL, DemonAnimation.Pose.WALK])
		cases.append([state, true, WALK_MAX_SPEED, DemonAnimation.Pose.RUN])
		cases.append([state, true, FAST, DemonAnimation.Pose.RUN])
		cases.append([state, true, -FAST, DemonAnimation.Pose.RUN])
		cases.append([state, false, FAST, DemonAnimation.Pose.LEAP])
	for state: Demon.State in LEAPING:
		cases.append([state, true, 0.0, DemonAnimation.Pose.IDLE])
		cases.append([state, false, FAST, DemonAnimation.Pose.LEAP])
	var wrong: Array[String] = []
	for case: Array in cases:
		var got: DemonAnimation.Pose = DemonAnimation.pose_for(case[0], case[1], case[2],
				RUN_MIN_SPEED, WALK_MAX_SPEED)
		if got != case[3]:
			wrong.append("%s floor %s %.0f px/s: %s, not %s" % [Demon.State.find_key(case[0]),
					case[1], case[2], DemonAnimation.Pose.find_key(got),
					DemonAnimation.Pose.find_key(case[3])])
	return report(wrong.is_empty(), "Poses, %d cases%s" % [cases.size(),
			"" if wrong.is_empty() else ": " + "; ".join(wrong)])


func _in_the_air_on_landing_and_after_the_pose_follows_its_speeds() -> bool:
	var cases: Array[Array] = []
	for state: Demon.State in STANDING + WALKING + LEAPING:
		cases.append([state, false, FAST, RISE_SPEED, false, DemonAnimation.Pose.RISE])
		cases.append([state, false, FAST, -NEAR_TOP_SPEED, false, DemonAnimation.Pose.LEAP])
		cases.append([state, false, FAST, NEAR_TOP_SPEED, false, DemonAnimation.Pose.LEAP])
		cases.append([state, false, FAST, FALL_SPEED, false, DemonAnimation.Pose.FALL])
		cases.append([state, true, 0.0, 0.0, true, DemonAnimation.Pose.LAND])
		cases.append([state, true, SLOW, 0.0, true, DemonAnimation.Pose.LAND])
	for state: Demon.State in LEAPING:
		cases.append([state, true, FAST, 0.0, true, DemonAnimation.Pose.LAND])
		cases.append([state, true, 0.0, 0.0, false, DemonAnimation.Pose.IDLE])
		cases.append([state, true, PATROL, 0.0, false, DemonAnimation.Pose.WALK])
		cases.append([state, true, -FAST, 0.0, false, DemonAnimation.Pose.RUN])
	for state: Demon.State in WALKING:
		cases.append([state, true, PATROL, 0.0, true, DemonAnimation.Pose.WALK])
		cases.append([state, true, -FAST, 0.0, true, DemonAnimation.Pose.RUN])
	for state: Demon.State in STANDING:
		cases.append([state, true, FAST, 0.0, true, DemonAnimation.Pose.IDLE])
	var wrong: Array[String] = []
	for case: Array in cases:
		var got: DemonAnimation.Pose = DemonAnimation.pose_for(case[0], case[1], case[2],
				RUN_MIN_SPEED, WALK_MAX_SPEED, case[3], TOP_BAND, case[4])
		if got != case[5]:
			wrong.append("%s floor %s %.0f px/s across, %.0f down, landing %s: %s, not %s" % [
					Demon.State.find_key(case[0]), case[1], case[2], case[3], case[4],
					DemonAnimation.Pose.find_key(got), DemonAnimation.Pose.find_key(case[5])])
	return report(wrong.is_empty(), "Air, landing and floor poses, %d cases%s" % [cases.size(),
			"" if wrong.is_empty() else ": " + "; ".join(wrong)])


## At any speed, the frames shown while running Stride Length make one loop.
func _the_run_plays_one_loop_per_stride() -> bool:
	var stride: float = 260.0
	var fps: float = 12.0
	var wrong: Array[String] = []
	for speed: float in [150.0, 400.0, 560.0, -560.0]:
		var speed_scale: float = DemonAnimation.run_speed_scale(speed, stride, RUN_FRAMES, fps)
		var frames_per_stride: float = speed_scale * fps * stride / absf(speed)
		if not is_equal_approx(frames_per_stride, RUN_FRAMES):
			wrong.append("%.0f px/s: %.2f frames per stride" % [speed, frames_per_stride])
	return report(wrong.is_empty(), "Run pace, 4 speeds%s"
			% ("" if wrong.is_empty() else ": " + "; ".join(wrong)))


func _in_the_scene_the_dog_lies_down_stands_and_runs() -> bool:
	var demon: Demon = DEMON_SCENE.instantiate() as Demon
	demon.position = START
	root.add_child(demon)
	await wait_frames(SETTLE_FRAMES)
	var body: Vector2 = ((demon.get_node(^"CollisionShape2D") as CollisionShape2D).shape
			as RectangleShape2D).size
	var placeholder: Polygon2D = demon.get_node(^"Placeholder") as Polygon2D
	var sprite: AnimatedSprite2D = demon.get_node_or_null(^"Sprite") as AnimatedSprite2D
	if sprite == null:
		demon.queue_free()
		return report(false, "In the scene: no Sprite; body %s" % body)
	var frames: SpriteFrames = sprite.sprite_frames
	var has_run: bool = frames.has_animation(DemonAnimation.RUN)
	var run_ok: bool = (has_run and frames.get_frame_count(DemonAnimation.RUN) == RUN_FRAMES
			and frames.get_animation_loop(DemonAnimation.RUN))
	var has_walk: bool = frames.has_animation(DemonAnimation.WALK)
	var walk_ok: bool = (has_walk and frames.get_frame_count(DemonAnimation.WALK) == WALK_FRAMES
			and frames.get_animation_loop(DemonAnimation.WALK))
	var has_idle: bool = (frames.has_animation(DemonAnimation.IDLE)
			and frames.get_frame_count(DemonAnimation.IDLE) == IDLE_FRAMES
			and frames.get_animation_loop(DemonAnimation.IDLE))
	await process_frame
	var standing_state: String = Demon.State.find_key(demon.get_state())
	var stands_idle: bool = sprite.animation == DemonAnimation.IDLE and sprite.is_playing()
	var faces_as_the_demon: bool = sprite.flip_h == (demon.get_facing() < 0.0)
	var man: Player = await spawn_on_floor(Vector2(SEEN_X, START.y))
	var ran: bool = false
	for _frame: int in CHASE_FRAMES:
		await process_frame
		ran = ran or (demon.get_state() == Demon.State.CHASE
				and sprite.animation == DemonAnimation.RUN and sprite.is_playing())
	var hidden_rectangle: bool = placeholder.self_modulate.a == 0.0
	demon.queue_free()
	if man != null:
		await remove_player(man)
	var passed: bool = (body.x > body.y and run_ok and walk_ok and has_idle and hidden_rectangle
			and stands_idle and faces_as_the_demon and ran)
	return report(passed,
			("In the scene: body %s, lying down %s; run with %d frames, looping %s; walk with %d "
			+ "frames, looping %s; idle with %d frames, looping %s; rectangle hidden %s; in %s it "
			+ "plays idle %s; facing as the demon %s; chasing it runs %s") % [body, body.x > body.y,
			frames.get_frame_count(DemonAnimation.RUN) if has_run else 0, run_ok,
			frames.get_frame_count(DemonAnimation.WALK) if has_walk else 0, walk_ok,
			frames.get_frame_count(DemonAnimation.IDLE), has_idle, hidden_rectangle,
			standing_state, stands_idle, faces_as_the_demon, ran])


## The stand-in lying flat while stunned and drawn over the man while it grabs.
func _the_dog_keeps_its_size_and_takes_the_stand_in_s_tint() -> bool:
	var demon: Demon = DEMON_SCENE.instantiate() as Demon
	demon.position = START
	root.add_child(demon)
	await wait_frames(SETTLE_FRAMES)
	var placeholder: DemonPlaceholder = demon.get_node(^"Placeholder") as DemonPlaceholder
	var sprite: Node2D = demon.get_node_or_null(^"Sprite") as Node2D
	if sprite == null:
		demon.queue_free()
		return report(false, "Size and tint: no Sprite")
	var own_scale: Vector2 = sprite.global_transform.get_scale()
	placeholder._on_demon_state_changed(Demon.State.IDLE, Demon.State.STUNNED)
	# process_frame comes before the nodes' _process on its frame: one more for the stand-in's.
	await process_frame
	await process_frame
	var stunned_scale: Vector2 = sprite.global_transform.get_scale()
	var squashed: bool = placeholder.scale != Vector2.ONE
	var tinted: bool = sprite.modulate == placeholder.modulate and sprite.modulate != Color.WHITE
	placeholder._on_demon_state_changed(Demon.State.STUNNED, Demon.State.GRAB)
	await process_frame
	await process_frame
	var over_him: bool = sprite.z_index == placeholder.z_index and sprite.z_index != 0
	demon.queue_free()
	var passed: bool = squashed and own_scale.is_equal_approx(stunned_scale) and tinted and over_him
	return report(passed,
			("Size and tint: stand-in squashed %s, dog at %s before and %s stunned; tinted as the "
			+ "stand-in %s; Z Index as the stand-in while it grabs %s") % [squashed, own_scale,
			stunned_scale, tinted, over_him])


func _a_lunge_rises_tops_falls_lands_and_stands() -> bool:
	var stats: DemonStats = DOG_STATS.duplicate(true) as DemonStats
	for attack: DemonAttack in stats.attacks.duplicate():
		if attack.animation != &"lunge":
			stats.attacks.erase(attack)
		else:
			attack.chance_per_second = 1.0
	var man: Player = await spawn_on_floor(Vector2(LUNGE_MAN_X, START.y))
	man.get_node(^"Hurtbox").set_deferred(&"monitorable", false)
	var demon: Demon = _dog_with(stats, START)
	var leap: Dictionary = await _watch_a_leap(demon, Demon.State.LUNGE)
	return await _report_leap("Missed lunge", demon, leap, [man], false, "idle")


func _a_drop_runs_to_the_edge_rises_tops_falls_and_runs_on() -> bool:
	var shelf: StaticBody2D = make_platform(SHELF_LEFT, SHELF_RIGHT, -SHELF_HEIGHT)
	var man: Player = await spawn_on_floor(Vector2(DROP_MAN_X, START.y))
	var demon: Demon = _dog_with(JUMPING_STATS, Vector2(ON_SHELF_X, START.y - SHELF_HEIGHT))
	var leap: Dictionary = await _watch_a_leap(demon, Demon.State.DROP)
	return await _report_leap("Drop", demon, leap, [man, shelf], true, "run")


func _thrown_off_it_rises_tops_falls_lands_and_stands() -> bool:
	var man: Player = await spawn_on_floor(Vector2(THROW_MAN_X, START.y))
	var demon: Demon = _dog_with(DOG_STATS, START)
	await wait_frames(CHASE_BEFORE_THROW_FRAMES)
	(demon.get_node(^"Repellable") as Repellable).repelled.emit(man.global_position)
	var leap: Dictionary = await _watch_a_leap(demon, Demon.State.THROWN)
	return await _report_leap("Thrown", demon, leap, [man], false, "idle")


func _a_jump_up_a_step_rises_and_goes_on_in_order() -> bool:
	var step: StaticBody2D = make_wall(STEP_LEFT, FLOOR_RIGHT, -STEP_HEIGHT)
	var man: Player = await spawn_on_floor(Vector2(ON_STEP_X, START.y - STEP_HEIGHT))
	man.get_node(^"Hurtbox").set_deferred(&"monitorable", false)
	var demon: Demon = _dog_with(JUMPING_STATS, START)
	var leap: Dictionary = await _watch_a_leap(demon, Demon.State.JUMP)
	var arc: Array[String] = []
	for setting: StringName in [&"rise_frame", &"top_frame", &"fall_frame"]:
		arc.append(str(_setting_of(demon, setting, -1)))
	var land_frames: int = roundi(float(_setting_of(demon, &"land_time", -1.0))
			/ root.get_process_delta_time())
	var air: Array[String] = leap["air"]
	var after_take_off: Array[String] = air.slice(1) if air.size() > 1 and air[0] == TAKE_OFF_POSE else air
	var in_order: bool = not after_take_off.is_empty() and after_take_off[0] == arc[0]
	var reached: int = 0
	for shown: String in after_take_off:
		var index: int = arc.find(shown)
		in_order = in_order and index >= reached
		reached = maxi(reached, index)
	var landing_frames: int = leap["landing_frames"]
	var then: String = leap["then"]
	demon.queue_free()
	step.queue_free()
	await remove_player(man)
	await wait_frames(SETTLE_FRAMES)
	return report(in_order and (leap["still_before_take_off"] as Array).is_empty()
			and landing_frames <= land_frames and then in GOES_ON,
			("Jump up a step of %.0f px: in the air %s (from %s, in that order, after at most one %s); still while moving before "
			+ "take-off %s; landing frame for %d frames (at most %d); then %s (one of %s)") % [STEP_HEIGHT,
			", ".join(air), ", ".join(arc), TAKE_OFF_POSE, leap["still_before_take_off"], landing_frames, land_frames,
			then, GOES_ON])


func _dog_with(stats: DemonStats, at: Vector2) -> Demon:
	seed(LEAP_SEED)
	var demon: Demon = DEMON_SCENE.instantiate() as Demon
	demon.stats = stats
	demon.position = at
	root.add_child(demon)
	return demon


func _watch_a_leap(demon: Demon, leap_state: Demon.State) -> Dictionary:
	var sprite: AnimatedSprite2D = demon.get_node(^"Sprite") as AnimatedSprite2D
	var land_frame: int = _setting_of(demon, &"land_frame", -1)
	var air: Array[String] = []
	var still_before_take_off: Array[String] = []
	var landing_frames: int = 0
	var then: String = "nothing in %d frames" % LEAP_WATCH_FRAMES
	var left_the_floor: bool = false
	var leapt: bool = false
	var drawn_on: int = Engine.get_process_frames()
	for _frame: int in LEAP_WATCH_FRAMES:
		await physics_frame
		leapt = leapt or demon.get_state() == leap_state
		if not leapt or Engine.get_process_frames() == drawn_on:
			continue
		drawn_on = Engine.get_process_frames()
		var still_run: bool = sprite.animation == DemonAnimation.RUN and not sprite.is_playing()
		var shown: String = (str(sprite.frame) if still_run
				else "%s%s" % [sprite.animation, "" if sprite.is_playing() else " still"])
		if not demon.is_on_floor():
			left_the_floor = true
			if air.is_empty() or air.back() != shown:
				air.append(shown)
		elif not left_the_floor:
			if (demon.get_state() == leap_state and still_run
					and absf(demon.velocity.x) >= RUN_MIN_SPEED):
				still_before_take_off.append("%s at %.0f px/s" % [shown, demon.velocity.x])
		elif still_run and sprite.frame == land_frame:
			landing_frames += 1
		else:
			then = shown
			break
	return {"air": air, "still_before_take_off": still_before_take_off,
			"landing_frames": landing_frames, "then": then}


func _report_leap(what: String, demon: Demon, leap: Dictionary, others: Array[Node],
		lands_running: bool, then: String) -> bool:
	var arc: Array[String] = []
	for setting: StringName in [&"rise_frame", &"top_frame", &"fall_frame"]:
		arc.append(str(_setting_of(demon, setting, -1)))
	var land_time: float = _setting_of(demon, &"land_time", -1.0)
	var land_frames: int = roundi(land_time / root.get_process_delta_time())
	var landing_frames: int = leap["landing_frames"]
	var landing_ok: bool = (landing_frames >= 1 and landing_frames <= land_frames
			if lands_running else absi(landing_frames - land_frames) <= LANDING_TOLERANCE_FRAMES)
	demon.queue_free()
	for node: Node in others:
		if node is Player:
			await remove_player(node as Player)
		else:
			node.queue_free()
	await wait_frames(SETTLE_FRAMES)
	var passed: bool = (leap["air"] == arc and (leap["still_before_take_off"] as Array).is_empty()
			and landing_ok and leap["then"] == then)
	return report(passed,
			("%s: in the air %s (want %s); still while moving before take-off %s; landing frame "
			+ "for %d frames (want %s%d); then %s (want %s)") % [what, ", ".join(leap["air"]),
			", ".join(arc), leap["still_before_take_off"], landing_frames,
			"1 to " if lands_running else "", land_frames, leap["then"], then])


func _setting_of(demon: Demon, setting: StringName, missing: Variant) -> Variant:
	var value: Variant = demon.get_node(^"DemonAnimation").get(setting)
	return missing if value == null else value
