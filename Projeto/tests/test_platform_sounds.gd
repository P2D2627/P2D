# Checks the collapsing platform's sounds: one as it starts to break, one as it comes back, and none for a hop off it
# too quick to set it off.
extends "res://tests/test_collapsing_platform.gd"

## Frames after his landing the jump of a hop comes at: too soon to set it off, and just late enough to.
const QUICK_HOP: int = 1
const SLOW_HOP: int = 2


func _initialize() -> void:
	make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var results: Array[bool] = []
	results.append(await _each_sound_plays_once_on_its_own_step())
	results.append(await _a_hop_sounds_only_if_it_sets_it_off(QUICK_HOP, 0))
	results.append(await _a_hop_sounds_only_if_it_sets_it_off(SLOW_HOP, 1))
	results.append(await _one_that_stays_gone_never_plays_the_regen())
	await wait_for_the_sounds_to_stop()
	finish(results)


func _each_sound_plays_once_on_its_own_step() -> bool:
	var platform: CollapsingPlatform = _make_platform(COME_BACK_TIME)
	var collapse: SoundEmitter = platform.get_node(^"Sounds/Collapse") as SoundEmitter
	var regen: SoundEmitter = platform.get_node(^"Sounds/Regen") as SoundEmitter
	var heard: Array[Array] = [_steps_of(collapse), _steps_of(regen)]
	var steps: Array[int] = [-1, -1]
	platform.collapsing.connect(func() -> void: steps[0] = Engine.get_physics_frames())
	platform.came_back.connect(func() -> void: steps[1] = Engine.get_physics_frames())
	await wait_frames(2)
	var quiet: bool = heard[0].is_empty() and heard[1].is_empty()
	var player: Player = spawn_player(OVER_IT)
	await wait_until(func() -> bool: return steps[1] >= 0, WATCH_FRAMES * 4)
	var in_step: bool = heard[0] == [steps[0]] and heard[1] == [steps[1]]
	var middle: float = PLATFORM_LEFT + WIDTH_TILES * TILE / 2.0
	var from_its_middle: bool = is_equal_approx(collapse.global_position.x, middle) \
			and is_equal_approx(regen.global_position.x, middle)
	var set_up: Array[String] = []
	for emitter: SoundEmitter in [collapse, regen]:
		set_up.append(emitter.one_shots.resource_path.get_file())
		set_up.append(emitter.one_shot_player.bus)
	await _take_out(player, platform)
	return report(quiet and in_step and from_its_middle
			and set_up == ["platform_collapse.wav", "PlatformCollapse", "platform_regen.wav", "PlatformRegen"],
			"Sounds %s: quiet before %s, once each on the steps it breaks and comes back %s, from its middle %s"
			% [set_up, quiet, in_step, from_its_middle])


## He lands and jumps off after frames: the platform breaks, and sounds, wanted times.
func _a_hop_sounds_only_if_it_sets_it_off(after: int, wanted: int) -> bool:
	var platform: CollapsingPlatform = _make_platform(0.0)
	var heard: Array[int] = _steps_of(platform.get_node(^"Sounds/Collapse") as SoundEmitter)
	var set_off: Array[int] = [0]
	platform.collapsing.connect(func() -> void: set_off[0] += 1)
	var player: Player = spawn_player(OVER_IT)
	var stand_in: StandInInput = put_a_stand_in(player)
	stand_in.hold_jump = true
	await wait_until(player.is_on_floor, WATCH_FRAMES * 2)
	await wait_frames(after)
	stand_in.press_jump()
	var hopped: bool = await wait_until(func() -> bool: return player.velocity.y < 0.0, WATCH_FRAMES)
	# Before he can come down on it again.
	await wait_until(func() -> bool: return player.velocity.y >= 0.0, WATCH_FRAMES)
	var sounds: int = heard.size()
	var breaks: int = set_off[0]
	await _take_out(player, platform)
	return report(hopped and breaks == wanted and sounds == wanted,
			"Hop %d frame(s) after landing: hopped %s, broke %d time(s), sounded %d (wants %d)"
			% [after, hopped, breaks, sounds, wanted])


func _one_that_stays_gone_never_plays_the_regen() -> bool:
	var platform: CollapsingPlatform = _make_platform(0.0)
	var heard: Array[int] = _steps_of(platform.get_node(^"Sounds/Regen") as SoundEmitter)
	var player: Player = spawn_player(OVER_IT)
	var gone: bool = await wait_until(
			func() -> bool: return platform.get_phase() == CollapsingPlatform.Phase.GONE, WATCH_FRAMES * 3)
	await wait_frames(WATCH_FRAMES)
	var silent: bool = heard.is_empty()
	await _take_out(player, platform)
	return report(gone and silent, "Come Back Time 0: gone %s, no regen a second later %s" % [gone, silent])


## The physics frames emitter's one-shots start on, from now on.
func _steps_of(emitter: SoundEmitter) -> Array[int]:
	var steps: Array[int] = []
	emitter.one_shot_played.connect(
			func(_at: Vector2, _side: float) -> void: steps.append(Engine.get_physics_frames()))
	return steps


func _take_out(player: Player, platform: CollapsingPlatform) -> void:
	await remove_player(player)
	platform.queue_free()
	await physics_frame
