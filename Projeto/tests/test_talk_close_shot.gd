# Checks the close shot of Asmodeus's first meeting with the man. TalkShot alone: figures taller than the room
# at the shot's zoom have their heads on the room's top, under the answers' wheel, and their feet past its
# bottom, where the bottom bar cuts their legs; figures that fit still stand on the room's bottom. Then, in a
# small world with the camera's TalkFraming: Asmodeus's talk from a Close Cue, her first meeting, shows both
# whole between the bars, at the closest zoom up to her Close Zoom at which they fit there, and her answers
# wait for the camera to lean to the man, so they never show on the figures. The wait is one Lean Time at
# most, whether they come due mid-move or while the first shot holds; with Reduce Motion they do not wait,
# and answers still waiting as the camera stops framing the talk show then. A talk from any other cue keeps
# the shot that fits both whole under the wheel, under Close Zoom, and shows its answers as they come due.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_talk_close_shot.gd
extends "res://tests/support/player_test.gd"

const CAMERA_SCENE: PackedScene = preload("res://scenes/others/camera/game_camera.tscn")
const ASMODEUS_SCENE: PackedScene = preload("res://scenes/characters/demon/asmodeus.tscn")
const SCREEN: Vector2 = Vector2(1920.0, 1080.0)
## A room as the talk's: under the wheel and over the bottom bar, in px of the screen.
const ROOM: Rect2 = Rect2(96.0, 705.0, 1728.0, 221.0)
## Two figures 154 px tall, as the man and Asmodeus, in the level.
const TALL_PAIR: Rect2 = Rect2(-150.0, -154.0, 300.0, 154.0)
const SHORT_PAIR: Rect2 = Rect2(-150.0, -100.0, 300.0, 100.0)
const TOLERANCE: float = 0.01
## How far a figure's edge may sit from where the shot puts it, in px of the screen.
const SCREEN_TOLERANCE: float = 1.5
## Where she stands from the man, in px: her Appear Offset.
const ASMODEUS_AT: float = 300.0
## Her first meeting, and another of her cues.
const FIRST_CUE: String = "asmodeus_offer"
const OTHER_CUE: String = "asmodeus_deaths"
## Physics frames past a move's time before the shot is read.
const SLACK_FRAMES: int = 6

var _camera: GameCamera
var _framing: TalkFraming


func _initialize() -> void:
	# Without a window the root is 64 x 64 px and the Expand aspect makes it 1920 x 1920: set the screen first.
	await process_frame
	root.size = Vector2i(SCREEN)
	await process_frame
	var results: Array[bool] = []
	results.append(_too_tall_for_the_room_the_heads_go_on_its_top())
	make_platform(-4000.0, 4000.0)
	var player: Player = await spawn_on_floor(Vector2(0.0, -2.0))
	if player == null:
		results.append(report(false, "The man never landed"))
		finish(results)
		return
	_camera = CAMERA_SCENE.instantiate() as GameCamera
	_camera.player = player
	root.add_child(_camera)
	_camera.make_current()
	_framing = _camera.get_node(^"TalkFraming") as TalkFraming
	await physics_frame
	put_a_stand_in(player)
	results.append(await _her_first_meeting_shows_both_whole_between_the_bars(player))
	results.append(await _her_answers_wait_for_room_and_never_cover_them(player))
	results.append(await _answers_due_wait_one_lean_at_most(player, _framing.enter_time / 3.0,
			"on the way in", true, false))
	results.append(await _answers_due_wait_one_lean_at_most(player,
			_framing.enter_time + _framing.hold_time / 2.0, "while the first shot holds", false, false))
	results.append(await _answers_due_wait_one_lean_at_most(player,
			_framing.enter_time + _framing.hold_time + _framing.lean_time / 2.0, "leaning to her", true, true))
	results.append(await _with_reduce_motion_her_answers_show_at_once(player))
	results.append(await _answers_waiting_as_the_talk_ends_show(player))
	results.append(await _her_other_talks_fit_both_whole(player))
	results.append(await _her_other_talks_show_the_answers_at_once(player))
	finish(results)


func _too_tall_for_the_room_the_heads_go_on_its_top() -> bool:
	var level: float = 2.0
	var tall: Vector2 = TalkShot.centre_for(TALL_PAIR, ROOM, SCREEN, level, 0.0)
	var heads: Vector2 = (Vector2(TALL_PAIR.get_center().x, TALL_PAIR.position.y) - tall) * level + SCREEN / 2.0
	var feet_y: float = (TALL_PAIR.end.y - tall.y) * level + SCREEN.y / 2.0
	var short: Vector2 = TalkShot.centre_for(SHORT_PAIR, ROOM, SCREEN, level, 0.0)
	var short_feet: Vector2 = (Vector2(SHORT_PAIR.get_center().x, SHORT_PAIR.end.y) - short) * level + SCREEN / 2.0
	return report(heads.distance_to(Vector2(ROOM.get_center().x, ROOM.position.y)) < TOLERANCE
			and feet_y > ROOM.end.y and short_feet.distance_to(Vector2(ROOM.get_center().x, ROOM.end.y)) < TOLERANCE,
			("Too tall at zoom 2: the heads at %s (%s), the feet at y %.1f, past the room's bottom %.1f; short enough,"
			+ " the feet at %s (%s)") % [heads, Vector2(ROOM.get_center().x, ROOM.position.y), feet_y, ROOM.end.y,
			short_feet, Vector2(ROOM.get_center().x, ROOM.end.y)])


## Her first meeting against the bars: the closest shot, up to her Close Zoom, that shows both whole
## between the bars, their heads at least Head Gap under the top one and their feet Feet Gap over the
## bottom one; still closer than the shot that keeps them under the wheel, as her other talks have.
func _her_first_meeting_shows_both_whole_between_the_bars(player: Player) -> bool:
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	await wait_frames(_frames(_framing.enter_time))
	var zoom: float = _camera.zoom.x
	var top: float = SCREEN.y * _framing.bar_share + _framing.head_gap
	var bottom: float = SCREEN.y * (1.0 - _framing.bar_share) - _framing.feet_gap
	var in_level: Rect2 = TalkFraming.drawn_rect(player.get_node(^"Sprite") as Node2D).merge(
			TalkFraming.drawn_rect(asmodeus.get_figure()))
	var across: float = SCREEN.x - 2.0 * _framing.side_gap
	var expected: float = minf(asmodeus.close_zoom, minf((bottom - top) / in_level.size.y,
			across / in_level.size.x))
	var under_the_wheel: float = (bottom - balloon.get_answers_rect().end.y - _framing.head_gap) / in_level.size.y
	var figures: Rect2 = _on_screen(player.get_node(^"Sprite") as Node2D).merge(_on_screen(asmodeus.get_figure()))
	await _end_talk(asmodeus)
	return report(absf(zoom - expected) < TOLERANCE and figures.position.y >= top - SCREEN_TOLERANCE
			and absf(figures.end.y - bottom) <= SCREEN_TOLERANCE and zoom > under_the_wheel + TOLERANCE,
			("Her first meeting, whole between the bars: zoom %.3f (%.3f, closer than %.3f under the wheel);"
			+ " the heads at y %.1f (from %.1f), the feet at y %.1f (%.1f)") % [zoom, expected, under_the_wheel,
			figures.position.y, top, figures.end.y, bottom])


## Her first meeting, at her first answers, once the camera has leaned to her as she talks: the answers
## wait for the camera to lean to the man, at most one lean, and on no frame from there to the lean's end
## does a figure touch an answer on show; in a close shot the heads rise beside the wheel's bottom row.
func _her_answers_wait_for_room_and_never_cover_them(player: Player) -> bool:
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	await wait_frames(_frames(_framing.enter_time + _framing.hold_time + _framing.lean_time))
	balloon.skip_to_the_next_choice()
	var due_at: int = -1
	var shown_at: int = -1
	var frames: int = 0
	var touches: Array[String] = []
	var last: int = _frames(_framing.enter_time + _framing.hold_time + _framing.lean_time) * 4
	while frames < last and (shown_at < 0 or frames <= shown_at + _frames(_framing.lean_time)):
		await physics_frame
		frames += 1
		if due_at < 0 and balloon.is_at_a_choice() and balloon.is_mans_turn():
			due_at = frames
		if not wheel.visible:
			continue
		if shown_at < 0:
			shown_at = frames
		var figures: Array[Rect2] = [_on_screen(player.get_node(^"Sprite") as Node2D),
				_on_screen(asmodeus.get_figure())]
		for slot: Control in wheel.slots:
			var answer: Rect2 = slot.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, slot.size)
			for figure: Rect2 in figures:
				if slot.is_visible_in_tree() and figure.intersects(answer) and touches.size() < 3:
					touches.append("frame %d: %s on %s" % [frames - shown_at, figure, answer])
	var wait: int = shown_at - due_at
	await _end_talk(asmodeus)
	return report(shown_at > 0 and due_at > 0 and wait <= _frames(_framing.lean_time) and touches.is_empty(),
			("Her answers: due at frame %d, shown at %d (%d frames later, at most %d); figures on an answer"
			+ " on show: %s") % [due_at, shown_at, wait, _frames(_framing.lean_time), touches])


## Answers that come due after seconds of her talk wait at most one Lean Time. While the camera moves,
## with moving, it turns to the man from where it is, without first ending the move it was on; while the
## first shot holds, it turns at once, without waiting out Hold Time. Leaning to her, with away_from_her,
## it never goes on towards her meanwhile; on its way in it may, since the shot that leans to the man is
## still further on.
func _answers_due_wait_one_lean_at_most(player: Player, seconds: float, moment: String, moving: bool,
		away_from_her: bool) -> bool:
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	var towards_her: float = signf(asmodeus.global_position.x - player.global_position.x)
	await wait_frames(ceili(seconds * Engine.physics_ticks_per_second))
	await _skip_to_the_answers_typed(balloon)
	# Read as they come due, before the physics frame that may already start the lean to the man.
	var moving_at_due: bool = _framing.get(&"_moving")
	var due_at: int = -1
	var shown_at: int = -1
	var x_at_due: float = 0.0
	var swing: float = 0.0
	var frames: int = 0
	var last: int = _frames(_framing.enter_time + _framing.hold_time + _framing.lean_time) * 4
	while frames < last and shown_at < 0:
		await physics_frame
		frames += 1
		if due_at < 0 and balloon.is_at_a_choice() and balloon.is_mans_turn():
			due_at = frames
			x_at_due = _camera.global_position.x
		elif due_at > 0:
			swing = maxf(swing, (_camera.global_position.x - x_at_due) * towards_her)
		if wheel.visible:
			shown_at = frames
	var wait: int = shown_at - due_at
	await _end_talk(asmodeus)
	var no_swing: bool = not away_from_her or swing <= SCREEN_TOLERANCE
	return report(due_at > 0 and moving_at_due == moving and shown_at > 0 and wait <= _frames(_framing.lean_time)
			and no_swing, ("Answers due %s (the camera moving %s, %s): due at frame %d, shown %d frames later"
			+ " (at most %d); on towards her by %.1f px%s") % [moment, moving_at_due, moving, due_at, wait,
			_frames(_framing.lean_time), swing, " (at most %.1f)" % SCREEN_TOLERANCE if away_from_her else ""])


## With Reduce Motion the camera stays with the man and leans to no one, so in her first meeting, a
## close shot's cue, the answers show on the frame they come due, as in any talk.
func _with_reduce_motion_her_answers_show_at_once(player: Player) -> bool:
	_framing.reduce_motion = true
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var frames: int = await _frames_from_due_to_shown(_balloon_of(asmodeus))
	await _end_talk(asmodeus)
	_framing.reduce_motion = false
	return report(frames == 0, ("With Reduce Motion, her first answers: shown %d frames after they came due"
			+ " (0; -1 is never)") % frames)


## Answers still waiting for room when the camera stops framing the talk show then, and the balloon holds
## no more back: nothing would lean for them any more.
func _answers_waiting_as_the_talk_ends_show(player: Player) -> bool:
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	await wait_frames(ceili(_framing.enter_time / 3.0 * Engine.physics_ticks_per_second))
	await _skip_to_the_answers_typed(balloon)
	var waiting: bool = balloon.are_answers_due() and not wheel.visible
	_framing.talk_finished(balloon)
	var shown: bool = wheel.visible and not balloon.are_answers_due()
	var still_held: bool = balloon.answers_wait
	await _end_talk(asmodeus)
	return report(waiting and shown and not still_held, ("Answers waiting (%s) as the camera stops framing"
			+ " the talk: shown %s, the balloon still holding answers back %s") % [waiting, shown, still_held])


## Another cue: the shot that fits both whole, under Close Zoom, their feet on the room's bottom.
func _her_other_talks_fit_both_whole(player: Player) -> bool:
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	var listed: bool = OTHER_CUE in asmodeus.close_cues
	asmodeus.talk(OTHER_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	await wait_frames(_frames(_framing.enter_time))
	var zoom: float = _camera.zoom.x
	var top: float = balloon.get_answers_rect().end.y + _framing.head_gap
	var bottom: float = SCREEN.y * (1.0 - _framing.bar_share) - _framing.feet_gap
	var figures: Rect2 = _on_screen(player.get_node(^"Sprite") as Node2D).merge(_on_screen(asmodeus.get_figure()))
	var close_zoom: float = asmodeus.close_zoom
	await _end_talk(asmodeus)
	return report(not listed and zoom < close_zoom - TOLERANCE and figures.position.y >= top - SCREEN_TOLERANCE
			and absf(figures.end.y - bottom) <= SCREEN_TOLERANCE,
			("Another talk, %s in Close Cues %s: zoom %.3f (under %.2f); the heads at y %.1f (from %.1f), the feet at"
			+ " y %.1f (%.1f)") % [OTHER_CUE, listed, zoom, close_zoom, figures.position.y, top, figures.end.y, bottom])


## Another cue, in the shot under the wheel: the answers show on the frame they come due, with no room to
## wait for.
func _her_other_talks_show_the_answers_at_once(player: Player) -> bool:
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(OTHER_CUE)
	var frames: int = await _frames_from_due_to_shown(_balloon_of(asmodeus))
	await _end_talk(asmodeus)
	return report(frames == 0, "Another talk's answers: shown %d frames after they came due (0; -1 is never)"
			% frames)


## To the line with the answers, typed at once, as a second tap would: they come due now.
func _skip_to_the_answers_typed(balloon: DialogueBalloon) -> void:
	balloon.skip_to_the_next_choice()
	var label: DialogueLabel = balloon.get_node(^"%DialogueLabel") as DialogueLabel
	var typing_waited: int = 0
	while not (balloon.is_at_a_choice() and label.is_typing) and typing_waited < SLACK_FRAMES:
		await process_frame
		typing_waited += 1
	label.skip_typing()


## Skips to balloon's next answers and counts the physics frames from their coming due to the wheel
## showing them: 0 is the same frame, -1 never within two leans.
func _frames_from_due_to_shown(balloon: DialogueBalloon) -> int:
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	await _skip_to_the_answers_typed(balloon)
	var due_at: int = -1
	var frames: int = 0
	while frames <= _frames(_framing.lean_time) * 2:
		if due_at < 0 and (balloon.are_answers_due() or wheel.visible):
			due_at = frames
		if wheel.visible:
			return frames - due_at
		await physics_frame
		frames += 1
	return -1


## figure's drawn rect on the screen, as the camera shows it now.
func _on_screen(figure: Node2D) -> Rect2:
	var rect: Rect2 = TalkFraming.drawn_rect(figure)
	var head: Vector2 = (rect.position - _camera.global_position) * _camera.zoom.x + SCREEN / 2.0
	return Rect2(head, rect.size * _camera.zoom.x)


func _add_asmodeus(player: Player, x: float) -> Asmodeus:
	var asmodeus: Asmodeus = ASMODEUS_SCENE.instantiate() as Asmodeus
	asmodeus.player = player
	asmodeus.position = Vector2(x, 0.0)
	root.add_child(asmodeus)
	return asmodeus


## Frees the balloon, waits for the bars to go and the man to be let go, and takes Asmodeus out.
func _end_talk(talker: Node) -> void:
	var balloon: DialogueBalloon = _balloon_of(talker)
	if balloon != null:
		balloon.queue_free()
	await wait_frames(_frames(_framing.bars_out_time + _framing.return_time))
	talker.queue_free()
	await wait_frames(2)


func _balloon_of(talker: Node) -> DialogueBalloon:
	for child: Node in talker.get_children():
		if child is DialogueBalloon:
			return child as DialogueBalloon
	return null


func _frames(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second) + SLACK_FRAMES
