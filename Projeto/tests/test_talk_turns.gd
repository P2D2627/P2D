# Checks that the talk's camera turns with who speaks (playtest of 01/12: it stayed on the man while
# Velvet spoke). With a talker to the man's right, once the first shot has held, the camera leans to
# her while she types a line that ends in answers, though the answers are already in the line; to him
# once the answers show; and back to her as her reply comes, right after his words, after at most Min
# Side Time. Lines skipped fast hold each side at least Min Side Time. Each turn is checked Lean Time after it starts, with a few frames of slack, while the
# line is still being typed.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_talk_turns.gd
extends "res://tests/support/player_test.gd"

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const CAMERA_SCENE: PackedScene = preload("res://scenes/others/camera/game_camera.tscn")
## Her lines are long, so each is still being typed once a lean is over.
const LINES: String = """~ start
Velvet: A line of hers with no answers, the one the talk opens on, while the first shot holds still.
Velvet: Now a line of hers that ends in answers, long enough to be still typing on the screen when the camera has had all the time it needs to lean.
- (Answer her)
	{{GameState.player_name}}: His words.
	Velvet: And her reply to them, long enough to be still typing on the screen when the camera has had all the time it needs to lean.
=> END
"""
const NAME: String = "Tester"
const SCREEN: Vector2 = Vector2(1920.0, 1080.0)
## Where the talker stands from the man, in px.
const TALKER_AT: float = 200.0
## How far the lean may be from Lean Share of the screen, in px of the level.
const LEAN_TOLERANCE: float = 0.5
## Frames past a time, for the last physics step.
const SLACK_FRAMES: int = 6
const LINE_FRAMES: int = 120
## Lines skipped in a row, and the frames each shows before it is skipped.
const SKIPS: int = 24
const SKIP_FRAMES: int = 10
## Under this, in px of the level, the camera holds still from one frame to the next.
const STILL_PX: float = 0.01
## Frames a hold may fall short of Min Side Time: the frame a lean starts on still shows the camera
## where it was.
const HOLD_SLACK_FRAMES: int = 1


func _initialize() -> void:
	# Without a window the root is 64 x 64 px and the Expand aspect makes it 1920 x 1920: set the screen first.
	await process_frame
	root.size = Vector2i(SCREEN)
	await process_frame
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	var name_before: String = progress.player_name
	progress.player_name = NAME
	var dialogue: DialogueResource = root.get_node(^"DialogueManager").call(&"create_resource_from_text", LINES)
	make_platform(-4000.0, 4000.0)
	var player: Player = await spawn_on_floor(Vector2(0.0, -2.0))
	var results: Array[bool] = []
	if player == null:
		results.append(report(false, "The man never landed"))
	else:
		results.append(await _the_camera_turns_with_who_speaks(player, dialogue))
		var skipped: DialogueResource = root.get_node(^"DialogueManager").call(&"create_resource_from_text",
				_skipped_lines())
		results.append(await _lines_skipped_fast_hold_each_side(player, skipped))
	progress.player_name = name_before
	finish(results)


func _the_camera_turns_with_who_speaks(player: Player, dialogue: DialogueResource) -> bool:
	var camera: GameCamera = CAMERA_SCENE.instantiate() as GameCamera
	camera.player = player
	root.add_child(camera)
	camera.make_current()
	var framing: TalkFraming = camera.get_node(^"TalkFraming") as TalkFraming
	await physics_frame
	put_a_stand_in(player)
	var talker: Node2D = Node2D.new()
	talker.position = player.global_position + Vector2(TALKER_AT, 0.0)
	root.add_child(talker)
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate() as DialogueBalloon
	talker.add_child(balloon)
	balloon.start(dialogue, "start")
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	await wait_frames(_frames(framing.enter_time))
	var centred_x: float = camera.global_position.x
	var lean: float = framing.lean_share * SCREEN.x / camera.zoom.x
	# The first shot holds, then leans to her.
	await wait_frames(_frames(framing.hold_time + framing.lean_time))
	var opening: float = camera.global_position.x - centred_x
	# Past any hold, her line with answers comes: they are in the line, not yet on screen.
	await wait_frames(_frames(framing.hold_time))
	balloon.next(balloon.dialogue_line.next_id)
	var asks: bool = await wait_until(balloon.is_at_a_choice, LINE_FRAMES)
	await wait_frames(_frames(framing.lean_time))
	var asking: bool = asks and not wheel.visible and not balloon.is_waiting_for_input
	var while_she_asks: float = camera.global_position.x - centred_x
	# The answers show: his turn.
	var answers: bool = await wait_until(func() -> bool: return wheel.visible, LINE_FRAMES * 5)
	await wait_frames(_frames(framing.lean_time))
	var at_the_answers: float = camera.global_position.x - centred_x
	# He answers, and at once her reply comes.
	wheel.point(Vector2.LEFT)
	wheel.confirm()
	var his: bool = await wait_until(balloon.is_on_left, LINE_FRAMES)
	balloon.next(balloon.dialogue_line.next_id)
	var replies: bool = await wait_until(_her_reply_shows.bind(balloon), LINE_FRAMES)
	# His side showed for less than Min Side Time: the turn to her waits for it, then leans.
	await wait_frames(_frames(framing.lean_time + framing.min_side_time))
	var replying: bool = replies and not balloon.is_waiting_for_input
	var while_she_replies: float = camera.global_position.x - centred_x
	balloon.queue_free()
	await wait_frames(_frames(framing.return_time))
	talker.queue_free()
	camera.queue_free()
	await wait_frames(2)
	var to_her: Callable = func(x: float) -> bool: return absf(x - lean) < LEAN_TOLERANCE
	var to_him: Callable = func(x: float) -> bool: return absf(x + lean) < LEAN_TOLERANCE
	return report(asking and answers and his and replying and to_her.call(opening)
			and to_her.call(while_she_asks) and to_him.call(at_the_answers) and to_her.call(while_she_replies),
			("The camera turns with who speaks (to her +%.1f, to him -%.1f): first shot %.1f; while she asks"
			+ " %.1f (typing %s); at the answers %.1f (shown %s); while she replies after his words %.1f"
			+ " (his line %s, typing %s)") % [lean, lean, opening, while_she_asks, asking, at_the_answers,
			answers, while_she_replies, his, replying])


## Lines skipped fast, one every Skip Frames, each by the other of the two (the playtest's back and forth,
## from the qa of 01/12): once on a side, the camera holds it at least Min Side Time before it leans
## again; and once the skipping stops, it comes to whoever has the turn.
func _lines_skipped_fast_hold_each_side(player: Player, dialogue: DialogueResource) -> bool:
	var camera: GameCamera = CAMERA_SCENE.instantiate() as GameCamera
	camera.player = player
	root.add_child(camera)
	camera.make_current()
	var framing: TalkFraming = camera.get_node(^"TalkFraming") as TalkFraming
	await physics_frame
	var talker: Node2D = Node2D.new()
	talker.position = player.global_position + Vector2(TALKER_AT, 0.0)
	root.add_child(talker)
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate() as DialogueBalloon
	talker.add_child(balloon)
	balloon.start(dialogue, "start")
	await wait_frames(_frames(framing.enter_time))
	var centred_x: float = camera.global_position.x
	var lean: float = framing.lean_share * SCREEN.x / camera.zoom.x
	await wait_frames(_frames(framing.hold_time + framing.lean_time))
	var xs: PackedFloat32Array = []
	for skip: int in SKIPS:
		for frame: int in SKIP_FRAMES:
			await physics_frame
			xs.append(camera.global_position.x)
		balloon.next(balloon.dialogue_line.next_id)
	for frame: int in _frames(framing.min_side_time + framing.lean_time * 2.0):
		await physics_frame
		xs.append(camera.global_position.x)
	var holds: Array[int] = _still_runs(xs)
	var between: Array[int] = holds.slice(1, holds.size() - 1)
	var shortest: int = between.min() if not between.is_empty() else 0
	var least: int = floori(framing.min_side_time * Engine.physics_ticks_per_second) - HOLD_SLACK_FRAMES
	var last_off: float = xs[xs.size() - 1] - centred_x - lean
	balloon.queue_free()
	await wait_frames(_frames(framing.return_time))
	talker.queue_free()
	camera.queue_free()
	await wait_frames(2)
	return report(between.size() >= 2 and shortest >= least and absf(last_off) < LEAN_TOLERANCE,
			("%d lines skipped, one every %d frames: the camera held each side, between leans, %s frames"
			+ " (at least %d); once they stop, %.1f px off the lean to her, who has the last line")
			% [SKIPS, SKIP_FRAMES, between, least, last_off])


## Lines that change turn with each, hers on the even ones and his on the odd ones, Skips of them after
## the first, so the last is hers.
func _skipped_lines() -> String:
	var lines: String = "~ start\n"
	for index: int in SKIPS + 1:
		var speaker: String = "Velvet" if index % 2 == 0 else "{{GameState.player_name}}"
		lines += "%s: Line %d, skipped soon after it shows.\n" % [speaker, index]
	return lines + "=> END\n"


## How many frames each run of xs holds still, in order: the frames that did not move from the one before.
func _still_runs(xs: PackedFloat32Array) -> Array[int]:
	var runs: Array[int] = []
	var run: int = 0
	for index: int in range(1, xs.size()):
		if absf(xs[index] - xs[index - 1]) < STILL_PX:
			run += 1
		elif run > 0:
			runs.append(run)
			run = 0
	if run > 0:
		runs.append(run)
	return runs


func _her_reply_shows(balloon: DialogueBalloon) -> bool:
	return (not balloon.is_on_left() and balloon.dialogue_line != null
			and balloon.dialogue_line.text.begins_with("And her reply"))


func _frames(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second) + SLACK_FRAMES
