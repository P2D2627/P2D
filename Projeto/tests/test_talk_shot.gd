# Checks that Asmodeus's talks keep one shot, and that the camera's moves turn smoothly.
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
## The most the figures' speed on the screen may change from one frame to the next as a move.
const MOST_SPEED_CHANGE: float = 0.25
## How far a move started mid-move may go on the way the camera was going.
const BRAKING_REACH: float = 2.0 * PI / 27.0
## Frames tracked before a move starts mid-move, so the speed it had counts.
const TRACKED_BEFORE: int = 3
## How many leans' way a lean from one side to the other goes, in the same Lean Time.
const SIDE_TO_SIDE_SPAN: float = 2.0
## Camera2D's own limit_right with no limit set.
const NO_LIMIT: int = 10000000
## How far into a lean to her a late turn is asked.
const LATE_ENDING_FIRST: float = 0.8
## How far into a lean to her the carry case ends the talk: late, so little room is left.
const LATE_CARRY: float = 0.95
const LATE_ENDING_SIDE_TO_SIDE: float = 0.75
const LARGER_TEXT_SIZES: Array[float] = [1.25, 1.4]
## Frames after an answer in which the zoom must stay.
const AFTER_THE_ANSWER: int = 90

var _camera: GameCamera
var _framing: TalkFraming
## The figures' corners in the level.
var _corners: PackedVector2Array = PackedVector2Array()
var _seen: Array[PackedVector2Array] = []
## Where a lean to her ends, as the view's right edge in px of the level; NAN until read.
var _her_lean_end: float = NAN

func _initialize() -> void:
	# Without a window the root is 64 x 64 px and the Keep Width aspect makes it 1920 x 1920.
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
	for cue: String in [FIRST_CUE, OTHER_CUE]:
		results.append(await _her_talk_fits_both_whole(player, cue))
		results.append(await _her_answers_show_at_once(player, cue))
	results.append(await _the_zoom_stays_through_her_answers(player))
	results.append(await _the_talk_ending_mid_lean_keeps_the_speed(player))
	for side_to_side: bool in [true, false]:
		results.append(await _a_lean_turned_mid_way(player, side_to_side))
	results.append(await _a_late_turn_at_her_limit(player, false, LATE_ENDING_FIRST))
	results.append(await _a_late_turn_at_her_limit(player, true, LATE_ENDING_SIDE_TO_SIDE))
	results.append(await _a_carry_past_her_limit_is_held_inside_it(player))
	for size: float in LARGER_TEXT_SIZES:
		results.append(await _her_talks_with_larger_text(player, size))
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

## The talk ends with the camera leaning to her: the way back starts at the speed it had.
func _the_talk_ending_mid_lean_keeps_the_speed(player: Player) -> bool:
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	await wait_frames(ceili((_framing.enter_time + _framing.hold_time + _framing.lean_time / 2.0)
			* Engine.physics_ticks_per_second))
	_track(TalkFraming.drawn_rect(player.get_node(^"Sprite") as Node2D).merge(
			TalkFraming.drawn_rect(asmodeus.get_figure())))
	await wait_frames(TRACKED_BEFORE)
	var mid_move: bool = _framing.get(&"_moving")
	balloon.queue_free()
	await physics_frame
	var returned: int = 0
	while _framing.is_returning() and returned < _frames(_framing.return_time):
		await physics_frame
		returned += 1
	mid_move = mid_move and returned > 0
	physics_frame.disconnect(_record)
	var change: float = _largest_speed_change()
	await _end_talk(asmodeus)
	var top: float = PI / 2.0 * _framing.lean_share * SCREEN.x / _framing.lean_time \
			/ Engine.physics_ticks_per_second
	return report(mid_move and change <= MOST_SPEED_CHANGE * top * _squeeze(), ("The talk ending mid-lean (%s): the figures' speed"
			+ " on the screen changed by up to %.2f px a frame in one frame (at most %.2f)")
			% [mid_move, change, MOST_SPEED_CHANGE * top * _squeeze()])


## Halfway through a lean to her, where it goes fastest, the worst case for both bounds.
func _a_lean_turned_mid_way(player: Player, side_to_side: bool) -> bool:
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	var towards_her: float = signf(asmodeus.global_position.x - player.global_position.x)
	var to_a_lean: int = _frames(_framing.hold_time + _framing.lean_time)
	# Leaning counts only past his lean, where there is one.
	var to_him: bool = true
	await wait_frames(_frames(_framing.enter_time))
	if side_to_side:
		# Her first line leans the camera to her; his line to him, where it holds Min Side Time.
		await wait_frames(to_a_lean)
		balloon.next(balloon.dialogue_line.next_id)
		to_him = await wait_until(_leaning_to.bind(-towards_her), to_a_lean)
		await wait_frames(_frames(_framing.lean_time + _framing.min_side_time))
		balloon.next(balloon.dialogue_line.next_id)
	var leaning: bool = await wait_until(_leaning_to.bind(towards_her), to_a_lean) and to_him
	var half: int = roundi(_framing.lean_time / 2.0 * Engine.physics_ticks_per_second)
	# Less the frame the turn takes: the answers turn the camera on the next one.
	await wait_frames(maxi(0, half - TRACKED_BEFORE - 1))
	_track(TalkFraming.drawn_rect(player.get_node(^"Sprite") as Node2D).merge(
			TalkFraming.drawn_rect(asmodeus.get_figure())))
	await wait_frames(TRACKED_BEFORE)
	# How far into the lean the turn is asked; the talk's end turns it one step later.
	var done: float = float(_framing.get(&"_time")) / _framing.lean_time
	var speed: float = absf((_framing.get(&"_velocity") as Vector2).x) * _camera.zoom.x \
			/ Engine.physics_ticks_per_second
	var zoom: float = _camera.zoom.x
	var move_time: float = _framing.return_time
	balloon.queue_free()
	var turned: bool = await wait_until(_framing.is_returning, SLACK_FRAMES)
	# Where the camera was as the new move started from it, before the move's first step.
	var x_at_turn: float = _camera.global_position.x
	var on_towards_her: float = 0.0
	for _frame: int in _frames(move_time):
		await physics_frame
		on_towards_her = maxf(on_towards_her, (_camera.global_position.x - x_at_turn) * towards_her)
	physics_frame.disconnect(_record)
	var change: float = _largest_speed_change()
	await _end_talk(asmodeus)
	var span: float = SIDE_TO_SIDE_SPAN if side_to_side else 1.0
	var top: float = span * PI / 2.0 * _framing.lean_share * SCREEN.x / _framing.lean_time \
			/ Engine.physics_ticks_per_second
	var reach: float = BRAKING_REACH * span * _framing.lean_share * SCREEN.x / zoom \
			* move_time / _framing.lean_time
	return report(leaning and turned and change <= MOST_SPEED_CHANGE * top * _squeeze()
			and on_towards_her <= reach, ("A lean to her %s, turned at %.2f of it by the talk ending"
			+ " (leaning %s, turned %s): going %.2f px a frame on the screen; the figures' speed"
			+ " changed by up to %.2f px a frame in one frame (at most %.2f); on towards her by"
			+ " %.1f px of the level (at most %.1f)") % [
			"from his side" if side_to_side else "from the middle", done, leaning,
			turned, speed, change, MOST_SPEED_CHANGE * top * _squeeze(), on_towards_her, reach])

## How much sharper the way back may turn than a lean: its time is shorter, and acceleration goes as 1 / time squared.
func _squeeze() -> float:
	return maxf(1.0, pow(_framing.lean_time / _framing.return_time, 2.0))


## Whether the camera is on its way to a lean to side.
func _leaning_to(side: float) -> bool:
	return bool(_framing.get(&"_moving")) and float(_framing.get(&"_lean_side")) == side

## A lean to her turned late, by turn_at of it, with the camera's right limit where that lean ends.
func _a_late_turn_at_her_limit(player: Player, side_to_side: bool, turn_at: float) -> bool:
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
	var move_time: float = _framing.return_time
	balloon.queue_free()
	var turned: bool = await wait_until(_framing.is_returning, SLACK_FRAMES)
	# Frames drawn with the view at the limit.
	var at_limit: int = 0
	var past: float = 0.0
	for _frame: int in _frames(move_time):
		await physics_frame
		past = maxf(past, _past_the_right_limit())
		if _drawn_right_edge() >= _camera.limit_right - TOLERANCE:
			at_limit += 1
	physics_frame.disconnect(_record)
	var change: float = _largest_speed_change()
	var limit: int = _camera.limit_right
	await _end_talk(asmodeus)
	await _open_the_wall()
	var span: float = SIDE_TO_SIDE_SPAN if side_to_side else 1.0
	var top: float = span * PI / 2.0 * _framing.lean_share * SCREEN.x / _framing.lean_time \
			/ Engine.physics_ticks_per_second
	return report(inside and towards_her > 0.0 and leaning and turned
			and change <= MOST_SPEED_CHANGE * top * _squeeze() and past <= TOLERANCE,
			("A lean to her %s, turned at %.2f of it by the talk ending, her limit at x %d (inside it %s, leaning %s,"
			+ " turned %s): going %.2f px a frame on the screen; the figures' speed changed by up to %.2f px"
			+ " a frame in one frame (at most %.2f); the camera past the limit by up to %.2f px of the screen"
			+ " (none), the view at the limit on %d frames") % [
			"from his side" if side_to_side else "from the middle", done, limit, inside,
			leaning, turned, speed, change, MOST_SPEED_CHANGE * top * _squeeze(), past, at_limit])

## The hold under the brake: a carry worked out on a move's first step can still meet a limit it.
func _a_carry_past_her_limit_is_held_inside_it(player: Player) -> bool:
	var inside: bool = await _wall_where_her_lean_ends(player)
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	var towards_her: float = signf(asmodeus.global_position.x - player.global_position.x)
	var leaning: bool = await _lean_to_her(balloon, towards_her, false)
	await wait_frames(roundi(_framing.lean_time * LATE_CARRY * Engine.physics_ticks_per_second))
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

## Puts the camera's right limit on the px where a lean to her ends.
func _wall_where_her_lean_ends(player: Player) -> bool:
	var edge: float = await _where_her_lean_ends(player)
	_camera.limit_right = floori(edge)
	# The camera eases in to a limit set where it already was past it, as no level's own limit is.
	return await wait_until(_inside_the_right_limit)

## Takes the room's wall away and waits for the camera to settle on the man again.
func _open_the_wall() -> void:
	_camera.limit_right = NO_LIMIT
	await wait_frames(_frames(_framing.return_time))

## How far the camera's own right edge is past its right limit, in px of the screen.
func _past_the_right_limit() -> float:
	var right_edge: float = _camera.global_position.x + SCREEN.x / (2.0 * _camera.zoom.x)
	return (right_edge - _camera.limit_right) * _camera.zoom.x

## Whether the camera is inside its right limit, or on it to float precision.
func _inside_the_right_limit() -> bool:
	return _past_the_right_limit() <= TOLERANCE

## Starts her first meeting's talk in balloon and waits for the camera to start a lean to her.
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

## Where a lean to her ends, as the view's right edge in px of the level: read once, with no limit.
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

## Every cue shows the shot that fits both whole, their feet on the room's bottom: she never comes closer.
func _her_talk_fits_both_whole(player: Player, cue: String) -> bool:
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(cue)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	await wait_frames(_frames(_framing.enter_time))
	var zoom: float = _camera.zoom.x
	var top: float = balloon.get_answers_rect().end.y + _framing.head_gap
	var bottom: float = SCREEN.y * (1.0 - _framing.bar_share) - _framing.feet_gap
	var figures: Rect2 = _on_screen(player.get_node(^"Sprite") as Node2D).merge(_on_screen(asmodeus.get_figure()))
	await _end_talk(asmodeus)
	return report(zoom < _framing.max_zoom - TOLERANCE and figures.position.y >= top - SCREEN_TOLERANCE
			and absf(figures.end.y - bottom) <= SCREEN_TOLERANCE,
			("%s: zoom %.3f (under %.2f); the heads at y %.1f (from %.1f), the feet at y %.1f (%.1f)")
			% [cue, zoom, _framing.max_zoom, figures.position.y, top, figures.end.y, bottom])


## The answers show on the frame they come due, in every cue.
func _her_answers_show_at_once(player: Player, cue: String) -> bool:
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(cue)
	var frames: int = await _frames_from_due_to_shown(_balloon_of(asmodeus))
	await _end_talk(asmodeus)
	return report(frames == 0, "%s: the answers shown %d frames after they came due (0; -1 is never)"
			% [cue, frames])


## The zoom never moves because of the answers, nor after one is picked.
func _the_zoom_stays_through_her_answers(player: Player) -> bool:
	var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
	asmodeus.talk(FIRST_CUE)
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	await wait_frames(_frames(_framing.enter_time + _framing.hold_time + _framing.lean_time))
	var before: float = _camera.zoom.x
	await _skip_to_the_answers_typed(balloon)
	var shown: bool = await wait_until(func() -> bool: return wheel.visible, _frames(_framing.lean_time) * 2)
	var most: float = 0.0
	if shown:
		wheel.response_selected.emit(balloon.dialogue_line.responses[0])
		for frame: int in AFTER_THE_ANSWER:
			await physics_frame
			most = maxf(most, absf(_camera.zoom.x - before))
	await _end_talk(asmodeus)
	return report(shown and most < TOLERANCE, ("Her first answers: shown %s, the zoom %.3f before them, moved by up"
			+ " to %.4f until %d frames after the pick (at most %.2f)") % [shown, before, most,
			AFTER_THE_ANSWER, TOLERANCE])


func _her_talks_with_larger_text(player: Player, size: float) -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Her talk at text size %.2f: the autoload Settings is missing" % size)
	var zooms: Array[float] = []
	var shots: Array[Rect2] = []
	var wheel_ends: Array[float] = []
	for text_size: float in [GameSettings.DEFAULT_TEXT_SIZE, size]:
		settings.set_text_size(text_size)
		var asmodeus: Asmodeus = _add_asmodeus(player, player.global_position.x + ASMODEUS_AT)
		asmodeus.talk(FIRST_CUE)
		var balloon: DialogueBalloon = _balloon_of(asmodeus)
		await wait_frames(_frames(_framing.enter_time))
		zooms.append(_camera.zoom.x)
		shots.append(_on_screen(player.get_node(^"Sprite") as Node2D).merge(_on_screen(asmodeus.get_figure())))
		wheel_ends.append(balloon.get_answers_rect().end.y)
		await _end_talk(asmodeus)
	settings.set_text_size(GameSettings.DEFAULT_TEXT_SIZE)
	return report(absf(zooms[1] - zooms[0]) < TOLERANCE
			and absf(shots[1].position.y - shots[0].position.y) <= SCREEN_TOLERANCE
			and absf(shots[1].end.y - shots[0].end.y) <= SCREEN_TOLERANCE,
			("Her talk at text size %.2f: zoom %.3f (%.3f at 1.00); the heads at y %.1f (%.1f at 1.00), the feet"
			+ " at y %.1f (%.1f at 1.00); the wheel to y %.1f (%.1f at 1.00)") % [size, zooms[1], zooms[0],
			shots[1].position.y, shots[0].position.y, shots[1].end.y, shots[0].end.y, wheel_ends[1], wheel_ends[0]])


## To the line with the answers, typed at once, as a second tap would: they come due now.
func _skip_to_the_answers_typed(balloon: DialogueBalloon) -> void:
	balloon.skip_to_the_next_choice()
	var label: DialogueLabel = balloon.get_node(^"%DialogueLabel") as DialogueLabel
	var typing_waited: int = 0
	while not (balloon.is_at_a_choice() and label.is_typing) and typing_waited < SLACK_FRAMES:
		await process_frame
		typing_waited += 1
	label.skip_typing()

## Skips to balloon's next answers and counts the physics frames from their coming due to their showing.
func _frames_from_due_to_shown(balloon: DialogueBalloon) -> int:
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	await _skip_to_the_answers_typed(balloon)
	var due_at: int = -1
	var frames: int = 0
	while frames <= _frames(_framing.lean_time) * 2:
		if due_at < 0 and (balloon.is_at_a_choice() or wheel.visible):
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

## Where each tracked corner showed on the screen at the last frame drawn.
func _record() -> void:
	var seen: PackedVector2Array = PackedVector2Array()
	var drawn: Transform2D = root.get_canvas_transform()
	for corner: Vector2 in _corners:
		seen.append(drawn * corner)
	_seen.append(seen)

## The right edge of the last frame drawn, in px of the level.
func _drawn_right_edge() -> float:
	return (root.get_canvas_transform().affine_inverse() * Vector2(SCREEN.x, 0.0)).x

## The largest change, from one tracked frame to the next, of a corner's speed on the screen.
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
