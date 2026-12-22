extends "res://tests/support/player_test.gd"

const LABEL_SCENE: PackedScene = preload("res://addons/dialogue_manager/nodes/dialogue_label/dialogue_label.tscn")
const Typing := preload("res://scenes/screens/typing_label.gd")
const Voice := preload("res://scenes/screens/letter_voice.gd")
const Portrait := preload("res://scenes/screens/talking_portrait.gd")
const STEP: float = 0.034
const PLAIN: String = "abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyz"
const GESTURE_LINE: String = "Polite! [i](licking his lips)[/i] Out you go."
const TYPING_FRAMES: int = 900
const SETTLE_FRAMES: int = 60


class Line extends RefCounted:
	var text: String = ""
	var speeds: Dictionary = {}
	var inline_mutations: Array[Array] = []
	var extra_game_states: Array = []


class Clock extends Node:
	var now: float = 0.0

	func _process(delta: float) -> void:
		now += delta


var _clock: Clock = Clock.new()
var _label: Typing
var _shown_at: PackedFloat32Array = PackedFloat32Array()
var _voiced: String = ""


func _initialize() -> void:
	await process_frame
	root.add_child(_clock)
	var bare: RichTextLabel = LABEL_SCENE.instantiate()
	bare.set_script(Typing)
	_label = bare as Typing
	_label.seconds_per_step = STEP
	_label.size = Vector2(1100.0, 200.0)
	root.add_child(_label)
	_label.spoke.connect(func(_letter: String, _index: int, _speed: float) -> void: _shown_at.append(_clock.now))
	_label.voiced.connect(func(letter: String) -> void: _voiced += letter)
	var results: Array[bool] = []
	results.append(await _the_pace_holds())
	results.append(await _a_comma_holds_and_a_number_does_not())
	results.append(await _three_dots_hold_once())
	results.append(await _a_gesture_comes_whole_and_silent())
	results.append(await _letters_ease_in())
	results.append(await _the_effect_moves_and_fades_what_is_drawn())
	results.append(await _a_speed_tag_still_counts())
	results.append(await _a_skip_shows_the_rest_at_rest())
	results.append(await _the_voice_keeps_its_gap())
	results.append(await _the_portrait_moves_and_rests())
	_label.queue_free()
	_clock.queue_free()
	await wait_for_the_sounds_to_stop()
	finish(results)


func _the_pace_holds() -> bool:
	await _type(PLAIN)
	var plain: float = _mean_step()
	await _type(PLAIN, 1.25)
	var quick: float = _mean_step()
	return report(absf(plain - STEP) < STEP * 0.05 and absf(quick - STEP / 1.25) < STEP * 0.05,
			"a letter every %.4f s, and every %.4f s at a pace of 1.25" % [plain, quick])


func _a_comma_holds_and_a_number_does_not() -> bool:
	await _type("Come, sit. It is 1,000 coins")
	var comma: float = _wait_before(5)
	var stop: float = _wait_before(10)
	var number: float = _wait_before(19)
	return report(_near(comma, STEP + _label.clause_pause) and _near(stop, STEP + _label.sentence_pause)
			and _near(number, STEP), "waits %.3f s after a comma, %.3f s after a full stop and %.3f s inside 1,000"
			% [comma, stop, number])


func _three_dots_hold_once() -> bool:
	await _type("Mm... A new one")
	var whole: float = _shown_at[5] - _shown_at[1]
	return report(_near(whole, 4.0 * STEP + _label.trail_pause),
			"three dots and their wait take %.3f s" % whole)


func _a_gesture_comes_whole_and_silent() -> bool:
	await _type(GESTURE_LINE)
	var start: int = _label.get_parsed_text().find("(")
	var end: int = _label.get_parsed_text().find(")")
	var spread: float = _shown_at[end] - _shown_at[start]
	var after: float = _shown_at[end + 1] - _shown_at[end]
	var same_words: bool = _label.get_parsed_text() == "Polite! (licking his lips) Out you go."
	var dim: String = "[color=#%s][i](licking his lips)[/i][/color]" % _label.gesture_color.to_html()
	var dimmed: bool = _label.text.contains(dim) and _label.gesture_color.a < 1.0
	return report(spread < STEP and _near(after, _label.gesture_pause) and _voiced == "PoliteOutyougo" and same_words
			and dimmed, ("the gesture shows within %.3f s, dimmed %s, then waits %.3f s; heard \"%s\"; the words "
			+ "stay the same %s") % [spread, dimmed, after, _voiced, same_words])


func _letters_ease_in() -> bool:
	var entrance: Typing.Entrance = _label.get("_entrance")
	_start("Hello there! a b")
	await wait_until(func() -> bool: return _shown_at.size() > 6)
	var drops: PackedFloat32Array = PackedFloat32Array()
	for _frame: int in 16:
		drops.append(entrance.get_drop(6))
		await process_frame
	var falls: bool = true
	var biggest: float = 0.0
	for i: int in range(1, drops.size()):
		falls = falls and drops[i] <= drops[i - 1]
		biggest = maxf(biggest, drops[i - 1] - drops[i])
	await _finish_typing()
	entrance.begin([Vector2i(0, 1)] as Array[Vector2i])
	entrance.show_letter(1)
	var shout: float = entrance.get_drop(0)
	var plain: float = entrance.get_drop(1)
	entrance.still = true
	var still: float = entrance.get_drop(0)
	entrance.still = false
	return report(falls and drops[0] > 0.0 and drops[-1] == 0.0 and shout > plain and plain > 0.0 and still == 0.0,
			("a letter comes from %.1f px to %.1f px, at most %.1f px a frame; a shouted one from %.1f px "
			+ "and a plain one from %.1f px; with Reduce Motion %.1f px") % [drops[0], drops[-1], biggest, shout,
			plain, still])


func _the_effect_moves_and_fades_what_is_drawn() -> bool:
	var entrance: Typing.Entrance = _label.get("_entrance")
	_start(PLAIN)
	await wait_until(func() -> bool: return _shown_at.size() > 3)
	var newest: int = _shown_at.size() - 1
	var coming: CharFXTransform = _drawn(entrance, newest)
	var settled: CharFXTransform = _drawn(entrance, PLAIN.length() - 1)
	var installed: bool = entrance in _label.custom_effects and _label.text == Typing.Entrance.wrap(PLAIN)
	await _finish_typing()
	return report(coming.offset.y > 0.0 and coming.color.a < 1.0 and settled.offset.y == 0.0
			and settled.color.a == 1.0 and installed,
			"a new letter is drawn %.1f px low at %.2f of its opacity, a settled one %.1f px low at %.2f; in use %s"
			% [coming.offset.y, coming.color.a, settled.offset.y, settled.color.a, installed])


func _drawn(entrance: Typing.Entrance, index: int) -> CharFXTransform:
	var letter: CharFXTransform = CharFXTransform.new()
	letter.range = Vector2i(index, index + 1)
	letter.color = Color.WHITE
	entrance._process_custom_fx(letter)
	return letter


func _a_speed_tag_still_counts() -> bool:
	_start(PLAIN, 1.0, {0: 0.5})
	await _finish_typing()
	var slow: float = _mean_step()
	return report(absf(slow - STEP / 0.5) < STEP * 0.1, "a letter every %.4f s with a speed tag of 0.5" % slow)


func _a_skip_shows_the_rest_at_rest() -> bool:
	_start(PLAIN)
	await wait_until(func() -> bool: return _shown_at.size() > 3)
	_label.skip_typing()
	var entrance: Typing.Entrance = _label.get("_entrance")
	var whole: bool = _label.visible_characters == PLAIN.length() and not _label.is_typing
	var at_rest: bool = entrance.get_share(PLAIN.length() - 1) == 1.0 and entrance.get_share(5) == 1.0
	return report(whole and at_rest, "a skip shows the line whole %s, at rest in the same frame %s" % [whole, at_rest])


func _the_voice_keeps_its_gap() -> bool:
	var voice: Voice = Voice.new()
	voice.pitches = {"High": 2.0}
	root.add_child(voice)
	var at: PackedFloat32Array = PackedFloat32Array()
	voice.said.connect(func(_pitch: float) -> void: at.append(_clock.now))
	_label.voiced.connect(voice.say)
	voice.speak_as("High", false)
	await _type(PLAIN)
	var shortest: float = INF
	for i: int in range(1, at.size()):
		shortest = minf(shortest, at[i] - at[i - 1])
	var steady: bool = voice.pitch_for("a") == voice.pitch_for("A")
	var high: float = voice.pitch_for("c")
	voice.speak_as("High", true)
	var is_his_own: bool = voice.pitch_for("c") < high
	var streamed: bool = voice.stream != null and voice.stream.get_length() < 0.1
	_label.voiced.disconnect(voice.say)
	voice.queue_free()
	return report(at.size() > PLAIN.length() / 3 and shortest >= voice.letter_gap - 0.001 and steady and is_his_own
			and streamed, "%d sounds for %d letters, never closer than %.3f s; a letter keeps its pitch %s; the man has his own %s"
			% [at.size(), PLAIN.length(), shortest, steady, is_his_own])


func _the_portrait_moves_and_rests() -> bool:
	var picture: Control = Control.new()
	picture.size = Vector2(314.0, 380.0)
	root.add_child(picture)
	var portrait: Portrait = Portrait.new()
	portrait.pictures = [picture]
	root.add_child(portrait)
	var beat: Callable = portrait.beat.unbind(1)
	_label.voiced.connect(beat)
	var moved: Vector2 = await _tallest_and_step(picture)
	await wait_frames(SETTLE_FRAMES)
	var rests: bool = is_equal_approx(picture.scale.y, 1.0)
	portrait.still = true
	var still: Vector2 = await _tallest_and_step(picture)
	_label.voiced.disconnect(beat)
	portrait.queue_free()
	picture.queue_free()
	return report(moved.x > 1.02 and moved.y < 0.01 and rests and still.x == 1.0,
			"grows to %.3f, at most %.4f a frame; back at rest after the line %s; with Reduce Motion %.3f"
			% [moved.x, moved.y, rests, still.x])


func _tallest_and_step(picture: Control) -> Vector2:
	_start(PLAIN)
	var tallest: float = picture.scale.y
	var step: float = 0.0
	var before: float = picture.scale.y
	for _frame: int in SETTLE_FRAMES:
		await process_frame
		tallest = maxf(tallest, picture.scale.y)
		step = maxf(step, absf(picture.scale.y - before))
		before = picture.scale.y
	await _finish_typing()
	return Vector2(tallest, step)


func _type(text: String, pace: float = 1.0) -> void:
	_start(text, pace)
	await _finish_typing()


func _start(text: String, pace: float = 1.0, speeds: Dictionary = {}) -> void:
	var line: Line = Line.new()
	line.text = text
	line.speeds = speeds
	_shown_at.clear()
	_voiced = ""
	_label.pace = pace
	_label.dialogue_line = line
	_label.type_out()


func _finish_typing() -> void:
	await wait_until(func() -> bool: return not _label.is_typing, TYPING_FRAMES)


func _mean_step() -> float:
	return (_shown_at[-1] - _shown_at[0]) / (_shown_at.size() - 1)


func _wait_before(index: int) -> float:
	return _shown_at[index] - _shown_at[index - 1]


static func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= 0.035
