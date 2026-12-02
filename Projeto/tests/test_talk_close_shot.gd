# Checks the close shot of Asmodeus's first meeting with the man. TalkShot alone: figures taller than the room
# at the shot's zoom have their heads on the room's top, under the answers' wheel, and their feet past its
# bottom, where the bottom bar cuts their legs; figures that fit still stand on the room's bottom. Then, in a
# small world with the camera's TalkFraming: Asmodeus's talk from a Close Cue, her first meeting, shows both
# whole between the bars, at the closest zoom up to her Close Zoom at which they fit there, and her answers
# wait for the camera to lean to the man, so they never show on the figures. The wait is one Lean Time at
# most, whether they come due mid-move or while the first shot holds; with Reduce Motion, here or
# the player's option, they do not wait, and answers still waiting as the camera stops framing the
# talk show then. A move that starts mid-move, to the man as the answers come due or back to him
# as the talk ends, starts at the camera's speed: the figures' speed on the screen never jumps
# from one frame to the next, and the camera goes on the way it went only as far as its own
# braking curve takes it, from a first lean or from one twice as fast, side to side.
# With the camera's right limit where a lean to her ends, a room's wall, a turn late
# in that lean, by the talk ending or by the answers, keeps that speed's change within the same bound
# and the camera never passes the limit, not even with the brake undone and the speed carried all of
# the way back. A talk from any other cue keeps the shot that fits both whole
# under the wheel, under Close Zoom, and shows its answers as they come due.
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
## The most the figures' speed on the screen may change from one frame to the next as a move starts
## mid-move, as a share of the top speed of a lean from the middle (π/2 × the lean's px / Lean Time): a
## threshold between a dead stop, all of it in one frame, and a turn from that speed, about a fifth of
## it (braking it over a Lean Time takes 4 / (Lean Time × 60) of it a frame, and the new move's start
## π × its distance / (the lean × Lean Time × 60), 0.11 from mid-lean to the man's side). It holds for a
## first lean, from the middle; a lean from side to side goes twice as fast, and a lean
## turned halfway takes it of that lean's own top speed.
const MOST_SPEED_CHANGE: float = 0.25
## How far a move started mid-move may go on the way the camera was going, as a share of a lean in px
## of the level: braking the top speed of a lean from the middle (π/2 × the lean / Lean Time) to rest
## over a Lean Time takes it at most 4/27 of Lean Time × that speed further, where the Hermite carry
## peaks. A first lean's bound; a lean from side to side goes twice as fast and twice as far.
const BRAKING_REACH: float = 2.0 * PI / 27.0
## Frames tracked before a move starts mid-move, so the speed it had counts.
const TRACKED_BEFORE: int = 3
## How many leans' way a lean from one side to the other goes, in the same Lean Time.
const SIDE_TO_SIDE_SPAN: float = 2.0
## Camera2D's own limit_right with no limit set.
const NO_LIMIT: int = 10000000
## How far into a lean to her a late turn is asked, where the view came hardest on a limit at that
## lean's end with nothing braking for it, swept from 0.5 to 0.95: the talk ending a first lean, the talk
## ending a lean from side to side, and the answers due, the only turn to the man that reached it. That
## last one still brings the view onto the limit, so it checks the brake and the hold on the limit together.
const LATE_ENDING_FIRST: float = 0.8
const LATE_ENDING_SIDE_TO_SIDE: float = 0.75
const LATE_ANSWERS: float = 0.95

var _camera: GameCamera
var _framing: TalkFraming
## The figures' corners in the level, and where each showed on the screen at each tracked physics frame.
var _corners: PackedVector2Array = PackedVector2Array()
var _seen: Array[PackedVector2Array] = []
## Where a lean to her ends, as the view's right edge in px of the level; NAN until read.
var _her_lean_end: float = NAN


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
	var mid_lean: float = _framing.enter_time + _framing.hold_time + _framing.lean_time / 2.0
	results.append(await _a_move_started_mid_move_keeps_the_speed(player, _framing.enter_time / 3.0,
			"answers due on the way in", false))
	results.append(await _a_move_started_mid_move_keeps_the_speed(player, mid_lean,
			"answers due leaning to her", false))
	results.append(await _a_move_started_mid_move_keeps_the_speed(player, mid_lean,
			"the talk ending leaning to her", true))
	results.append(await _a_lean_turned_mid_way(player, true, false, "her answers due"))
	results.append(await _a_lean_turned_mid_way(player, true, true, "the talk ending"))
	results.append(await _a_lean_turned_mid_way(player, false, true, "the talk ending"))
	results.append(await _a_late_turn_at_her_limit(player, false, true, LATE_ENDING_FIRST,
			"the talk ending"))
	results.append(await _a_late_turn_at_her_limit(player, true, true, LATE_ENDING_SIDE_TO_SIDE,
			"the talk ending"))
	results.append(await _a_late_turn_at_her_limit(player, true, false, LATE_ANSWERS, "her answers due"))
	results.append(await _a_carry_past_her_limit_is_held_inside_it(player))
	results.append(await _with_reduce_motion_her_answers_show_at_once(player))
	results.append(await _with_the_reduce_motion_option_her_answers_show_at_once(player))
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
## it goes on towards her only as far as braking the lean's speed takes it (Braking Reach), never on to
## the end of the lean as a turn after it would; on its way in it may go further, since the shot that
## leans to the man is still further on.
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
	var zoom_at_due: float = 1.0
	var swing: float = 0.0
	var frames: int = 0
	var last: int = _frames(_framing.enter_time + _framing.hold_time + _framing.lean_time) * 4
	while frames < last and shown_at < 0:
		await physics_frame
		frames += 1
		if due_at < 0 and balloon.is_at_a_choice() and balloon.is_mans_turn():
			due_at = frames
			x_at_due = _camera.global_position.x
			zoom_at_due = _camera.zoom.x
		elif due_at > 0:
			swing = maxf(swing, (_camera.global_position.x - x_at_due) * towards_her)
		if wheel.visible:
			shown_at = frames
	var wait: int = shown_at - due_at
	await _end_talk(asmodeus)
	var reach: float = BRAKING_REACH * _framing.lean_share * SCREEN.x / zoom_at_due
	var no_swing: bool = not away_from_her or swing <= reach
	return report(due_at > 0 and moving_at_due == moving and shown_at > 0 and wait <= _frames(_framing.lean_time)
			and no_swing, ("Answers due %s (the camera moving %s, %s): due at frame %d, shown %d frames later"
			+ " (at most %d); on towards her by %.1f px%s") % [moment, moving_at_due, moving, due_at, wait,
			_frames(_framing.lean_time), swing, " (at most %.1f)" % reach if away_from_her else ""])


## After seconds of her talk, with the camera mid-move, a new move starts: to the man as her answers
## come due, or, with ends, back to him as the talk ends. From a few frames before it to its end, the
## speed of the figures' corners on the screen, the camera's pan and zoom as the eye sees them, never
## changes from one frame to the next by more than Most Speed Change of a lean's top speed.
func _a_move_started_mid_move_keeps_the_speed(player: Player, seconds: float, moment: String,
		ends: bool) -> bool:
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	await wait_frames(ceili(seconds * Engine.physics_ticks_per_second))
	var towards_her: float = signf(asmodeus.global_position.x - player.global_position.x)
	_track(TalkFraming.drawn_rect(player.get_node(^"Sprite") as Node2D).merge(
			TalkFraming.drawn_rect(asmodeus.get_figure())))
	await wait_frames(TRACKED_BEFORE)
	# Whether the new move started mid-move: the way back ran, or the lean to the man began at once.
	var mid_move: bool = _framing.get(&"_moving")
	if ends:
		balloon.queue_free()
		await physics_frame
		var returned: int = 0
		while _framing.is_returning() and returned < _frames(_framing.return_time):
			await physics_frame
			returned += 1
		mid_move = mid_move and returned > 0
	else:
		await _skip_to_the_answers_typed(balloon)
		await wait_frames(2)
		mid_move = mid_move and _framing.get(&"_moving") and _framing.get(&"_lean_side") == -towards_her
		await wait_frames(_frames(_framing.lean_time))
	physics_frame.disconnect(_record)
	var change: float = _largest_speed_change()
	await _end_talk(asmodeus)
	var top: float = PI / 2.0 * _framing.lean_share * SCREEN.x / _framing.lean_time \
			/ Engine.physics_ticks_per_second
	return report(mid_move and change <= MOST_SPEED_CHANGE * top, ("A move started mid-move, %s (%s):"
			+ " the figures' speed on the screen changed by up to %.2f px a frame in one frame (at most"
			+ " %.2f)") % [moment, mid_move, change, MOST_SPEED_CHANGE * top])


## Halfway through a lean to her, where it goes fastest, the worst case for both bounds:
## from the middle or, with side_to_side, from the man's side after his line. A new move
## turns the camera: to the man as her answers come due or, with ends, home to him as the
## talk ends. The bounds are a first lean's, scaled to the lean turned and to the new move:
## a lean from side to side goes twice as far in the same Lean Time, so twice as fast, and
## the way back carries the speed over Return Time. From a few frames before the turn to
## the new move's end, the figures' speed on the screen changes from one frame to the next
## by at most Most Speed Change of the turned lean's top speed. The camera goes on towards
## her, past where it was at the turn, at most the peak of the carry at that top speed over
## the new move's time (Braking Reach of that lean, by the new move's time over Lean Time),
## in px of the level: a guard against a speed or a time gone wrong, not a bound on comfort.
## Held to a first lean's 1.80 px a frame, braking a lean from side to side takes at least
## about 25 px of the level at 60 frames a second, past a first lean's Braking Reach: so the
## bounds scale.
func _a_lean_turned_mid_way(player: Player, side_to_side: bool, ends: bool, moment: String) -> bool:
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	var towards_her: float = signf(asmodeus.global_position.x - player.global_position.x)
	var to_a_lean: int = _frames(_framing.hold_time + _framing.lean_time)
	# Leaning counts only past his lean, where there is one.
	var to_him: bool = true
	await wait_frames(_frames(_framing.enter_time))
	if side_to_side:
		# Her first line leans the camera to her; his line to him, where it holds Min Side Time; her
		# next line leans it back, from his side to hers.
		await wait_frames(to_a_lean)
		balloon.next(balloon.dialogue_line.next_id)
		to_him = await wait_until(_leaning_to.bind(-towards_her), to_a_lean)
		await wait_frames(_frames(_framing.lean_time + _framing.min_side_time))
		balloon.next(balloon.dialogue_line.next_id)
	var leaning: bool = await wait_until(_leaning_to.bind(towards_her), to_a_lean) and to_him
	var half: int = roundi(_framing.lean_time / 2.0 * Engine.physics_ticks_per_second)
	# Less the frame the turn takes: the answers turn the camera on the next one, the talk's
	# end on it.
	await wait_frames(maxi(0, half - TRACKED_BEFORE - 1))
	_track(TalkFraming.drawn_rect(player.get_node(^"Sprite") as Node2D).merge(
			TalkFraming.drawn_rect(asmodeus.get_figure())))
	await wait_frames(TRACKED_BEFORE)
	# How far into the lean the turn is asked; the talk's end turns it one step later.
	var done: float = float(_framing.get(&"_time")) / _framing.lean_time
	var speed: float = absf((_framing.get(&"_velocity") as Vector2).x) * _camera.zoom.x \
			/ Engine.physics_ticks_per_second
	var zoom: float = _camera.zoom.x
	var move_time: float = _framing.return_time if ends else _framing.lean_time
	var turned: bool = false
	if ends:
		balloon.queue_free()
		turned = await wait_until(_framing.is_returning, SLACK_FRAMES)
	else:
		await _skip_to_the_answers_typed(balloon)
		turned = balloon.are_answers_due()
	# Where the camera was as the new move started from it, before the move's first step.
	var x_at_turn: float = _camera.global_position.x
	var on_towards_her: float = 0.0
	for _frame: int in _frames(move_time):
		await physics_frame
		on_towards_her = maxf(on_towards_her, (_camera.global_position.x - x_at_turn) * towards_her)
	if not ends:
		turned = turned and _framing.get(&"_lean_side") == -towards_her
	physics_frame.disconnect(_record)
	var change: float = _largest_speed_change()
	await _end_talk(asmodeus)
	var span: float = SIDE_TO_SIDE_SPAN if side_to_side else 1.0
	var top: float = span * PI / 2.0 * _framing.lean_share * SCREEN.x / _framing.lean_time \
			/ Engine.physics_ticks_per_second
	var reach: float = BRAKING_REACH * span * _framing.lean_share * SCREEN.x / zoom \
			* move_time / _framing.lean_time
	return report(leaning and turned and change <= MOST_SPEED_CHANGE * top
			and on_towards_her <= reach, ("A lean to her %s, turned at %.2f of it by %s"
			+ " (leaning %s, turned %s): going %.2f px a frame on the screen; the figures' speed"
			+ " changed by up to %.2f px a frame in one frame (at most %.2f); on towards her by"
			+ " %.1f px of the level (at most %.1f)") % [
			"from his side" if side_to_side else "from the middle", done, moment, leaning,
			turned, speed, change, MOST_SPEED_CHANGE * top, on_towards_her, reach])


## Whether the camera is on its way to a lean to side.
func _leaning_to(side: float) -> bool:
	return bool(_framing.get(&"_moving")) and float(_framing.get(&"_lean_side")) == side


## A lean to her turned late, by turn_at of it, with the camera's right limit where that lean ends, as
## a room's wall on her side would be: the new move carries the speed the camera had toward the limit,
## and the view must slow to rest inside it, not stop dead on it. From the middle or, with side_to_side,
## from the man's side; turned to the man as her answers come due or, with ends, home to him as the talk
## ends, where home is held against the limit. From a few frames before the turn to the new move's end,
## the figures' speed on the screen, read from the view, changes from one frame to the next by at most
## Most Speed Change of the turned lean's top speed, as with no limit, and the camera never goes past the
## limit, where Camera2D would show it still.
func _a_late_turn_at_her_limit(player: Player, side_to_side: bool, ends: bool, turn_at: float,
		moment: String) -> bool:
	var inside: bool = await _wall_where_her_lean_ends(player)
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	var towards_her: float = signf(asmodeus.global_position.x - player.global_position.x)
	var leaning: bool = await _lean_to_her(balloon, towards_her, side_to_side)
	var into: int = roundi(_framing.lean_time * turn_at * Engine.physics_ticks_per_second)
	await wait_frames(maxi(0, into - TRACKED_BEFORE - 1))
	_track(TalkFraming.drawn_rect(player.get_node(^"Sprite") as Node2D).merge(
			TalkFraming.drawn_rect(asmodeus.get_figure())))
	await wait_frames(TRACKED_BEFORE)
	var done: float = float(_framing.get(&"_time")) / _framing.lean_time
	var speed: float = absf((_framing.get(&"_velocity") as Vector2).x) * _camera.zoom.x \
			/ Engine.physics_ticks_per_second
	var move_time: float = _framing.return_time if ends else _framing.lean_time
	var turned: bool = false
	if ends:
		balloon.queue_free()
		turned = await wait_until(_framing.is_returning, SLACK_FRAMES)
	else:
		await _skip_to_the_answers_typed(balloon)
		turned = balloon.are_answers_due()
	# Frames drawn with the view at the limit, and the most the camera's own right edge went past it,
	# in px of the screen: what the view could not show.
	var at_limit: int = 0
	var past: float = 0.0
	for _frame: int in _frames(move_time):
		await physics_frame
		past = maxf(past, _past_the_right_limit())
		if _drawn_right_edge() >= _camera.limit_right - TOLERANCE:
			at_limit += 1
	if not ends:
		turned = turned and _framing.get(&"_lean_side") == -towards_her
	physics_frame.disconnect(_record)
	var change: float = _largest_speed_change()
	var limit: int = _camera.limit_right
	await _end_talk(asmodeus)
	await _open_the_wall()
	var span: float = SIDE_TO_SIDE_SPAN if side_to_side else 1.0
	var top: float = span * PI / 2.0 * _framing.lean_share * SCREEN.x / _framing.lean_time \
			/ Engine.physics_ticks_per_second
	return report(inside and towards_her > 0.0 and leaning and turned
			and change <= MOST_SPEED_CHANGE * top and past <= TOLERANCE,
			("A lean to her %s, turned at %.2f of it by %s, her limit at x %d (inside it %s, leaning %s,"
			+ " turned %s): going %.2f px a frame on the screen; the figures' speed changed by up to %.2f px"
			+ " a frame in one frame (at most %.2f); the camera past the limit by up to %.2f px of the screen"
			+ " (none), the view at the limit on %d frames") % [
			"from his side" if side_to_side else "from the middle", done, moment, limit, inside,
			leaning, turned, speed, change, MOST_SPEED_CHANGE * top, past, at_limit])


## The hold under the brake: a carry worked out on a move's first step can still meet a limit it did not
## foresee, as when the man walks on during the way back and home moves. Forced to carry all of the way
## back's time, the speed of a first lean to her, turned by the talk ending at Late Ending First of it,
## takes the camera into her limit where that lean ends: the view rests on the limit for some frames,
## and the camera never goes past it.
func _a_carry_past_her_limit_is_held_inside_it(player: Player) -> bool:
	var inside: bool = await _wall_where_her_lean_ends(player)
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	var towards_her: float = signf(asmodeus.global_position.x - player.global_position.x)
	var leaning: bool = await _lean_to_her(balloon, towards_her, false)
	await wait_frames(roundi(_framing.lean_time * LATE_ENDING_FIRST * Engine.physics_ticks_per_second))
	balloon.queue_free()
	var returning: bool = await wait_until(_framing.is_returning, SLACK_FRAMES)
	# Past the way back's first step, which worked out its carry.
	await physics_frame
	var braked: float = (_framing.get(&"_carry_time") as Vector2).x
	_framing.set(&"_carry_time", Vector2(_framing.return_time, _framing.return_time))
	var at_limit: int = 0
	var past: float = 0.0
	for _frame: int in _frames(_framing.return_time):
		await physics_frame
		past = maxf(past, _past_the_right_limit())
		if _drawn_right_edge() >= _camera.limit_right - TOLERANCE:
			at_limit += 1
	var limit: int = _camera.limit_right
	await _end_talk(asmodeus)
	await _open_the_wall()
	return report(inside and towards_her > 0.0 and leaning and returning and braked < _framing.return_time
			and at_limit > 0 and past <= TOLERANCE,
			("A first lean to her turned by the talk ending, her limit at x %d (inside it %s, leaning %s,"
			+ " returning %s): the carry braked to %.3f s, then forced to %.2f s; the view at the limit on"
			+ " %d frames (some), the camera past it by up to %.2f px of the screen (none)") % [limit, inside,
			leaning, returning, braked, _framing.return_time, at_limit, past])


## Puts the camera's right limit on the px where a lean to her ends, as a room's wall on her side would
## be, the others left at Godot's 10 million px, and waits for the camera to be inside it.
## Whether it got there.
func _wall_where_her_lean_ends(player: Player) -> bool:
	var edge: float = await _where_her_lean_ends(player)
	_camera.limit_right = floori(edge)
	# The camera eases in to a limit set where it already was past it, as no level's own limit is.
	return await wait_until(_inside_the_right_limit)


## Takes the room's wall away and waits for the camera to settle on the man again.
func _open_the_wall() -> void:
	_camera.limit_right = NO_LIMIT
	await wait_frames(_frames(_framing.return_time))


## How far the camera's own right edge is past its right limit, in px of the screen: 0 or less inside it.
func _past_the_right_limit() -> float:
	var right_edge: float = _camera.global_position.x + SCREEN.x / (2.0 * _camera.zoom.x)
	return (right_edge - _camera.limit_right) * _camera.zoom.x


## Whether the camera is inside its right limit, or on it to float precision.
func _inside_the_right_limit() -> bool:
	return _past_the_right_limit() <= TOLERANCE


## Starts her first meeting's talk in balloon and waits for the camera to start a lean to her, the
## first from the middle or, with side_to_side, one from the man's side after his line. Whether it did.
func _lean_to_her(balloon: DialogueBalloon, towards_her: float, side_to_side: bool) -> bool:
	var to_a_lean: int = _frames(_framing.hold_time + _framing.lean_time)
	# Leaning counts only past his lean, where there is one.
	var to_him: bool = true
	await wait_frames(_frames(_framing.enter_time))
	if side_to_side:
		await wait_frames(to_a_lean)
		balloon.next(balloon.dialogue_line.next_id)
		to_him = await wait_until(_leaning_to.bind(-towards_her), to_a_lean)
		await wait_frames(_frames(_framing.lean_time + _framing.min_side_time))
		balloon.next(balloon.dialogue_line.next_id)
	return await wait_until(_leaning_to.bind(towards_her), to_a_lean) and to_him


## Where a lean to her ends, as the view's right edge in px of the level: read once, with no limit,
## at the end of a whole first lean.
func _where_her_lean_ends(player: Player) -> float:
	if not is_nan(_her_lean_end):
		return _her_lean_end
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	await _lean_to_her(balloon, signf(asmodeus.global_position.x - player.global_position.x), false)
	await wait_frames(_frames(_framing.lean_time))
	_her_lean_end = _drawn_right_edge()
	await _end_talk(asmodeus)
	return _her_lean_end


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


## The player's Reduce motion option (autoload Settings), with Reduce Motion here off, does the
## same: in her first meeting the answers show on the frame they come due. The option goes back to
## its default.
func _with_the_reduce_motion_option_her_answers_show_at_once(player: Player) -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Reduce motion option, her answers: the autoload Settings is missing")
	settings.set_reduce_motion(true)
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var frames: int = await _frames_from_due_to_shown(_balloon_of(asmodeus))
	await _end_talk(asmodeus)
	settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	return report(frames == 0, ("With the Reduce motion option, her first answers: shown %d frames"
			+ " after they came due (0; -1 is never)") % frames)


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


## Starts keeping, each physics frame, where figures' corners show on the screen.
func _track(figures: Rect2) -> void:
	_corners = PackedVector2Array([figures.position, Vector2(figures.end.x, figures.position.y),
			Vector2(figures.position.x, figures.end.y), figures.end])
	_seen.clear()
	physics_frame.connect(_record)


## Where each tracked corner showed on the screen at the last frame drawn: through the root's canvas
## transform, which Camera2D sets from its position and zoom inside its limits, so the view's centre
## and zoom from one same frame. Read as a physics frame starts, it is the last frame's camera.
func _record() -> void:
	var seen: PackedVector2Array = PackedVector2Array()
	var drawn: Transform2D = root.get_canvas_transform()
	for corner: Vector2 in _corners:
		seen.append(drawn * corner)
	_seen.append(seen)


## The right edge of the last frame drawn, in px of the level.
func _drawn_right_edge() -> float:
	return (root.get_canvas_transform().affine_inverse() * Vector2(SCREEN.x, 0.0)).x


## The largest change, from one tracked frame to the next, of a corner's speed on the screen, in px a frame.
func _largest_speed_change() -> float:
	var largest: float = 0.0
	for frame: int in range(2, _seen.size()):
		for corner: int in _corners.size():
			var speed: Vector2 = _seen[frame][corner] - _seen[frame - 1][corner]
			var before: Vector2 = _seen[frame - 1][corner] - _seen[frame - 2][corner]
			largest = maxf(largest, speed.distance_to(before))
	return largest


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
