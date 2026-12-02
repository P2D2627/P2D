# Checks the crucifix's lesson in level 1's tutorial, CrucifixLesson. Before it, the crucifix stays
# down, pressed or not, a press is refused aloud, and the band never shows its key; in his lines, no
# press is refused. Walking at the corridor's dog, the man
# stops where the crucifix reaches it, with the dog standing still, and talks to himself,
# "dog_blocking": held, in the talk bars with the camera on him, the band hidden and the crucifix
# down. Then the band shows only the crucifix's key, over the bars, and the game waits for it, with
# him held and the bars in, for as long as it takes; the crucifix held through his lines raises
# nothing until it is pressed again. One press throws the dog off, and after Cleared Delay he talks
# again, "dog_cleared", with the band hidden; then he walks on, the bars go, and GameState keeps the
# lesson as done, so it plays once a run. With the lesson done, no crucifix or no dog, nothing plays
# and the dog is its own.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_crucifix_lesson.gd
extends "res://tests/support/menu_test.gd"

const Lesson = preload("res://scenes/levels/crucifix_lesson/crucifix_lesson.gd")
const LEVEL1_PATH: String = "res://scenes/levels/lust/level1.tscn"
const LESSON_PATH: NodePath = ^"Tutorial/CrucifixLesson"
const DOG_PATH: NodePath = ^"Tutorial/BlockerDemon"
const SCREEN_SIZE: Vector2i = Vector2i(1920, 1080)
## Under the crucifix's key, before the corridor, in the Tutorial's own coordinates.
const BEFORE_CORRIDOR: Vector2 = Vector2(2976.0, 960.0)
## Physics frames between presses of Crucifix as he walks to the lesson, each held as long.
const PRESS_FRAMES: int = 4
## Presses of Crucifix in his lines, none of which may be refused.
const PRESSES_IN_LINES: int = 3
## The most physics frames the man takes to walk from Before Corridor to the lesson.
const WALK_IN_FRAMES: int = 300
## Physics frames he is watched over while he must stand still, and he walks once it is over.
const HELD_FRAMES: int = 30
## Ten seconds: the wait has no limit, so it is still on after them.
const LONG_WAIT_FRAMES: int = 600
const SETTLE_FRAMES: int = 10
const HALF_TAP_FRAMES: int = 2
## The most taps of Jump a talk takes: two a line, one to end the typing and one to go on.
const MOST_TAPS: int = 40
## The least he walks in Held Frames once it is over, in px.
const LEAST_WALK: float = 20.0
## Physics frames the wait for his last line may run past Cleared Delay.
const DELAY_MARGIN: int = 4
const DEFAULT_NAME: String = "..."
const CRUCIFIX_ACTION: StringName = &"crucifix"
const OPENING_PATH: NodePath = ^"Tutorial/Opening"
const SAVE_PATH: String = "user://test_crucifix_lesson_save.cfg"
## The most physics frames from New Game to the opening's first line: its fade is 3 s.
const OPENING_FRAMES: int = 300
## Jump held past the balloon's Skip Hold Time, 0.6 s.
const SKIP_HOLD_FRAMES: int = 60
## The dog's states on its way to the man.
const GOING_FOR_HIM: Array[Demon.State] = [Demon.State.ALERT, Demon.State.CHASE, Demon.State.WARNING,
		Demon.State.LUNGE]


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	root.size = SCREEN_SIZE
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	results.append(await _he_stops_by_the_dog_talks_and_waits_for_the_crucifix())
	results.append(await _the_crucifix_held_through_his_lines_raises_nothing_until_pressed_again())
	results.append(await _a_press_throws_the_dog_and_he_talks_then_walks_on())
	results.append(await _once_done_it_does_not_play_again())
	results.append(await _past_the_tutorial_it_counts_as_done())
	results.append(await _with_no_crucifix_or_no_dog_nothing_plays())
	results.append(await _before_it_the_crucifix_stays_down_and_its_key_hidden())
	results.append(await _a_press_is_refused_before_it_and_not_in_his_lines())
	results.append(await _a_press_in_his_last_lines_is_not_refused())
	results.append(await _jump_held_into_it_skips_none_of_his_lines())
	results.append(await _the_dog_or_the_crucifix_gone_while_it_waits_lets_him_go())
	results.append(await _a_death_after_it_does_not_play_it_again())
	_progress().reset()
	_delete_save()
	SaveFile.default_path = ""
	finish(results)


## He walks at the dog and stops where the crucifix reaches it, the dog standing still, and says his
## lines alone and held, in the bars with the camera on him, the band hidden and the crucifix down.
## Then the band shows only the crucifix's key, drawn over the bars, and the game waits, with him
## held, the bars all in and the crucifix free, past ten seconds.
func _he_stops_by_the_dog_talks_and_waits_for_the_crucifix() -> bool:
	var level: Level = await _start_level()
	var lesson: Lesson = _lesson_of(level)
	if lesson == null:
		await _drop(level)
		return report(false, "Stops and waits: level 1 has no lesson at %s" % LESSON_PATH)
	var dog: Demon = level.get_node(DOG_PATH) as Demon
	var band: PromptBand = level.get_node(^"PromptBand") as PromptBand
	var crucifix: Crucifix = level.get_node(^"Player/Crucifix") as Crucifix
	var framing: TalkFraming = _framing_of(level)
	var dog_states: Array[Demon.State] = _states_of(dog)
	var stand_in: StandInInput = await _put_at(level, BEFORE_CORRIDOR)
	stand_in.run_direction = 1.0
	var talks: bool = await wait_until(func() -> bool: return _line_of(lesson) != null, WALK_IN_FRAMES)
	var stopped_x: float = level.player.global_position.x
	await wait_frames(HELD_FRAMES)
	var moved_in_talk: float = absf(level.player.global_position.x - stopped_x)
	var band_in_talk: bool = not band.is_held()
	var bars_in_talk: bool = framing != null and framing.get_bar_height() > 0.0
	var on_him: bool = framing != null and not framing.is_framing()
	var down_in_talk: bool = crucifix.is_blocked()
	var speakers: Array[String] = await _talk_through(lesson)
	var band_up: bool = await wait_until(band.is_showing, SETTLE_FRAMES * 3)
	var only_crucifix: bool = _shows_only_the_crucifix(band)
	await wait_frames(LONG_WAIT_FRAMES)
	var still_waits: bool = (lesson.get_stage() == Lesson.Stage.WAITING and band.is_showing()
			and _shows_only_the_crucifix(band))
	var bars_in_wait: bool = framing != null and framing.get_bar_height() >= _full_bar_height(framing)
	var band_over_bars: bool = band.layer > TalkFraming.BARS_LAYER
	var moved_in_wait: float = absf(level.player.global_position.x - stopped_x)
	var free_crucifix: bool = not crucifix.is_blocked()
	var gap: float = dog.global_position.x - stopped_x
	var went_for_him: bool = dog_states.any(func(state: Demon.State) -> bool:
			return state in GOING_FOR_HIM)
	await _drop(level)
	var expected: Array[String] = [DEFAULT_NAME, DEFAULT_NAME]
	return report(talks and moved_in_talk < 1.0 and not band_in_talk and bars_in_talk and on_him
			and down_in_talk and speakers == expected and band_up and only_crucifix and still_waits
			and bars_in_wait and band_over_bars and moved_in_wait < 1.0 and free_crucifix
			and not went_for_him,
			("Stops and waits: he talks %s, %.0f px from the dog, moving %.1f px in it, the band %s,"
			+ " the bars in %s, the camera on him %s, the crucifix down %s, the speakers %s (%s"
			+ " expected); then the band up %s with only the crucifix %s, still waiting after %d frames"
			+ " %s, the bars all in %s, the band over them %s, he moved %.1f px, the crucifix free %s;"
			+ " the dog went for him %s") % [talks, gap, moved_in_talk, band_in_talk, bars_in_talk,
			on_him, down_in_talk, speakers, expected, band_up, only_crucifix, LONG_WAIT_FRAMES,
			still_waits, bars_in_wait, band_over_bars, moved_in_wait, free_crucifix, went_for_him])


## Crucifix pressed during his lines, and held on past them, raises nothing and throws no dog; let go
## and pressed again, it goes up and throws the dog off.
func _the_crucifix_held_through_his_lines_raises_nothing_until_pressed_again() -> bool:
	var level: Level = await _start_level()
	var lesson: Lesson = _lesson_of(level)
	if lesson == null:
		await _drop(level)
		return report(false, "Held through: level 1 has no lesson at %s" % LESSON_PATH)
	var dog: Demon = level.get_node(DOG_PATH) as Demon
	var crucifix: Crucifix = level.get_node(^"Player/Crucifix") as Crucifix
	var throws: Array[int] = _throws_of(dog)
	var stand_in: StandInInput = await _put_at(level, BEFORE_CORRIDOR)
	stand_in.run_direction = 1.0
	await wait_until(func() -> bool: return _line_of(lesson) != null, WALK_IN_FRAMES)
	stand_in.crucifix_held = true
	await _talk_through(lesson)
	var waits: bool = await wait_until(func() -> bool:
			return lesson.get_stage() == Lesson.Stage.WAITING, SETTLE_FRAMES * 3)
	await wait_frames(HELD_FRAMES)
	var raised_while_held: bool = crucifix.is_raised()
	var thrown_while_held: bool = throws[0] > 0
	stand_in.crucifix_held = false
	await wait_frames(SETTLE_FRAMES)
	stand_in.crucifix_held = true
	var thrown: bool = await wait_until(func() -> bool: return throws[0] > 0, SETTLE_FRAMES * 3)
	await _drop(level)
	return report(waits and not raised_while_held and not thrown_while_held and thrown,
			("Held through: waiting %s; held since his lines, the crucifix up %s and the dog thrown"
			+ " %s; pressed again, the dog thrown %s") % [waits, raised_while_held, thrown_while_held,
			thrown])


## One press throws the dog off; Cleared Delay later he talks again, held, with the band hidden, and
## then he walks on, the crucifix free, the band no longer held to the crucifix, the bars gone, the
## dog its own and the lesson kept as done.
func _a_press_throws_the_dog_and_he_talks_then_walks_on() -> bool:
	var level: Level = await _start_level()
	var lesson: Lesson = _lesson_of(level)
	if lesson == null:
		await _drop(level)
		return report(false, "Press: level 1 has no lesson at %s" % LESSON_PATH)
	var dog: Demon = level.get_node(DOG_PATH) as Demon
	var band: PromptBand = level.get_node(^"PromptBand") as PromptBand
	var crucifix: Crucifix = level.get_node(^"Player/Crucifix") as Crucifix
	var framing: TalkFraming = _framing_of(level)
	var throws: Array[int] = _throws_of(dog)
	var stand_in: StandInInput = await _put_at(level, BEFORE_CORRIDOR)
	stand_in.run_direction = 1.0
	await wait_until(func() -> bool: return _line_of(lesson) != null, WALK_IN_FRAMES)
	await _talk_through(lesson)
	await wait_until(func() -> bool: return lesson.get_stage() == Lesson.Stage.WAITING,
			SETTLE_FRAMES * 3)
	stand_in.crucifix_held = true
	var thrown: bool = await wait_until(func() -> bool: return throws[0] > 0, SETTLE_FRAMES * 3)
	stand_in.crucifix_held = false
	var delay_frames: int = roundi(lesson.cleared_delay * Engine.physics_ticks_per_second)
	var waited: int = 0
	while _line_of(lesson) == null and waited < delay_frames + SETTLE_FRAMES * 3:
		await physics_frame
		waited += 1
	var talks_again: bool = _line_of(lesson) != null
	var on_time: bool = talks_again and absi(waited - delay_frames) <= DELAY_MARGIN
	var stopped_x: float = level.player.global_position.x
	await wait_frames(HELD_FRAMES)
	var moved_in_talk: float = absf(level.player.global_position.x - stopped_x)
	var band_in_talk: bool = not band.is_held()
	var down_in_talk: bool = crucifix.is_blocked()
	var speakers: Array[String] = await _talk_through(lesson)
	await wait_frames(SETTLE_FRAMES)
	var start_x: float = level.player.global_position.x
	await wait_frames(HELD_FRAMES)
	var walked: float = level.player.global_position.x - start_x
	var done: bool = _progress().has_event(Lesson.EVENT) and lesson.get_stage() == Lesson.Stage.DONE
	var free_crucifix: bool = not crucifix.is_blocked()
	var band_on_crucifix: bool = band.is_showing() and _shows_only_the_crucifix(band)
	var dog_free: bool = not dog.is_kept_from_noticing()
	var bars_gone: bool = false
	if framing != null:
		var out_frames: int = roundi(framing.bars_out_time * Engine.physics_ticks_per_second)
		bars_gone = await wait_until(func() -> bool: return framing.get_bar_height() == 0.0,
				out_frames + SETTLE_FRAMES)
	await _drop(level)
	var expected: Array[String] = [DEFAULT_NAME]
	return report(thrown and on_time and moved_in_talk < 1.0 and not band_in_talk and down_in_talk
			and speakers == expected and walked >= LEAST_WALK and done and free_crucifix
			and not band_on_crucifix and dog_free and bars_gone,
			("Press: the dog thrown %s; he talks again after %d frames (%d expected) %s, moving %.1f"
			+ " px, the band %s, the crucifix down %s, the speakers %s (%s expected); then he walks"
			+ " %.0f px, done %s, the crucifix free %s, the band on the crucifix %s, the dog free %s,"
			+ " the bars gone %s") % [thrown, waited, delay_frames, talks_again, moved_in_talk,
			band_in_talk, down_in_talk, speakers, expected, walked, done, free_crucifix,
			band_on_crucifix, dog_free, bars_gone])


## With the lesson done this run, as after a death or a Continue, he walks at the dog and it goes for
## him, as anywhere else.
func _once_done_it_does_not_play_again() -> bool:
	var level: Level = await _start_level(true)
	var lesson: Lesson = _lesson_of(level)
	var done: bool = lesson != null and lesson.get_stage() == Lesson.Stage.DONE
	var result: Array = await _walk_at_the_dog(level, BEFORE_CORRIDOR)
	await _drop(level)
	return report(done and not result[0] and result[1],
			"Done before: the lesson there and done %s; he talks %s; the dog goes for him %s"
			% [done, result[0], result[1]])


## Past the tutorial's save point with no mark of the lesson, as a game saved before the lesson had one
## or a debug jump to a later phase: the man starts after the lesson's area, so it counts as done and
## leaves the crucifix free.
func _past_the_tutorial_it_counts_as_done() -> bool:
	_progress().reset()
	_progress().mark_event(Lesson.PASSED_EVENT)
	_progress().has_crucifix = true
	var level: Level = (load(LEVEL1_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	await process_frame
	var lesson: Lesson = _lesson_of(level)
	var done: bool = lesson != null and lesson.get_stage() == Lesson.Stage.DONE
	var crucifix: Crucifix = level.player.get_node(^"Crucifix") as Crucifix
	var free: bool = crucifix != null and not crucifix.is_blocked()
	await _drop(level)
	return report(done and free, "Past the tutorial's save, no lesson mark: done %s, the crucifix free %s"
			% [done, free])


## With no crucifix, the dog goes for him with no lesson; with the dog gone, as in the route tests,
## he walks through the lesson's area and on.
func _with_no_crucifix_or_no_dog_nothing_plays() -> bool:
	var level: Level = await _start_level(false, false)
	var no_crucifix: Array = await _walk_at_the_dog(level, BEFORE_CORRIDOR)
	await _drop(level)
	level = await _start_level()
	var lesson: Lesson = _lesson_of(level)
	if lesson == null:
		await _drop(level)
		return report(false, "Nothing plays: level 1 has no lesson at %s" % LESSON_PATH)
	level.get_node(DOG_PATH).free()
	var stand_in: StandInInput = await _put_at(level, BEFORE_CORRIDOR)
	stand_in.run_direction = 1.0
	var past: bool = await wait_until(func() -> bool:
			return level.player.global_position.x > lesson.global_position.x, WALK_IN_FRAMES)
	var talked: bool = _line_of(lesson) != null
	await _drop(level)
	# The crucifix lost after the level began: he comes to the area with none.
	level = await _start_level()
	lesson = _lesson_of(level)
	_progress().lose_crucifix()
	var lost_on_the_way: Array = await _walk_at_the_dog(level, BEFORE_CORRIDOR)
	var dog_free: bool = not (level.get_node(DOG_PATH) as Demon).is_kept_from_noticing()
	var over: bool = lesson.get_stage() == Lesson.Stage.DONE
	await _drop(level)
	return report(not no_crucifix[0] and no_crucifix[1] and past and not talked
			and not lost_on_the_way[0] and lost_on_the_way[1] and dog_free and over,
			("Nothing plays: with no crucifix he talks %s and the dog goes for him %s; with no dog he"
			+ " walks past %s and talks %s; with the crucifix lost on the way he talks %s, the dog goes"
			+ " for him %s, free %s, the lesson over %s") % [no_crucifix[0], no_crucifix[1], past,
			talked, lost_on_the_way[0], lost_on_the_way[1], dog_free, over])


## Before the lesson, from the level's start, the crucifix stays down: pressed again and again as he
## stands under its key, past the band's Min Show Time, and then walks at the dog, it never goes up
## nor throws the dog, the band never shows its key, and the lesson plays.
func _before_it_the_crucifix_stays_down_and_its_key_hidden() -> bool:
	var level: Level = await _start_level()
	var lesson: Lesson = _lesson_of(level)
	if lesson == null:
		await _drop(level)
		return report(false, "Before it: level 1 has no lesson at %s" % LESSON_PATH)
	var dog: Demon = level.get_node(DOG_PATH) as Demon
	var band: PromptBand = level.get_node(^"PromptBand") as PromptBand
	var crucifix: Crucifix = level.get_node(^"Player/Crucifix") as Crucifix
	var hints: TutorialHints = level.get_node(^"Tutorial") as TutorialHints
	var throws: Array[int] = _throws_of(dog)
	var down_at_start: bool = crucifix.is_blocked()
	var stand_in: StandInInput = await _put_at(level, BEFORE_CORRIDOR)
	# Standing, the band has the time to put the hint on screen in, whatever it showed before.
	var stand_frames: int = roundi((hints.min_show_time + 1.0) * Engine.physics_ticks_per_second)
	var raised: bool = false
	var key_shown: bool = false
	var frames: int = 0
	while _line_of(lesson) == null and frames < stand_frames + WALK_IN_FRAMES:
		await physics_frame
		frames += 1
		if frames == stand_frames:
			stand_in.run_direction = 1.0
		if frames % PRESS_FRAMES == 0:
			stand_in.crucifix_held = not stand_in.crucifix_held
		raised = raised or crucifix.is_raised()
		key_shown = key_shown or band.get_actions().has(CRUCIFIX_ACTION)
	stand_in.crucifix_held = false
	var talks: bool = _line_of(lesson) != null
	await _drop(level)
	return report(down_at_start and not raised and throws[0] == 0 and not key_shown and talks,
			("Before it: the crucifix down at the start %s; pressed every %d frames, standing %d frames"
			+ " under its key and then on the way, up %s, the dog thrown %d time(s); the band showed its"
			+ " key %s; the lesson plays %s") % [down_at_start, PRESS_FRAMES, stand_frames, raised,
			throws[0], key_shown, talks])


## Before the lesson a press of Crucifix is refused aloud, so the key says it is not his yet; in his
## lines no press is, as in any talk, where nobody expects the key to do anything.
func _a_press_is_refused_before_it_and_not_in_his_lines() -> bool:
	var level: Level = await _start_level()
	var lesson: Lesson = _lesson_of(level)
	if lesson == null:
		await _drop(level)
		return report(false, "Refused: level 1 has no lesson at %s" % LESSON_PATH)
	var crucifix: Crucifix = level.get_node(^"Player/Crucifix") as Crucifix
	var refusals: Array[int] = [0]
	crucifix.refused.connect(func() -> void: refusals[0] += 1)
	var stand_in: StandInInput = await _put_at(level, BEFORE_CORRIDOR)
	stand_in.crucifix_held = true
	await wait_frames(PRESS_FRAMES)
	stand_in.crucifix_held = false
	var before: int = refusals[0]
	stand_in.run_direction = 1.0
	var talks: bool = await wait_until(func() -> bool: return _line_of(lesson) != null, WALK_IN_FRAMES)
	var at_his_lines: int = refusals[0]
	for press: int in PRESSES_IN_LINES:
		stand_in.crucifix_held = true
		await wait_frames(PRESS_FRAMES)
		stand_in.crucifix_held = false
		await wait_frames(PRESS_FRAMES)
	var in_his_lines: int = refusals[0] - at_his_lines
	var still_talks: bool = _line_of(lesson) != null
	await _drop(level)
	return report(before == 1 and talks and still_talks and in_his_lines == 0,
			("Refused: one press before it, refused %d time(s) (expected 1); he talks %s; %d presses in his"
			+ " lines, still on them %s, refused %d time(s) (expected 0)") % [before, talks,
			PRESSES_IN_LINES, still_talks, in_his_lines])


## His last lines, once the dog is thrown, keep the crucifix down silently too: no press in them is
## refused.
func _a_press_in_his_last_lines_is_not_refused() -> bool:
	var level: Level = await _start_level()
	var lesson: Lesson = _lesson_of(level)
	if lesson == null:
		await _drop(level)
		return report(false, "Last lines: level 1 has no lesson at %s" % LESSON_PATH)
	var crucifix: Crucifix = level.get_node(^"Player/Crucifix") as Crucifix
	var refusals: Array[int] = [0]
	crucifix.refused.connect(func() -> void: refusals[0] += 1)
	var throws: Array[int] = _throws_of(level.get_node(DOG_PATH) as Demon)
	var stand_in: StandInInput = await _put_at(level, BEFORE_CORRIDOR)
	stand_in.run_direction = 1.0
	await wait_until(func() -> bool: return _line_of(lesson) != null, WALK_IN_FRAMES)
	await _talk_through(lesson)
	await wait_until(func() -> bool: return lesson.get_stage() == Lesson.Stage.WAITING,
			SETTLE_FRAMES * 3)
	stand_in.crucifix_held = true
	var thrown: bool = await wait_until(func() -> bool: return throws[0] > 0, SETTLE_FRAMES * 3)
	stand_in.crucifix_held = false
	var delay_frames: int = roundi(lesson.cleared_delay * Engine.physics_ticks_per_second)
	var talks: bool = await wait_until(func() -> bool: return _line_of(lesson) != null,
			delay_frames + SETTLE_FRAMES * 3)
	var at_his_lines: int = refusals[0]
	for _press: int in PRESSES_IN_LINES:
		stand_in.crucifix_held = true
		await wait_frames(PRESS_FRAMES)
		stand_in.crucifix_held = false
		await wait_frames(PRESS_FRAMES)
	var in_his_lines: int = refusals[0] - at_his_lines
	var still_talks: bool = _line_of(lesson) != null
	await _drop(level)
	return report(thrown and talks and still_talks and in_his_lines == 0,
			("Last lines: the dog thrown %s, he talks again %s; %d presses in his lines, still on them"
			+ " %s, refused %d time(s) (expected 0)") % [thrown, talks, PRESSES_IN_LINES, still_talks,
			in_his_lines])


## Jump held as he walks into the area, as from a jump, skips none of his lines and counts none as
## skipped: a hold counts from a press made once his balloon is up.
func _jump_held_into_it_skips_none_of_his_lines() -> bool:
	var level: Level = await _start_level()
	var lesson: Lesson = _lesson_of(level)
	if lesson == null:
		await _drop(level)
		return report(false, "Jump held in: level 1 has no lesson at %s" % LESSON_PATH)
	var stand_in: StandInInput = await _put_at(level, BEFORE_CORRIDOR)
	await _press_jump(true)
	stand_in.run_direction = 1.0
	var talks: bool = await wait_until(func() -> bool: return _line_of(lesson) != null, WALK_IN_FRAMES)
	var skipped: Array[int] = [0]
	if talks:
		_balloon_of(lesson).lines_skipped.connect(func(count: int) -> void: skipped[0] += count)
	var first: DialogueLine = _line_of(lesson)
	await wait_frames(SKIP_HOLD_FRAMES)
	var still_first: bool = first != null and _line_of(lesson) == first
	await _press_jump(false)
	var speakers: Array[String] = await _talk_through(lesson)
	await _drop(level)
	var expected: Array[String] = [DEFAULT_NAME, DEFAULT_NAME]
	return report(talks and still_first and speakers == expected and skipped[0] == 0,
			("Jump held in: he talks %s; held past the skip, still his first line %s; the speakers %s"
			+ " (%s expected); lines skipped %d") % [talks, still_first, speakers, expected, skipped[0]])


## The dog gone, or the crucifix lost, while the lesson waits: nothing is left to teach with, so he
## walks on, the crucifix free, the band no longer on the crucifix and, if it is there, the dog its own.
func _the_dog_or_the_crucifix_gone_while_it_waits_lets_him_go() -> bool:
	var outcomes: Array[String] = []
	var passed: bool = true
	for gone: String in ["the dog", "the crucifix"]:
		var level: Level = await _start_level()
		var lesson: Lesson = _lesson_of(level)
		if lesson == null:
			await _drop(level)
			return report(false, "Gone in the wait: level 1 has no lesson at %s" % LESSON_PATH)
		var dog: Demon = level.get_node(DOG_PATH) as Demon
		var band: PromptBand = level.get_node(^"PromptBand") as PromptBand
		var crucifix: Crucifix = level.get_node(^"Player/Crucifix") as Crucifix
		var stand_in: StandInInput = await _put_at(level, BEFORE_CORRIDOR)
		stand_in.run_direction = 1.0
		await wait_until(func() -> bool: return _line_of(lesson) != null, WALK_IN_FRAMES)
		await _talk_through(lesson)
		var waits: bool = await wait_until(func() -> bool:
				return lesson.get_stage() == Lesson.Stage.WAITING, SETTLE_FRAMES * 3)
		if gone == "the dog":
			dog.queue_free()
		else:
			crucifix.lose()
		var over: bool = await wait_until(func() -> bool:
				return lesson.get_stage() == Lesson.Stage.DONE, SETTLE_FRAMES * 3)
		await wait_frames(SETTLE_FRAMES)
		var start_x: float = level.player.global_position.x
		await wait_frames(HELD_FRAMES)
		var walked: float = level.player.global_position.x - start_x
		# Lost, the crucifix frees itself.
		var free_crucifix: bool = not is_instance_valid(crucifix) or not crucifix.is_blocked()
		var band_on_crucifix: bool = band.is_showing() and _shows_only_the_crucifix(band)
		var dog_free: bool = not is_instance_valid(dog) or not dog.is_kept_from_noticing()
		await _drop(level)
		passed = (passed and waits and over and walked >= LEAST_WALK and free_crucifix
				and not band_on_crucifix and dog_free)
		outcomes.append(("%s gone: waiting %s, over %s, he walks %.0f px, the crucifix free %s, the"
				+ " band on the crucifix %s, the dog free %s") % [gone, waits, over, walked,
				free_crucifix, band_on_crucifix, dog_free])
	return report(passed, "Gone in the wait: %s" % "; ".join(outcomes))


## Through Main: in a new game the crucifix stays down past the opening, until the lesson; the
## lesson's end saves the game, as the opening's does, so a game closed before the next save point
## keeps it done; and a death after it does not play it again.
func _a_death_after_it_does_not_play_it_again() -> bool:
	_delete_save()
	var main: Node = await new_main(_level_1_entry())
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	var level: Level = level_in(main) as Level
	var opening: Node = level.get_node_or_null(OPENING_PATH) if level != null else null
	if opening == null or _lesson_of(level) == null:
		await remove_main(main)
		_delete_save()
		return report(false, "Death after: no level 1 with an opening and a lesson after New Game")
	await wait_until(func() -> bool: return _line_of(opening) != null, OPENING_FRAMES)
	await _talk_through(opening)
	await wait_frames(SETTLE_FRAMES)
	var down_after_opening: bool = (level.get_node(^"Player/Crucifix") as Crucifix).is_blocked()
	var wired: int = _lesson_of(level).finished.get_connections().size()
	var done: bool = await _through_the_lesson(level)
	var kept: bool = _progress().has_event(Lesson.EVENT)
	var saved: bool = _saved_event(Lesson.EVENT)
	var saved_events: Array = (SaveSlots.file_of(1).read().get("state", {}) as Dictionary).get(
			"events", []) as Array
	var new_copy: bool = await _die_and_wait_for_the_new_copy(main)
	var again: Lesson = _lesson_of(level_in(main))
	var not_again: bool = again != null and again.get_stage() == Lesson.Stage.DONE
	await remove_main(main)
	_delete_save()
	return report(down_after_opening and done and kept and saved and new_copy and not_again,
			("Death after: the crucifix down after the opening %s; Main listens to its end %d time(s);"
			+ " the lesson done %s, kept %s, saved %s (saved events %s); after the death, a new copy %s"
			+ " with the lesson not playing again %s") % [down_after_opening, wired, done, kept, saved,
			saved_events, new_copy, not_again])


## Puts the man at spot, in the Tutorial's coordinates, and walks him right at the dog for Walk In
## Frames. Gives whether the lesson talked and whether the dog went for him.
func _walk_at_the_dog(level: Level, spot: Vector2) -> Array:
	var lesson: Lesson = _lesson_of(level)
	var dog: Demon = level.get_node(DOG_PATH) as Demon
	var dog_states: Array[Demon.State] = _states_of(dog)
	var stand_in: StandInInput = await _put_at(level, spot)
	stand_in.run_direction = 1.0
	var talked: bool = false
	for _frame: int in WALK_IN_FRAMES:
		await physics_frame
		talked = talked or (lesson != null and _line_of(lesson) != null)
	var went_for_him: bool = dog_states.any(func(state: Demon.State) -> bool:
			return state in GOING_FOR_HIM)
	return [talked, went_for_him]


## Walks the man from Before Corridor through the whole lesson, with a press of the crucifix while it
## waits. True once it is done.
func _through_the_lesson(level: Level) -> bool:
	var lesson: Lesson = _lesson_of(level)
	var stand_in: StandInInput = await _put_at(level, BEFORE_CORRIDOR)
	stand_in.run_direction = 1.0
	if not await wait_until(func() -> bool: return _line_of(lesson) != null, WALK_IN_FRAMES):
		return false
	await _talk_through(lesson)
	await wait_until(func() -> bool: return lesson.get_stage() == Lesson.Stage.WAITING,
			SETTLE_FRAMES * 3)
	stand_in.crucifix_held = true
	var delay_frames: int = roundi(lesson.cleared_delay * Engine.physics_ticks_per_second)
	await wait_until(func() -> bool: return _line_of(lesson) != null, delay_frames + SETTLE_FRAMES * 3)
	stand_in.crucifix_held = false
	await _talk_through(lesson)
	return await wait_until(func() -> bool: return lesson.get_stage() == Lesson.Stage.DONE,
			SETTLE_FRAMES * 3)


func _level_1_entry() -> Array[LevelEntry]:
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Level 1"
	entry.scene = load(LEVEL1_PATH) as PackedScene
	entry.starts_game = true
	var entries: Array[LevelEntry] = [entry]
	return entries


## True if slot 1's save has event among the events of its state.
func _saved_event(event: StringName) -> bool:
	var saved: Dictionary = SaveSlots.file_of(1).read()
	var state: Dictionary = saved.get("state", {}) as Dictionary
	for kept: Variant in state.get("events", []) as Array:
		if StringName(str(kept)) == event:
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


func _start_level(done: bool = false, has_crucifix: bool = true) -> Level:
	_progress().reset()
	if done:
		_progress().mark_event(Lesson.EVENT)
	_progress().has_crucifix = has_crucifix
	var level: Level = (load(LEVEL1_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	await process_frame
	return level


func _drop(level: Node) -> void:
	Input.action_release(&"jump")
	level.queue_free()
	await process_frame
	_progress().reset()


## Puts the man on the floor at spot, in the Tutorial's coordinates, with a stand-in for his input.
func _put_at(level: Level, spot: Vector2) -> StandInInput:
	var stand_in: StandInInput = put_a_stand_in(level.player)
	level.player.global_position = (level.get_node(^"Tutorial") as Node2D).to_global(spot)
	await wait_until(level.player.is_on_floor, SETTLE_FRAMES * 3)
	return stand_in


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _lesson_of(level: Node) -> Lesson:
	return level.get_node_or_null(LESSON_PATH) as Lesson


func _framing_of(level: Node) -> TalkFraming:
	var found: Array[Node] = level.find_children("*", "TalkFraming", true, false)
	return found[0] as TalkFraming if not found.is_empty() else null


## Each bar's height all the way in, on the test's screen, less half a pixel for the float.
func _full_bar_height(framing: TalkFraming) -> float:
	return framing.bar_share * SCREEN_SIZE.y - 0.5


## The states the dog goes into from now on, as they come.
func _states_of(dog: Demon) -> Array[Demon.State]:
	var states: Array[Demon.State] = []
	dog.state_changed.connect(func(_previous: Demon.State, current: Demon.State) -> void:
		states.append(current))
	return states


## How many times the crucifix throws the dog off from now on, in its only item.
func _throws_of(dog: Demon) -> Array[int]:
	var throws: Array[int] = [0]
	dog.repelled.connect(func() -> void: throws[0] += 1)
	return throws


func _shows_only_the_crucifix(band: PromptBand) -> bool:
	var actions: Array[StringName] = band.get_actions()
	return actions.size() == 1 and actions[0] == CRUCIFIX_ACTION


## The lesson's balloon; null with none.
func _balloon_of(talker: Node) -> DialogueBalloon:
	for child: Node in talker.get_children():
		if child is DialogueBalloon and not child.is_queued_for_deletion():
			return child as DialogueBalloon
	return null


func _line_of(talker: Node) -> DialogueLine:
	var balloon: DialogueBalloon = _balloon_of(talker)
	return balloon.dialogue_line if balloon != null else null


## Taps Jump until the talker's balloon is gone, and gives who said each line.
func _talk_through(talker: Node) -> Array[String]:
	var speakers: Array[String] = []
	var last: DialogueLine = null
	for _tap: int in MOST_TAPS:
		var balloon: DialogueBalloon = _balloon_of(talker)
		if balloon == null:
			break
		var line: DialogueLine = balloon.dialogue_line
		if line != null and line != last:
			speakers.append(line.character)
			last = line
		await _press_jump(true)
		await _press_jump(false)
	return speakers


func _press_jump(pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"jump"
	event.pressed = pressed
	Input.parse_input_event(event)
	await wait_frames(HALF_TAP_FRAMES)
