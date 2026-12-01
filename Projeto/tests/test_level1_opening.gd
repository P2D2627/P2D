# Checks level 1's opening, LevelOpening, in the Tutorial, and the name Velvet asks for. Only a new
# game plays the opening: a level played any other way, as in the other tests, starts with the man
# free. In a new game the screen comes out of black in Fade Time, with the talk bars already in, the
# man held (no walk, no crucifix) and the tutorial's band hidden; then he talks to himself,
# "opening", alone, in the bars with the camera on him, held only while his balloon is open. Then he
# walks, the bars go, the band comes back, and so does the crucifix once the crucifix's lesson is
# done (until then the lesson keeps it down), and it says finished once. The soul bar stays hidden
# from the black to his last line and fades in once he is free. When he reaches Velvet,
# her first talk wakes him, "waking"; the
# name screen opens after her last line there, only once Jump, which closed it, is up, and her talk
# stays open behind it, bars and all. Done with nothing has her ask again, "name_empty", and the
# screen opens again, each time. A name is kept in GameState, she says it, "named", and the same
# talk goes on into "velvet". Jump, her balloon's key, held on the screen skips none of her lines,
# nor does the gamepad's A, which is Jump too, held from pressing Done, skip her next one; a second
# ask leaves the screen as it is. A skip begun before the screen stops at her line after the name.
# Through the main scene, a new game saves the opening as due, the end of his lines saves it done,
# and the end of her first talk saves the name and her having met him: a death after it plays
# neither again and keeps the name. Main Menu before his last line saves it still due, and Continue
# plays it again.
# The tests use a save file of their own, never the player's.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_level1_opening.gd
extends "res://tests/support/menu_test.gd"

const Entry = preload("res://scenes/screens/name_entry/name_entry.gd")
const Lesson = preload("res://scenes/levels/crucifix_lesson/crucifix_lesson.gd")
const LEVEL1_PATH: String = "res://scenes/levels/lust/level1.tscn"
const OPENING_PATH: NodePath = ^"Tutorial/Opening"
const VELVET_PATH: NodePath = ^"Tutorial/TutorialDemon"
## How far left of Velvet the man is put, inside her Talk Area, as in test_velvet_walk.gd.
const NEAR_VELVET: float = 200.0
const SAVE_PATH: String = "user://test_opening_save.cfg"
const SCREEN_SIZE: Vector2i = Vector2i(1920, 1080)
const DEFAULT_NAME: String = "..."
const NAME: String = "Rui"
## Frames each half of a key's or an action's tap lasts.
const HALF_TAP_FRAMES: int = 2
## The most taps of Jump a talk takes: two a line, one to end the typing and one to go on.
const MOST_TAPS: int = 40
## Frames of walking, and the least he covers in them when free, in px.
const WALK_FRAMES: int = 30
const LEAST_WALK: float = 20.0
## The frames the fade may be off by: the balloon gets its first line a frame or two after the fade.
const FADE_TOLERANCE: int = 4
## Frames Jump stays down after the last line, with the screen still shut.
const HELD_FRAMES: int = 20
## Frames for what follows a step: the screen opening, the band coming back.
const SETTLE_FRAMES: int = 10
## Her lines in "waking", before the name screen: a skip from the first goes past all three.
const WAKING_LINES: int = 3

var _finished_count: int = 0


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	root.size = SCREEN_SIZE
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	results.append(await _outside_a_new_game_he_starts_free())
	results.append(await _a_new_game_fades_in_with_him_held_and_the_band_hidden())
	results.append(await _he_talks_alone_in_the_bars_and_then_walks())
	results.append(await _the_soul_bar_waits_out_the_opening_and_fades_in())
	results.append(await _velvet_asks_his_name_and_the_screen_waits_for_jump_up())
	results.append(await _done_with_nothing_has_her_ask_again_each_time())
	results.append(await _a_name_is_kept_said_and_her_talk_goes_on())
	results.append(await _jump_held_on_the_screen_skips_none_of_her_lines())
	results.append(await _a_skip_into_the_screen_stops_at_her_answer())
	results.append(await _a_new_game_saves_his_lines_and_her_first_talk())
	results.append(await _continue_before_his_last_line_plays_it_again())
	_progress().reset()
	_delete_save()
	SaveFile.default_path = ""
	finish(results)


func _outside_a_new_game_he_starts_free() -> bool:
	var level: Level = await _start_level(false)
	var opening: Opening = _opening_of(level)
	var band: PromptBand = level.get_node(^"PromptBand") as PromptBand
	var exists: bool = opening != null
	var playing: bool = exists and opening.is_playing()
	var covered: bool = exists and _cover_of(opening).visible
	var band_shows: bool = await wait_until(band.is_showing, SETTLE_FRAMES * 3)
	var walked: float = await _walk(level)
	var talked: bool = exists and _balloon_of(opening) != null
	await _drop(level)
	return report(exists and not playing and not covered and band_shows and walked >= LEAST_WALK
			and not talked,
			("Outside a new game: the opening is there %s, plays %s, covers %s, talks %s; the band shows %s;"
			+ " he walks %.0f px (%.0f or more)") % [exists, playing, covered, talked, band_shows, walked,
			LEAST_WALK])


func _a_new_game_fades_in_with_him_held_and_the_band_hidden() -> bool:
	var level: Level = await _start_level(true)
	var opening: Opening = _opening_of(level)
	if opening == null:
		await _drop(level)
		return report(false, "New game: level 1 has no opening at %s" % OPENING_PATH)
	var band: PromptBand = level.get_node(^"PromptBand") as PromptBand
	var crucifix: Crucifix = level.get_node(^"Player/Crucifix") as Crucifix
	var camera: GameCamera = level.get_node(^"GameCamera") as GameCamera
	var framing: TalkFraming = _framing_of(level)
	var cover: ColorRect = _cover_of(opening)
	var fade_frames: int = roundi(opening.fade_time * Engine.physics_ticks_per_second)
	var black_first: bool = cover.visible and cover.color.a > 0.95
	var bars_from_black: bool = framing != null and framing.get_bar_height() >= _full_bar_height(framing)
	var start_x: float = level.player.global_position.x
	Input.action_press(&"move_right")
	var frames: int = 2
	var half_alpha: float = -1.0
	var band_seen: bool = false
	while _balloon_of(opening) == null and frames < fade_frames * 2:
		await process_frame
		frames += 1
		band_seen = band_seen or band.is_showing()
		if frames == fade_frames / 2:
			half_alpha = cover.color.a
	Input.action_release(&"move_right")
	var moved: float = absf(level.player.global_position.x - start_x)
	await wait_frames(SETTLE_FRAMES)
	var line: DialogueLine = _line_of(opening)
	var first_line: bool = (line != null and line.character == DEFAULT_NAME
			and line.text.contains("Oh my God"))
	var cleared: bool = not cover.visible or cover.color.a < 0.01
	var on_him: bool = not camera.is_directed()
	var blocked: bool = crucifix.is_blocked()
	band_seen = band_seen or band.is_showing()
	await _drop(level)
	return report(black_first and bars_from_black and absi(frames - fade_frames) <= FADE_TOLERANCE
			and half_alpha > 0.3 and half_alpha < 0.7 and cleared and moved < 1.0 and blocked
			and not band_seen and first_line and on_him,
			("New game: black at first %s, the bars all in already %s; the first line after %d frames (%d"
			+ " expected), half way %.2f black, then clear %s; he moved %.1f px, the crucifix blocked %s, the"
			+ " band seen %s; his first line %s (%s), the camera on him %s") % [black_first, bars_from_black,
			frames, fade_frames, half_alpha, cleared, moved, blocked, band_seen, first_line, _said(line),
			on_him])


## With the crucifix's lesson done, so the crucifix coming back is the opening's doing.
func _he_talks_alone_in_the_bars_and_then_walks() -> bool:
	var level: Level = await _start_level(true, true)
	var opening: Opening = _opening_of(level)
	if opening == null:
		await _drop(level)
		return report(false, "His lines: level 1 has no opening at %s" % OPENING_PATH)
	var band: PromptBand = level.get_node(^"PromptBand") as PromptBand
	var crucifix: Crucifix = level.get_node(^"Player/Crucifix") as Crucifix
	var framing: TalkFraming = _framing_of(level)
	var velvet: TutorialDemon = _velvet_of(level)
	_finished_count = 0
	opening.finished.connect(_on_finished)
	await _wait_for_the_balloon(opening)
	var moved_in_talk: float = await _walk(level)
	var bars: bool = framing.get_bar_height() >= _full_bar_height(framing)
	var on_him: bool = not framing.is_framing()
	var speakers: Array[String] = await _talk_through(opening, false)
	await wait_frames(SETTLE_FRAMES)
	var walked: float = await _walk(level)
	var out_frames: int = roundi(framing.bars_out_time * Engine.physics_ticks_per_second)
	var bars_gone: bool = await wait_until(func() -> bool: return framing.get_bar_height() == 0.0,
			out_frames + SETTLE_FRAMES)
	var band_back: bool = await wait_until(band.is_showing, SETTLE_FRAMES * 3)
	var free_crucifix: bool = not crucifix.is_blocked()
	var due: bool = _progress().opening_due
	var playing: bool = opening.is_playing()
	var asked: bool = _entry_of(opening).is_open() or opening.is_asking_name()
	var she_waits: bool = velvet.get_state() == TutorialDemon.State.WAITING
	var name_now: String = _progress().player_name
	await _drop(level)
	var expected: Array[String] = [DEFAULT_NAME, DEFAULT_NAME, DEFAULT_NAME]
	return report(speakers == expected and bars and on_him and moved_in_talk < 1.0
			and walked >= LEAST_WALK and bars_gone and band_back and free_crucifix and not due
			and not playing and _finished_count == 1 and not asked and she_waits and name_now == DEFAULT_NAME,
			("His lines: the speakers %s (%s expected), the bars all in %s, the camera on him %s, he moved"
			+ " %.1f px in them; then he walks %.0f px, the bars gone %s, the band back %s, the crucifix free"
			+ " %s, still due %s, playing %s, finished %d times; the name asked %s, Velvet still waiting %s,"
			+ " the name \"%s\"") % [speakers, expected, bars, on_him, moved_in_talk, walked, bars_gone,
			band_back, free_crucifix, due, playing, _finished_count, asked, she_waits, name_now])


## The soul bar shows nothing of the opening: hidden from the black to his last line, as the band is,
## and in with the soul bar's Fade In Time once he is free. Outside a new game it is there at once.
func _the_soul_bar_waits_out_the_opening_and_fades_in() -> bool:
	var free_level: Level = await _start_level(false)
	var at_once: float = _hud_of(free_level).get_opacity()
	await _drop(free_level)
	var level: Level = await _start_level(true, true)
	var opening: Opening = _opening_of(level)
	if opening == null:
		await _drop(level)
		return report(false, "Soul bar: level 1 has no opening at %s" % OPENING_PATH)
	var hud: SoulHud = _hud_of(level)
	var fade_frames: int = roundi(opening.fade_time * Engine.physics_ticks_per_second)
	var most_in_opening: float = hud.get_opacity()
	var frames: int = 0
	while _balloon_of(opening) == null and frames < fade_frames * 2:
		await process_frame
		frames += 1
		most_in_opening = maxf(most_in_opening, hud.get_opacity())
	for _tap: int in MOST_TAPS:
		if _balloon_of(opening) == null:
			break
		for pressed: bool in [true, false]:
			await _press_jump(pressed)
			if opening.is_playing():
				most_in_opening = maxf(most_in_opening, hud.get_opacity())
	frames = 0
	while opening.is_playing() and frames < SETTLE_FRAMES:
		most_in_opening = maxf(most_in_opening, hud.get_opacity())
		await process_frame
		frames += 1
	var fade_in_frames: int = roundi(hud.fade_in_time * Engine.physics_ticks_per_second)
	var first: float = hud.get_opacity()
	var half_way: float = -1.0
	frames = 0
	while hud.get_opacity() < 0.99 and frames < fade_in_frames * 2 + SETTLE_FRAMES:
		await process_frame
		frames += 1
		if frames == floori(fade_in_frames / 2.0):
			half_way = hud.get_opacity()
	var full: bool = hud.get_opacity() >= 0.99
	await _drop(level)
	return report(at_once >= 0.99 and most_in_opening == 0.0 and first < 0.2 and half_way > 0.2
			and half_way < 0.8 and full and absi(frames - fade_in_frames) <= FADE_TOLERANCE,
			("Soul bar: there at once outside a new game %.2f; in the opening at most %.2f (0 expected); once"
			+ " he is free %.2f, half way %.2f, full %s after %d frames (%d expected)") % [at_once,
			most_in_opening, first, half_way, full, frames, fade_in_frames])


func _velvet_asks_his_name_and_the_screen_waits_for_jump_up() -> bool:
	var level: Level = await _start_level(false)
	var opening: Opening = _opening_of(level)
	if opening == null:
		await _drop(level)
		return report(false, "Her first talk: level 1 has no opening at %s" % OPENING_PATH)
	var velvet: TutorialDemon = _velvet_of(level)
	var framing: TalkFraming = _framing_of(level)
	var crucifix: Crucifix = level.get_node(^"Player/Crucifix") as Crucifix
	var entry: Entry = _entry_of(opening)
	var first: DialogueLine = await _meet(level, velvet)
	var wakes: bool = first != null and first.character == "Velvet" and first.text.contains("A new one")
	var balloon: DialogueBalloon = _balloon_of(velvet)
	var speakers: Array[String] = await _talk_until_asked(velvet, opening, true)
	await wait_frames(HELD_FRAMES)
	var shut_while_held: bool = not entry.is_open()
	await _press_jump(false)
	var opened: bool = await wait_until(entry.is_open, SETTLE_FRAMES)
	var same_talk: bool = (balloon != null and _balloon_of(velvet) == balloon
			and velvet.get_state() == TutorialDemon.State.TALKING)
	var bars: bool = framing.get_bar_height() > 0.0
	var held: bool = crucifix.is_blocked()
	await _drop(level)
	var expected: Array[String] = ["Velvet", "Velvet", "Velvet"]
	return report(wakes and speakers == expected and shut_while_held and opened and same_talk and bars
			and held,
			("Her first talk: wakes him %s (%s); the speakers %s (%s expected); the screen shut while Jump"
			+ " is down %s, open once up %s; her talk still open %s, the bars in %s, the man held %s")
			% [wakes, _said(first), speakers, expected, shut_while_held, opened, same_talk, bars, held])


func _done_with_nothing_has_her_ask_again_each_time() -> bool:
	var level: Level = await _start_level(false)
	var opening: Opening = _opening_of(level)
	if opening == null:
		await _drop(level)
		return report(false, "Done with nothing: level 1 has no opening at %s" % OPENING_PATH)
	var velvet: TutorialDemon = _velvet_of(level)
	var entry: Entry = await _to_the_screen(level, velvet, opening)
	var asked: Array[bool] = []
	var reopened: Array[bool] = []
	for _time: int in 2:
		var before: DialogueLine = _line_of(velvet)
		await _tap_key(KEY_ENTER)
		var line: DialogueLine = await _wait_for_a_new_line(velvet, before)
		asked.append(line != null and line.character == "Velvet" and line.text.contains("no need to be shy"))
		await _talk_until_asked(velvet, opening, false)
		reopened.append(await wait_until(entry.is_open, SETTLE_FRAMES))
	var name_kept: String = _progress().player_name
	await _drop(level)
	return report(asked == [true, true] and reopened == [true, true] and name_kept == DEFAULT_NAME,
			"Done with nothing: she asks again %s, the screen opens again %s, the name still \"%s\""
			% [asked, reopened, name_kept])


func _a_name_is_kept_said_and_her_talk_goes_on() -> bool:
	var level: Level = await _start_level(false)
	var opening: Opening = _opening_of(level)
	if opening == null:
		await _drop(level)
		return report(false, "A name: level 1 has no opening at %s" % OPENING_PATH)
	var velvet: TutorialDemon = _velvet_of(level)
	var framing: TalkFraming = _framing_of(level)
	var crucifix: Crucifix = level.get_node(^"Player/Crucifix") as Crucifix
	await _to_the_screen(level, velvet, opening)
	var balloon: DialogueBalloon = _balloon_of(velvet)
	var before: DialogueLine = _line_of(velvet)
	await _type(NAME)
	await _tap_key(KEY_ENTER)
	var kept: String = _progress().player_name
	var named: DialogueLine = await _wait_for_a_new_line(velvet, before)
	var said: bool = named != null and named.character == "Velvet" and named.text.contains(NAME)
	var next: DialogueLine = await _next_line(velvet)
	var goes_on: bool = (next != null and next.character == "Velvet"
			and next.text.contains("still smell of up there"))
	var same_talk: bool = (balloon != null and _balloon_of(velvet) == balloon
			and velvet.get_state() == TutorialDemon.State.TALKING)
	var bars: bool = framing.get_bar_height() > 0.0
	var held: bool = crucifix.is_blocked()
	var asked_again: bool = _entry_of(opening).is_open() or opening.is_asking_name()
	await _drop(level)
	return report(kept == NAME and said and goes_on and same_talk and bars and held and not asked_again,
			("A name: kept \"%s\", said %s (%s); then %s (%s); the same talk %s, the bars in %s, the man held"
			+ " %s, asked again %s") % [kept, said, _said(named), goes_on, _said(next), same_talk, bars, held,
			asked_again])


## Jump, her balloon's key, held twice as long as a skip takes while the screen is open, skips none of
## her lines and leaves what is typed. The gamepad's A, which is Jump too, pressing Done and held as
## long does not skip her next line either: it goes down with the answer, in the same frame. A second
## ask while the screen is open leaves it as it is.
func _jump_held_on_the_screen_skips_none_of_her_lines() -> bool:
	var level: Level = await _start_level(false)
	var opening: Opening = _opening_of(level)
	if opening == null:
		await _drop(level)
		return report(false, "Jump held on the screen: level 1 has no opening at %s" % OPENING_PATH)
	var velvet: TutorialDemon = _velvet_of(level)
	var entry: Entry = await _to_the_screen(level, velvet, opening)
	var balloon: DialogueBalloon = _balloon_of(velvet)
	var skipped: Array[int] = []
	balloon.lines_skipped.connect(func(count: int) -> void: skipped.append(count))
	var hold_frames: int = ceili(balloon.skip_hold_time * Engine.physics_ticks_per_second) * 2
	await _type(NAME)
	await _press_jump(true)
	await wait_frames(hold_frames)
	await _press_jump(false)
	await wait_frames(SETTLE_FRAMES)
	var kept_on_holding: String = _typed_on(entry)
	opening.ask_name()
	await wait_frames(SETTLE_FRAMES)
	var kept_on_asking: String = _typed_on(entry)
	var still_open: bool = entry.is_open()
	var before: DialogueLine = _line_of(velvet)
	var done: Button = _key_on(entry, "Done")
	if done != null:
		done.grab_focus()
	await _press_button(JOY_BUTTON_A, true)
	var named: DialogueLine = await _wait_for_a_new_line(velvet, before)
	var said: bool = named != null and named.text.contains(NAME)
	await wait_frames(hold_frames)
	var stays: bool = named != null and _line_of(velvet) == named
	await _press_button(JOY_BUTTON_A, false)
	await _drop(level)
	return report(kept_on_holding == NAME and kept_on_asking == NAME and still_open and said and stays
			and skipped.is_empty(),
			("Jump held on the screen: typed \"%s\" after the hold, \"%s\" after a second ask, open %s; Done"
			+ " by the gamepad's A, held: her line says the name %s (%s), stays while held %s; lines skipped %s")
			% [kept_on_holding, kept_on_asking, still_open, said, _said(named), stays, skipped])


## A skip held from her first line runs into the name screen, which opens as it would; after the
## name, the skip is over: her line that says it shows and stays, and only the lines before the
## screen count as skipped.
func _a_skip_into_the_screen_stops_at_her_answer() -> bool:
	var level: Level = await _start_level(false)
	var opening: Opening = _opening_of(level)
	if opening == null:
		await _drop(level)
		return report(false, "A skip into the screen: level 1 has no opening at %s" % OPENING_PATH)
	var velvet: TutorialDemon = _velvet_of(level)
	await _meet(level, velvet)
	var balloon: DialogueBalloon = _balloon_of(velvet)
	var skipped: Array[int] = []
	balloon.lines_skipped.connect(func(count: int) -> void: skipped.append(count))
	await _press_jump(true)
	await wait_frames(ceili(balloon.skip_hold_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	await _press_jump(false)
	var entry: Entry = _entry_of(opening)
	var opened: bool = await wait_until(entry.is_open, SETTLE_FRAMES * 3)
	await _type(NAME)
	var before: DialogueLine = _line_of(velvet)
	await _tap_key(KEY_ENTER)
	var named: DialogueLine = await _wait_for_a_new_line(velvet, before)
	await wait_frames(SETTLE_FRAMES)
	var said: bool = named != null and named.text.contains(NAME)
	var stays: bool = named != null and _line_of(velvet) == named
	await _drop(level)
	return report(opened and said and stays and skipped == [WAKING_LINES],
			("A skip into the screen: it opens %s; after the name, her line says it %s (%s) and stays %s;"
			+ " skips %s") % [opened, said, _said(named), stays, skipped])


func _a_new_game_saves_his_lines_and_her_first_talk() -> bool:
	_delete_save()
	var main: Node = await new_main(_level_1_entry())
	# Enter opens the list and Enter picks the level: with no save, a new game in slot 1.
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	var level: Level = level_in(main) as Level
	var opening: Opening = _opening_of(level) if level != null else null
	if opening == null:
		await remove_main(main)
		_delete_save()
		return report(false, "Through the main scene: no level 1 with an opening after New Game")
	var due_saved: bool = _saved_state().get("opening_due", false) == true
	await _wait_for_the_balloon(opening)
	await _talk_through(opening, false)
	await wait_until(func() -> bool: return not opening.is_playing(), SETTLE_FRAMES)
	var done_saved: bool = _saved_state().get("opening_due", true) == false
	var velvet: TutorialDemon = _velvet_of(level)
	await _to_the_screen(level, velvet, opening)
	await _type(NAME)
	await _tap_key(KEY_ENTER)
	await wait_until(func() -> bool: return not opening.is_asking_name(), SETTLE_FRAMES)
	# The rest of her first talk is the wheel's; its last answer closes the balloon, as this does.
	var balloon: DialogueBalloon = _balloon_of(velvet)
	if balloon != null:
		balloon.queue_free()
	await wait_until(func() -> bool: return velvet.get_state() == TutorialDemon.State.IDLE, SETTLE_FRAMES)
	var state: Dictionary = _saved_state()
	var talk_saved: bool = state.get("player_name", "") == NAME and _saved_event(TutorialDemon.MET_EVENT)
	var restarted: bool = await _die_and_wait_for_the_new_copy(main)
	var again: Level = level_in(main) as Level
	await wait_frames(SETTLE_FRAMES)
	var again_velvet: TutorialDemon = _velvet_of(again)
	await _meet(again, again_velvet)
	var not_again: bool = (again_velvet.get_state() == TutorialDemon.State.IDLE
			and not _opening_of(again).is_playing())
	var name_after: String = _progress().player_name
	await remove_main(main)
	_delete_save()
	return report(due_saved and done_saved and talk_saved and restarted and not_again and name_after == NAME,
			("Through the main scene: the new game saved it due %s, the end of his lines saved it done %s;"
			+ " the end of her first talk saved the name and her meeting %s (%s); a death restarts %s,"
			+ " with neither again %s, the name \"%s\"") % [due_saved, done_saved, talk_saved, state,
			restarted, not_again, name_after])


## Main Menu from the pause during his first line saves the opening as still due, and Continue, which
## puts back only what the save holds, plays it again from the black.
func _continue_before_his_last_line_plays_it_again() -> bool:
	_delete_save()
	var main: Node = await new_main(_level_1_entry())
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	var level: Level = level_in(main) as Level
	var opening: Opening = _opening_of(level) if level != null else null
	if opening == null:
		await remove_main(main)
		_delete_save()
		return report(false, "Continue in his lines: no level 1 with an opening after New Game")
	await _wait_for_the_balloon(opening)
	var level_id: int = level.get_instance_id()
	(main.get_node(^"%PauseMenu") as PauseMenu).main_menu_requested.emit()
	await wait_frames(SETTLE_FRAMES)
	var due_saved: bool = _saved_state().get("opening_due", false) == true
	(main.get_node(^"%MainMenu") as MainMenu).continue_requested.emit()
	await wait_until(func() -> bool:
		var now: Node = level_in(main)
		return now != null and now.get_instance_id() != level_id)
	var again: Opening = _opening_of(level_in(main))
	var plays: bool = again != null and again.get_stage() == Opening.Stage.FADING
	var covered: bool = again != null and _cover_of(again).visible
	var line: DialogueLine = null
	if again != null:
		line = await _wait_for_the_balloon(again)
	var first_line: bool = (line != null and line.character == DEFAULT_NAME
			and line.text.contains("Oh my God"))
	await remove_main(main)
	_delete_save()
	return report(due_saved and plays and covered and first_line,
			("Continue in his lines: the menu saved it still due %s; Continue fades in again %s, black %s,"
			+ " his first line again %s (%s)") % [due_saved, plays, covered, first_line, _said(line)])


## Level 1 alone in the tree, as in a new game when due, or as any other way of playing it; with
## lesson_done, the crucifix's lesson is kept as done, as after it.
func _start_level(due: bool, lesson_done: bool = false) -> Level:
	_progress().reset()
	_progress().opening_due = due
	if lesson_done:
		_progress().mark_event(Lesson.EVENT)
	var level: Level = (load(LEVEL1_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	await process_frame
	return level


func _drop(level: Node) -> void:
	for action: StringName in [&"move_right", &"jump"]:
		Input.action_release(action)
	level.queue_free()
	await process_frame
	_progress().reset()


func _opening_of(level: Node) -> Opening:
	return level.get_node_or_null(OPENING_PATH) as Opening if level != null else null


func _cover_of(opening: Opening) -> ColorRect:
	return opening.get_node(^"%Cover") as ColorRect


func _entry_of(opening: Opening) -> Entry:
	return opening.get_node(^"%NameEntry") as Entry


func _typed_on(entry: Entry) -> String:
	return (entry.get_node(^"%Typed") as Label).text


## The key on the screen that reads text, null if there is none.
func _key_on(entry: Entry, text: String) -> Button:
	for key: Node in entry.find_children("*", "Button", true, false):
		if (key as Button).text == text:
			return key as Button
	return null


func _hud_of(level: Node) -> SoulHud:
	return level.get_node(^"SoulHud") as SoulHud


func _velvet_of(level: Node) -> TutorialDemon:
	return level.get_node(VELVET_PATH) as TutorialDemon


func _framing_of(level: Node) -> TalkFraming:
	var found: Array[Node] = level.find_children("*", "TalkFraming", true, false)
	return found[0] as TalkFraming if not found.is_empty() else null


## Each bar's height all the way in, on the test's screen, less half a pixel for the float.
func _full_bar_height(framing: TalkFraming) -> float:
	return framing.bar_share * SCREEN_SIZE.y - 0.5


## The balloon talker talks in, the opening or Velvet; null with none.
func _balloon_of(talker: Node) -> DialogueBalloon:
	for child: Node in talker.get_children():
		if child is DialogueBalloon and not child.is_queued_for_deletion():
			return child as DialogueBalloon
	return null


func _line_of(talker: Node) -> DialogueLine:
	var balloon: DialogueBalloon = _balloon_of(talker)
	return balloon.dialogue_line if balloon != null else null


func _said(line: DialogueLine) -> String:
	return "%s: %s" % [line.character, line.text] if line != null else "no line"


## Waits for a balloon with a line, the fade included, and gives the line; null if none comes.
func _wait_for_the_balloon(opening: Opening) -> DialogueLine:
	var fade_frames: int = roundi(opening.fade_time * Engine.physics_ticks_per_second)
	await wait_until(func() -> bool: return _line_of(opening) != null, fade_frames + SETTLE_FRAMES * 3)
	return _line_of(opening)


## Taps Jump until the balloon is gone, and gives who said each line. With hold_last, the tap that
## ends the talk leaves Jump down.
func _talk_through(opening: Opening, hold_last: bool) -> Array[String]:
	var speakers: Array[String] = []
	var last: DialogueLine = null
	for _tap: int in MOST_TAPS:
		var balloon: DialogueBalloon = _balloon_of(opening)
		if balloon == null:
			break
		var line: DialogueLine = balloon.dialogue_line
		if line != null and line != last:
			speakers.append(line.character)
			last = line
		await _press_jump(true)
		if hold_last and _balloon_of(opening) == null:
			return speakers
		await _press_jump(false)
	return speakers


## Puts the man inside Velvet's Talk Area and gives the first line of the talk she starts; null if
## none comes.
func _meet(level: Level, velvet: TutorialDemon) -> DialogueLine:
	level.player.global_position = velvet.global_position + Vector2(-NEAR_VELVET, 0.0)
	await wait_until(func() -> bool: return _line_of(velvet) != null, SETTLE_FRAMES * 3)
	return _line_of(velvet)


## Taps Jump through Velvet's lines until the opening asks the name, and gives who said each line.
## With hold_last, the tap that ends her last line leaves Jump down.
func _talk_until_asked(velvet: TutorialDemon, opening: Opening, hold_last: bool) -> Array[String]:
	var speakers: Array[String] = []
	var last: DialogueLine = null
	for _tap: int in MOST_TAPS:
		var balloon: DialogueBalloon = _balloon_of(velvet)
		if balloon == null or opening.is_asking_name():
			break
		var line: DialogueLine = balloon.dialogue_line
		if line != null and line != last:
			speakers.append(line.character)
			last = line
		await _press_jump(true)
		if hold_last and opening.is_asking_name():
			return speakers
		await _press_jump(false)
	return speakers


## Through Velvet's waking lines to the name screen, open.
func _to_the_screen(level: Level, velvet: TutorialDemon, opening: Opening) -> Entry:
	await _meet(level, velvet)
	await _talk_until_asked(velvet, opening, false)
	var entry: Entry = _entry_of(opening)
	await wait_until(entry.is_open, SETTLE_FRAMES)
	return entry


## Waits for talker's balloon to show a line other than before, and gives the line it shows then.
func _wait_for_a_new_line(talker: Node, before: DialogueLine) -> DialogueLine:
	await wait_until(func() -> bool:
		var line: DialogueLine = _line_of(talker)
		return line != null and line != before, SETTLE_FRAMES * 3)
	return _line_of(talker)


## Taps Jump until talker's balloon shows another line, and gives it; null if the balloon goes.
func _next_line(talker: Node) -> DialogueLine:
	var before: DialogueLine = _line_of(talker)
	for _tap: int in MOST_TAPS:
		await _press_jump(true)
		await _press_jump(false)
		if _line_of(talker) != before:
			return _line_of(talker)
	return null


func _press_jump(pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"jump"
	event.pressed = pressed
	Input.parse_input_event(event)
	await wait_frames(HALF_TAP_FRAMES)


## The gamepad's button, down or up, as a gamepad sends it.
func _press_button(button: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	await wait_frames(HALF_TAP_FRAMES)


## How far he walks right in Walk Frames, holding move right.
func _walk(level: Level) -> float:
	var start_x: float = level.player.global_position.x
	Input.action_press(&"move_right")
	await wait_frames(WALK_FRAMES)
	Input.action_release(&"move_right")
	return level.player.global_position.x - start_x


## Types each character as a keyboard does: its key goes down with the character, and comes up.
func _type(text: String) -> void:
	for character: String in text:
		await _tap_key(character.to_upper().unicode_at(0) as Key, character.unicode_at(0))


func _tap_key(keycode: Key, unicode: int = 0) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.unicode = unicode if pressed else 0
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_frames(HALF_TAP_FRAMES)


func _on_finished() -> void:
	_finished_count += 1


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _level_1_entry() -> Array[LevelEntry]:
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Level 1"
	entry.scene = load(LEVEL1_PATH) as PackedScene
	entry.starts_game = true
	var entries: Array[LevelEntry] = [entry]
	return entries


## The state in slot 1's save; empty with none.
func _saved_state() -> Dictionary:
	var saved: Dictionary = SaveSlots.file_of(1).read()
	return saved.get("state", {}) as Dictionary


## True if slot 1's save has event among the events of its state.
func _saved_event(event: StringName) -> bool:
	for saved: Variant in _saved_state().get("events", []) as Array:
		if StringName(str(saved)) == event:
			return true
	return false


## Deletes every slot, with its run's numbers and any copy left of them.
func _delete_save() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)


func _die_and_wait_for_the_new_copy(main: Node) -> bool:
	var level: Level = level_in(main) as Level
	var level_id: int = level.get_instance_id()
	(level.player.get_node(^"GrabEscape") as GrabEscape).died.emit()
	return await wait_until(func() -> bool:
		var now: Node = level_in(main)
		return now != null and now.get_instance_id() != level_id)
