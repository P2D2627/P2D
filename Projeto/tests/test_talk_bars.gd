# Checks the bars a scripted moment holds with no talk (TalkFraming.hold_bars and release_bars), as the
# man's talks to himself do. Held at once, they are in on that very frame; held otherwise, they slide in
# over Bars In Time. They stay in while any holder holds them: one holder letting go, the same holder
# holding twice, or a holder that held nothing letting go leaves them in, and they slide out once the last
# one lets go. A hold made as the camera enters the tree, before its ready, as the level's opening does,
# already shows them. With a talk, the bars stay in after the talk ends while a holder holds them, and stay
# in after the holder lets go while the talk shows them. With Show Bars off no hold shows a bar, and with
# Reduce Motion a hold fades them in at their whole height. The player's Cinematic bars option off
# does the same as Show Bars off, also for a hold made before the camera's ready. Cinematic bars and
# Reduce motion changed in the pause count at once for bars already held, in the pause; with nothing
# held, a change brings in no bar, and bars sliding out are out at once.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_talk_bars.gd
extends "res://tests/support/player_test.gd"

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const CAMERA_SCENE: PackedScene = preload("res://scenes/others/camera/game_camera.tscn")
const LINES: String = """~ start
Velvet: A line that stays on the screen until the test takes the balloon away.
=> END
"""
const SCREEN: Vector2 = Vector2(1920.0, 1080.0)
const HOLDER: StringName = &"holder"
const OTHER: StringName = &"other"
## Where the talker stands from the man, in px.
const TALKER_AT: float = 200.0
## Frames past a time, for the tween's last idle step.
const SLACK_FRAMES: int = 6
const TOLERANCE: float = 0.01


func _initialize() -> void:
	# Without a window the root is 64 x 64 px and the Expand aspect makes it 1920 x 1920: set the screen first.
	await process_frame
	root.size = Vector2i(SCREEN)
	await process_frame
	var results: Array[bool] = []
	results.append(await _held_at_once_they_are_in_that_frame())
	results.append(await _held_otherwise_they_slide_in())
	results.append(await _they_stay_in_until_the_last_holder_lets_go())
	results.append(await _a_second_hold_or_a_stranger_s_release_changes_nothing())
	results.append(await _a_hold_before_the_camera_is_ready_shows_them())
	results.append(await _without_bars_or_with_reduce_motion())
	results.append(await _the_cinematic_bars_option_off_shows_no_held_bars())
	results.append(await _the_cinematic_bars_option_off_counts_before_the_camera_is_ready())
	results.append(await _the_cinematic_bars_option_changed_in_the_pause_counts_at_once())
	results.append(await _reduce_motion_turned_on_in_the_pause_counts_at_once())
	results.append(await _an_option_changed_with_nothing_held_leaves_them_out())
	var dialogue: DialogueResource = root.get_node(^"DialogueManager").call(&"create_resource_from_text", LINES)
	make_platform(-4000.0, 4000.0)
	var player: Player = await spawn_on_floor(Vector2(0.0, -2.0))
	if player == null:
		results.append(report(false, "The man never landed"))
	else:
		results.append(await _a_talk_and_a_holder_keep_them_in_for_each_other(player, dialogue))
		results.append(await _options_changed_in_the_pause_count_for_a_talk_s_bars(player, dialogue))
		await remove_player(player)
	finish(results)


func _held_at_once_they_are_in_that_frame() -> bool:
	var camera: GameCamera = _add_camera(null)
	await physics_frame
	var framing: TalkFraming = _framing_of(camera)
	framing.hold_bars(HOLDER, true)
	var height: float = framing.get_bar_height()
	var alpha: float = framing.get_bar_alpha()
	var full: float = _full(framing)
	await _drop(camera)
	return report(absf(height - full) < TOLERANCE and is_equal_approx(alpha, 1.0),
			"Held at once: in that frame %.1f px (%.1f) at alpha %.2f" % [height, full, alpha])


func _held_otherwise_they_slide_in() -> bool:
	var camera: GameCamera = _add_camera(null)
	await physics_frame
	var framing: TalkFraming = _framing_of(camera)
	framing.hold_bars(HOLDER, false)
	var at_start: float = framing.get_bar_height()
	await wait_frames(ceili(framing.bars_in_time / 2.0 * Engine.physics_ticks_per_second))
	var half_way: float = framing.get_bar_height()
	await wait_frames(_frames(framing.bars_in_time / 2.0))
	var at_end: float = framing.get_bar_height()
	var full: float = _full(framing)
	await _drop(camera)
	return report(at_start < full and half_way > 0.0 and half_way < full and absf(at_end - full) < TOLERANCE,
			"Held sliding: %.1f px at first, %.1f half way, %.1f after Bars In Time (%.1f)"
			% [at_start, half_way, at_end, full])


func _they_stay_in_until_the_last_holder_lets_go() -> bool:
	var camera: GameCamera = _add_camera(null)
	await physics_frame
	var framing: TalkFraming = _framing_of(camera)
	framing.hold_bars(HOLDER, true)
	framing.hold_bars(OTHER, true)
	framing.release_bars(HOLDER)
	await wait_frames(_frames(framing.bars_out_time))
	var one_left: float = framing.get_bar_height()
	framing.release_bars(OTHER)
	await wait_frames(_frames(framing.bars_out_time))
	var none_left: float = framing.get_bar_height()
	var full: float = _full(framing)
	await _drop(camera)
	return report(absf(one_left - full) < TOLERANCE and none_left == 0.0,
			"Two holders: one lets go, %.1f px (%.1f); the last lets go, %.1f (0)" % [one_left, full, none_left])


func _a_second_hold_or_a_stranger_s_release_changes_nothing() -> bool:
	var camera: GameCamera = _add_camera(null)
	await physics_frame
	var framing: TalkFraming = _framing_of(camera)
	framing.hold_bars(HOLDER, true)
	framing.hold_bars(HOLDER, true)
	framing.release_bars(OTHER)
	await wait_frames(_frames(framing.bars_out_time))
	var after_stranger: float = framing.get_bar_height()
	framing.release_bars(HOLDER)
	await wait_frames(_frames(framing.bars_out_time))
	var after_one_release: float = framing.get_bar_height()
	var full: float = _full(framing)
	await _drop(camera)
	return report(absf(after_stranger - full) < TOLERANCE and after_one_release == 0.0,
			"Held twice by one holder: after a release by one that held nothing %.1f px (%.1f); after one release of its own %.1f (0)"
			% [after_stranger, full, after_one_release])


func _a_hold_before_the_camera_is_ready_shows_them() -> bool:
	var camera: GameCamera = CAMERA_SCENE.instantiate() as GameCamera
	var framing: TalkFraming = _framing_of(camera)
	var held_before_ready: Array[bool] = [false]
	# tree_entered comes after the framing's _enter_tree and before any _ready.
	var hold: Callable = func() -> void:
			held_before_ready[0] = not framing.is_node_ready()
			framing.hold_bars(HOLDER, true)
	framing.tree_entered.connect(hold, CONNECT_ONE_SHOT)
	root.add_child(camera)
	var height: float = framing.get_bar_height()
	await physics_frame
	var after_a_frame: float = framing.get_bar_height()
	var full: float = _full(framing)
	await _drop(camera)
	return report(held_before_ready[0] and absf(height - full) < TOLERANCE and absf(after_a_frame - full) < TOLERANCE,
			"Held before the camera's ready (%s): %.1f px once in the tree, %.1f a frame later (%.1f)"
			% [held_before_ready[0], height, after_a_frame, full])


func _without_bars_or_with_reduce_motion() -> bool:
	var camera: GameCamera = _add_camera(null)
	await physics_frame
	var framing: TalkFraming = _framing_of(camera)
	framing.show_bars = false
	framing.hold_bars(HOLDER, true)
	framing.hold_bars(OTHER, false)
	await wait_frames(_frames(framing.bars_in_time))
	var hidden: float = framing.get_bar_height()
	framing.release_bars(HOLDER)
	framing.release_bars(OTHER)
	framing.show_bars = true
	framing.reduce_motion = true
	framing.hold_bars(HOLDER, false)
	await wait_frames(ceili(framing.bars_fade_time / 2.0 * Engine.physics_ticks_per_second))
	var fading_height: float = framing.get_bar_height()
	var fading_alpha: float = framing.get_bar_alpha()
	var full: float = _full(framing)
	await _drop(camera)
	return report(hidden == 0.0 and absf(fading_height - full) < TOLERANCE and fading_alpha > 0.0 and fading_alpha < 1.0,
			"Show Bars off: held, %.1f px (0); Reduce Motion: half way in, %.1f px (%.1f) at alpha %.2f"
			% [hidden, fading_height, full, fading_alpha])


## The player's Cinematic bars option off (autoload Settings), with Show Bars here on: no hold shows
## a bar, at once or sliding. The option goes back to its default.
func _the_cinematic_bars_option_off_shows_no_held_bars() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Cinematic bars option off, held: the autoload Settings is missing")
	settings.set_cinematic_bars(false)
	var camera: GameCamera = _add_camera(null)
	await physics_frame
	var framing: TalkFraming = _framing_of(camera)
	framing.hold_bars(HOLDER, true)
	var at_once: float = framing.get_bar_height()
	framing.hold_bars(OTHER, false)
	await wait_frames(_frames(framing.bars_in_time))
	var after_sliding: float = framing.get_bar_height()
	await _drop(camera)
	settings.set_cinematic_bars(GameSettings.DEFAULT_CINEMATIC_BARS)
	return report(at_once == 0.0 and after_sliding == 0.0,
			("Cinematic bars option off: held at once %.1f px (0); held sliding, after Bars In Time"
			+ " %.1f (0)") % [at_once, after_sliding])


## The same, with the hold made as the camera enters the tree, before its ready, as the level's
## opening does: the option already counts there. The option goes back to its default.
func _the_cinematic_bars_option_off_counts_before_the_camera_is_ready() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Cinematic bars off, early hold: the autoload Settings is missing")
	settings.set_cinematic_bars(false)
	var camera: GameCamera = CAMERA_SCENE.instantiate() as GameCamera
	var framing: TalkFraming = _framing_of(camera)
	var held_before_ready: Array[bool] = [false]
	var hold: Callable = func() -> void:
			held_before_ready[0] = not framing.is_node_ready()
			framing.hold_bars(HOLDER, true)
	framing.tree_entered.connect(hold, CONNECT_ONE_SHOT)
	root.add_child(camera)
	var height: float = framing.get_bar_height()
	await physics_frame
	var after_a_frame: float = framing.get_bar_height()
	await _drop(camera)
	settings.set_cinematic_bars(GameSettings.DEFAULT_CINEMATIC_BARS)
	return report(held_before_ready[0] and height == 0.0 and after_a_frame == 0.0,
			("Cinematic bars option off, held before the camera's ready (%s): %.1f px once in the"
			+ " tree, %.1f a frame later (0)") % [held_before_ready[0], height, after_a_frame])


## The player's Cinematic bars option changed in the pause, with the bars held, counts at once, in
## the pause, as Settings says each option does: off, the bars go; on again, they are back in. A
## hold made with the option off shows them as soon as it is turned on. The option goes back to its
## default.
func _the_cinematic_bars_option_changed_in_the_pause_counts_at_once() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Cinematic bars changed in the pause: the autoload Settings is missing")
	var camera: GameCamera = _add_camera(null)
	await physics_frame
	var framing: TalkFraming = _framing_of(camera)
	var full: float = _full(framing)
	framing.hold_bars(HOLDER, true)
	paused = true
	settings.set_cinematic_bars(false)
	await process_frame
	var turned_off: float = framing.get_bar_height()
	settings.set_cinematic_bars(true)
	await process_frame
	var turned_on: float = framing.get_bar_height()
	paused = false
	framing.release_bars(HOLDER)
	await wait_frames(_frames(framing.bars_out_time))
	settings.set_cinematic_bars(false)
	framing.hold_bars(HOLDER, true)
	paused = true
	settings.set_cinematic_bars(true)
	await process_frame
	var held_off_then_on: float = framing.get_bar_height()
	paused = false
	await _drop(camera)
	settings.set_cinematic_bars(GameSettings.DEFAULT_CINEMATIC_BARS)
	return report(turned_off == 0.0 and absf(turned_on - full) < TOLERANCE
			and absf(held_off_then_on - full) < TOLERANCE,
			("Cinematic bars changed in the pause, bars held: off, %.1f px (0); on again, %.1f (%.1f);"
			+ " held with it off, then turned on, %.1f") % [turned_off, turned_on, full, held_off_then_on])


## The player's Reduce motion turned on in the pause while held bars slide in: they are in at once,
## at their whole height and opaque, as a fade would end, where the slide's tween waits for the
## pause to end. Let go after it, they fade out at their whole height. The option goes back to its
## default.
func _reduce_motion_turned_on_in_the_pause_counts_at_once() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Reduce motion turned on in the pause: the autoload Settings is missing")
	var camera: GameCamera = _add_camera(null)
	await physics_frame
	var framing: TalkFraming = _framing_of(camera)
	var full: float = _full(framing)
	framing.hold_bars(HOLDER, false)
	await wait_frames(ceili(framing.bars_in_time / 4.0 * Engine.physics_ticks_per_second))
	var sliding: float = framing.get_bar_height()
	paused = true
	settings.set_reduce_motion(true)
	await process_frame
	var height: float = framing.get_bar_height()
	var alpha: float = framing.get_bar_alpha()
	paused = false
	framing.release_bars(HOLDER)
	await wait_frames(ceili(framing.bars_fade_time / 2.0 * Engine.physics_ticks_per_second))
	var fading_height: float = framing.get_bar_height()
	var fading_alpha: float = framing.get_bar_alpha()
	await _drop(camera)
	settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	var sliding_then: bool = sliding > 0.0 and sliding < full
	var at_once: bool = absf(height - full) < TOLERANCE and is_equal_approx(alpha, 1.0)
	var fades_out: bool = (absf(fading_height - full) < TOLERANCE and fading_alpha > 0.0
			and fading_alpha < 1.0)
	return report(sliding_then and at_once and fades_out,
			("Reduce motion turned on in the pause, bars sliding in at %.1f px: %.1f (%.1f) at alpha"
			+ " %.2f; let go, half way out %.1f px at alpha %.2f")
			% [sliding, height, full, alpha, fading_height, fading_alpha])


## An option changed in the pause with nothing held and no talk brings in no bar: Cinematic bars
## turned off and on, and Reduce motion turned on, leave them out. Bars let go and sliding out are
## all the way out at once when an option changes. The options go back to their defaults.
func _an_option_changed_with_nothing_held_leaves_them_out() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Options changed, nothing held: the autoload Settings is missing")
	var camera: GameCamera = _add_camera(null)
	await physics_frame
	var framing: TalkFraming = _framing_of(camera)
	var full: float = _full(framing)
	paused = true
	settings.set_cinematic_bars(false)
	settings.set_cinematic_bars(true)
	settings.set_reduce_motion(true)
	await process_frame
	var idle: float = framing.get_bar_height()
	paused = false
	settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	framing.hold_bars(HOLDER, true)
	framing.release_bars(HOLDER)
	await wait_frames(ceili(framing.bars_out_time / 4.0 * Engine.physics_ticks_per_second))
	var sliding_out: float = framing.get_bar_height()
	paused = true
	settings.set_cinematic_bars(false)
	await process_frame
	var out: float = framing.get_bar_height()
	paused = false
	await _drop(camera)
	settings.set_cinematic_bars(GameSettings.DEFAULT_CINEMATIC_BARS)
	return report(idle == 0.0 and sliding_out > 0.0 and sliding_out < full and out == 0.0,
			("Options changed in the pause, nothing held: %.1f px (0); let go, sliding out at"
			+ " %.1f (of %.1f), a change puts them at %.1f (0)") % [idle, sliding_out, full, out])


func _a_talk_and_a_holder_keep_them_in_for_each_other(player: Player, dialogue: DialogueResource) -> bool:
	var camera: GameCamera = _add_camera(player)
	await physics_frame
	var framing: TalkFraming = _framing_of(camera)
	var full: float = _full(framing)
	# Held, then a talk comes and goes: the holder keeps them in.
	framing.hold_bars(HOLDER, true)
	var first: DialogueBalloon = await _start_talk(player, dialogue, framing)
	await _end_talk(first, framing)
	var after_the_talk: float = framing.get_bar_height()
	framing.release_bars(HOLDER)
	await wait_frames(_frames(framing.bars_out_time))
	var after_the_holder: float = framing.get_bar_height()
	# A talk, then a holder comes and goes during it: the talk keeps them in.
	var second: DialogueBalloon = await _start_talk(player, dialogue, framing)
	framing.hold_bars(HOLDER, false)
	framing.release_bars(HOLDER)
	await wait_frames(_frames(framing.bars_out_time))
	var during_the_talk: float = framing.get_bar_height()
	await _end_talk(second, framing)
	var after_both: float = framing.get_bar_height()
	await _drop(camera)
	return report(absf(after_the_talk - full) < TOLERANCE and after_the_holder == 0.0
			and absf(during_the_talk - full) < TOLERANCE and after_both == 0.0,
			("With a talk (%.1f px in): held through it, %.1f after it and %.1f once let go;"
			+ " let go during it, %.1f while it shows and %.1f after it")
			% [full, after_the_talk, after_the_holder, during_the_talk, after_both])


## A talk with no holder, paused: Cinematic bars turned off takes its bars away at once, turned on
## again brings them back, and Reduce motion turned on leaves them in, whole and opaque. Once the
## talk ends, they go. The options go back to their defaults.
func _options_changed_in_the_pause_count_for_a_talk_s_bars(player: Player,
		dialogue: DialogueResource) -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Options changed in a talk: the autoload Settings is missing")
	var camera: GameCamera = _add_camera(player)
	await physics_frame
	var framing: TalkFraming = _framing_of(camera)
	var full: float = _full(framing)
	var talk: DialogueBalloon = await _start_talk(player, dialogue, framing)
	paused = true
	settings.set_cinematic_bars(false)
	await process_frame
	var turned_off: float = framing.get_bar_height()
	settings.set_cinematic_bars(true)
	await process_frame
	var turned_on: float = framing.get_bar_height()
	settings.set_reduce_motion(true)
	await process_frame
	var reduced: float = framing.get_bar_height()
	var alpha: float = framing.get_bar_alpha()
	paused = false
	settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	await _end_talk(talk, framing)
	var after: float = framing.get_bar_height()
	await _drop(camera)
	settings.set_cinematic_bars(GameSettings.DEFAULT_CINEMATIC_BARS)
	return report(turned_off == 0.0 and absf(turned_on - full) < TOLERANCE
			and absf(reduced - full) < TOLERANCE and is_equal_approx(alpha, 1.0) and after == 0.0,
			("A talk's bars, options changed in the pause: Cinematic bars off %.1f px (0), on again"
			+ " %.1f (%.1f); Reduce motion on %.1f at alpha %.2f; after the talk %.1f (0)")
			% [turned_off, turned_on, full, reduced, alpha, after])


func _add_camera(player: Player) -> GameCamera:
	var camera: GameCamera = CAMERA_SCENE.instantiate() as GameCamera
	camera.player = player
	root.add_child(camera)
	camera.make_current()
	return camera


func _framing_of(camera: GameCamera) -> TalkFraming:
	return camera.get_node(^"TalkFraming") as TalkFraming


func _full(framing: TalkFraming) -> float:
	return framing.bar_share * SCREEN.y


## Starts a talk with someone to the man's right, and waits until the bars are all the way in.
func _start_talk(player: Player, dialogue: DialogueResource, framing: TalkFraming) -> DialogueBalloon:
	var talker: Node2D = Node2D.new()
	talker.position = player.global_position + Vector2(TALKER_AT, 0.0)
	root.add_child(talker)
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate() as DialogueBalloon
	talker.add_child(balloon)
	balloon.start(dialogue, "start")
	await wait_frames(_frames(maxf(framing.bars_in_time, framing.enter_time)))
	return balloon


## Takes the balloon and its talker away, and waits for the bars and the camera to be done with the talk.
func _end_talk(balloon: DialogueBalloon, framing: TalkFraming) -> void:
	var talker: Node = balloon.get_parent()
	balloon.queue_free()
	await wait_frames(_frames(maxf(framing.bars_out_time, framing.return_time)))
	talker.queue_free()
	await physics_frame


func _drop(camera: GameCamera) -> void:
	camera.queue_free()
	await physics_frame


func _frames(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second) + SLACK_FRAMES
