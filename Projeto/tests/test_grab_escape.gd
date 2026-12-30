# Checks the grab on the man in his own scene (ADR 0021).
extends "res://tests/support/player_test.gd"

const HITBOX_SCENE: PackedScene = preload("res://scenes/characters/components/hitbox.tscn")
const CAMERA_SCENE: PackedScene = preload("res://scenes/others/camera/game_camera.tscn")
const DOG_SCENE: PackedScene = preload("res://scenes/characters/demon/demon.tscn")
const DOG_STATS: DemonStats = preload("res://scenes/characters/demon/lust_demon_stats.tres")
const SETTINGS_SCRIPT: GDScript = preload("res://scenes/autoload/settings.gd")
## The file a settings node of the test's own keeps its options in, never the player's.
const TEST_PATH: String = "user://test_grab_escape.cfg"
## The floor runs from FLOOR_LEFT to FLOOR_RIGHT with its top at y = 0; the man starts on it.
const FLOOR_LEFT: float = -2000.0
const FLOOR_RIGHT: float = 2000.0
const START: Vector2 = Vector2(0.0, -2.0)
## SP a case takes from the man's 100 before the bite, to put him below Low Threshold.
const DAMAGE_TO_LOW: float = 80.0
## SP given back to a held man, as the regeneration would, to take him above Low Threshold again.
const SP_BACK_ABOVE_LOW: float = 20.0
## The bite: SP it would take, how far and how high it would throw, and where it is.
const BITE_DAMAGE: float = 10.0
const BITE_DISTANCE: float = 150.0
const BITE_HEIGHT: float = 40.0
const BITE_SIZE: Vector2 = Vector2(96.0, 96.0)
const BITE_OFFSET: float = 30.0
## Physics frames for a bite to land, or for a press or a block to take effect.
const HIT_FRAMES: int = 10
const SETTLE_FRAMES: int = 3
## Physics frames the man is watched running or not jumping.
const WATCH_FRAMES: int = 30
## Most px the man may move while held, and least he runs in WATCH_FRAMES once free.
const HELD_DRIFT: float = 1.0
const MIN_RUN_DISTANCE: float = 50.0
## Physics frames from a press of Jump to the bite, with the man still going up.
const RISE_FRAMES: int = 4
## A stand-in for a demon's body, centred under START, and how far above it the man drops.
const BODY_SIZE: Vector2 = Vector2(120.0, 48.0)
const DROP_HEIGHT: float = 40.0
## A wall right of START, from WALL_LEFT to WALL_RIGHT, and WALL_HEIGHT high.
const WALL_LEFT: float = 80.0
const WALL_RIGHT: float = 180.0
const WALL_HEIGHT: float = 600.0
## Time To Die in the timing cases, and the physics frames the pause case stays paused: longer.
const SHORT_TIME_TO_DIE: float = 0.5
const PAUSE_FRAMES: int = 60
## Presses of Jump in the case of the struggle, short of Presses To Escape, and frames between them.
const STRUGGLE_PRESSES: int = 5
const PRESS_GAP_FRAMES: int = 4
## The frames escape is drawn in, and where each hand's pose starts: 0 and 1 have his left hand up.
const ESCAPE_FRAMES: int = 4
const LEFT_HAND_UP: int = 0
const RIGHT_HAND_UP: int = 2
## How high a grabbed man is lifted to fall from, in px.
const LIFT: float = 300.0
## The man's animation while he is held, and how fast it plays.
const ESCAPE: StringName = &"escape"
const ESCAPE_FPS: float = 4.0
## Presses before the prompt's bar is read.
const PROMPT_PRESSES: int = 3
## Presses, or frames, to give up after.
const MOST_FRAMES: int = 600
## Share of the full depth the drawing may be off at half Time To Die: a few frames' worth.
const SINK_TOLERANCE: float = 0.1

## The dog in a fall: how high, how far left of the man, and how far apart two dogs hold him.
const FALL_HEIGHT: float = 900.0
const DOG_GAP: float = 80.0
const DOGS_APART: float = 20.0


func _initialize() -> void:
	make_platform(FLOOR_LEFT, FLOOR_RIGHT)
	var results: Array[bool] = []
	results.append(await _a_bite_at_low_sp_holds_him_and_keeps_the_crucifix_down())
	results.append(await _grabbed_at_a_run_he_stops_at_once())
	results.append(await _grabbed_going_up_he_falls_straight_down())
	results.append(await _grabbed_on_a_wall_he_falls_as_in_the_air())
	results.append(await _grabbed_in_a_knockback_he_falls_straight_down())
	results.append(await _held_he_falls_through_what_he_can_t_stand_on())
	results.append(await _held_with_sp_back_up_a_bite_still_hurts_nothing())
	results.append(await _the_bite_that_grabs_holds_him_until_he_breaks_free())
	results.append(await _a_second_demon_joins_the_grab_and_a_third_does_not())
	results.append(await _held_by_the_most_demons_he_takes_no_hits_until_he_is_free())
	results.append(await _presses_free_him_with_no_jump_and_he_moves_again())
	results.append(await _free_he_is_grabbed_again_only_after_the_invulnerability())
	results.append(await _free_a_bite_that_pierces_grabs_him_only_after_the_invulnerability())
	results.append(await _with_no_presses_he_dies_and_stays_held())
	results.append(await _dead_he_takes_no_more_hits())
	results.append(await _holding_frees_him_only_from_a_press_in_the_grab())
	results.append(await _the_option_is_off_by_default_saved_and_read_back())
	results.append(await _turned_on_in_the_pause_the_grab_under_way_asks_for_holding())
	results.append(await _turned_off_in_a_grab_holding_counts_no_more())
	results.append(await _turned_on_after_his_death_the_prompt_stays_away())
	results.append(await _the_pause_stops_the_grabs_clock())
	results.append(await _the_prompt_shows_while_held_with_the_progress())
	results.append(await _the_prompt_goes_with_its_mist_when_he_dies())
	results.append(await _his_drawing_sinks_with_the_time_and_is_back_as_he_breaks_free())
	results.append(await _dead_his_drawing_is_all_the_way_down())
	results.append(await _the_demons_holding_him_sink_with_him_and_come_back_up())
	results.append(await _held_he_is_grabbed_and_shows_escape_until_he_breaks_free())
	results.append(await _grabbed_in_the_air_he_stays_grabbed_and_lands())
	results.append(await _held_still_by_something_else_he_is_not_grabbed())
	results.append(await _grabbed_high_up_he_falls_slowly())
	results.append(await _holding_to_escape_plays_escape_and_shakes_nothing())
	results.append(await _dead_from_something_else_while_held_he_cannot_break_free())
	results.append(await _bitten_by_a_dog_in_a_fall_he_is_thrown_and_not_held())
	results.append(await _grabbed_in_the_air_he_sinks_only_once_he_lands())
	results.append(await _the_dog_holding_him_stands_still_on_the_floor())
	finish(results)


## The crucifix is up when the bite lands.
func _a_bite_at_low_sp_holds_him_and_keeps_the_crucifix_down() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Bite at low SP: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	var crucifix: Crucifix = _crucifix_of(man)
	var heard: Array[StringName] = _signals_of(escape)
	stand_in.crucifix_held = true
	await wait_frames(SETTLE_FRAMES)
	var up_before: bool = crucifix.is_raised()
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	var landings: Array[int] = _landings_of(bite)
	var crucifix_down: bool = not crucifix.is_raised() and crucifix.is_blocked()
	var start: Vector2 = man.position
	stand_in.run_direction = 1.0
	await wait_frames(WATCH_FRAMES)
	stand_in.run_direction = 0.0
	await physics_frame
	stand_in.press_jump()
	await wait_frames(WATCH_FRAMES)
	var moved: float = man.position.distance_to(start)
	_bite_again(bite)
	await wait_frames(HIT_FRAMES)
	var passed: bool = (up_before and escape.is_held() and crucifix_down and moved <= HELD_DRIFT
			and landings.size() == 1 and heard == [&"grabbed"])
	var verdict: bool = report(passed,
			("Crucifix up %s, bitten: held %s, crucifix down and blocked %s, moved %.2f px running "
			+ "and jumping; a second bite landed %d times, signals %s") % [up_before,
			escape.is_held(), crucifix_down, moved, landings.size(), heard])
	bite.queue_free()
	await remove_player(man)
	return verdict


## Grabbed at full run, left into the bite, the man stops on the frame he is held.
func _grabbed_at_a_run_he_stops_at_once() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Grabbed at a run: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	stand_in.run_direction = -1.0
	await wait_frames(WATCH_FRAMES)
	var speed: float = absf(man.velocity.x)
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	var start: Vector2 = man.position
	await wait_frames(WATCH_FRAMES)
	var moved: float = man.position.distance_to(start)
	var passed: bool = speed > 0.0 and escape.is_held() and moved <= HELD_DRIFT
	var verdict: bool = report(passed,
			"Grabbed running at %.0f px/s: held %s, moved %.2f px in %d frames with the run held"
			% [speed, escape.is_held(), moved, WATCH_FRAMES])
	bite.queue_free()
	await remove_player(man)
	return verdict


## Grabbed going up in a jump at a run, the man goes no higher and falls straight down.
func _grabbed_going_up_he_falls_straight_down() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Grabbed going up: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	stand_in.run_direction = -1.0
	await wait_frames(WATCH_FRAMES)
	stand_in.hold_jump = true
	stand_in.press_jump()
	await wait_frames(RISE_FRAMES)
	var rising: bool = man.velocity.y < 0.0
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	var start: Vector2 = man.position
	var rose: float = 0.0
	var landed: bool = false
	for _frame: int in MOST_FRAMES:
		await physics_frame
		rose = maxf(rose, start.y - man.position.y)
		if man.is_on_floor():
			landed = true
			break
	var across: float = absf(man.position.x - start.x)
	var passed: bool = (rising and landed and escape.is_held() and rose <= HELD_DRIFT
			and across <= HELD_DRIFT)
	var verdict: bool = report(passed,
			("Grabbed going up %s: rose %.2f px more and moved %.2f px across before landing %s, "
			+ "held %s") % [rising, rose, across, landed, escape.is_held()])
	bite.queue_free()
	await remove_player(man)
	return verdict


## Grabbed against a wall, pushing into it after a jump up it.
func _grabbed_on_a_wall_he_falls_as_in_the_air() -> bool:
	var wall: StaticBody2D = make_wall(WALL_LEFT, WALL_RIGHT, -WALL_HEIGHT)
	var man: Player = await _low_sp_man()
	if man == null:
		wall.queue_free()
		return report(false, "Grabbed on a wall: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	stand_in.run_direction = 1.0
	await wait_frames(WATCH_FRAMES)
	stand_in.hold_jump = true
	stand_in.press_jump()
	var on_wall: bool = await wait_until(
			func() -> bool: return man.get_state() == Player.State.ON_WALL, MOST_FRAMES)
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	await physics_frame
	var start: Vector2 = man.position
	var wall_frames: int = 0
	var landed: bool = false
	for _frame: int in MOST_FRAMES:
		if man.get_state() == Player.State.ON_WALL:
			wall_frames += 1
		if man.is_on_floor():
			landed = true
			break
		await physics_frame
	var across: float = absf(man.position.x - start.x)
	var passed: bool = (on_wall and landed and escape.is_held() and wall_frames == 0
			and across <= HELD_DRIFT)
	var verdict: bool = report(passed,
			("Grabbed on a wall %s: on the wall %d frames after, moved %.2f px across before "
			+ "landing %s, held %s") % [on_wall, wall_frames, across, landed, escape.is_held()])
	bite.queue_free()
	wall.queue_free()
	await remove_player(man)
	return verdict


## Thrown by a hit and grabbed in the air, the man is no longer thrown.
func _grabbed_in_a_knockback_he_falls_straight_down() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Grabbed in a knockback: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	man.knock_back(-1.0, BITE_DISTANCE, BITE_HEIGHT)
	await wait_frames(RISE_FRAMES)
	var thrown: bool = man.is_knocked_back() and not man.is_on_floor()
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	var start: Vector2 = man.position
	var knocked_back: bool = false
	var landed: bool = false
	for _frame: int in MOST_FRAMES:
		knocked_back = knocked_back or man.is_knocked_back()
		if man.is_on_floor():
			landed = true
			break
		await physics_frame
	var across: float = absf(man.position.x - start.x)
	var passed: bool = (thrown and landed and escape.is_held() and not knocked_back
			and across <= HELD_DRIFT)
	var verdict: bool = report(passed,
			("Grabbed thrown by a hit %s: still thrown %s, moved %.2f px across before landing %s, "
			+ "held %s") % [thrown, knocked_back, across, landed, escape.is_held()])
	bite.queue_free()
	await remove_player(man)
	return verdict


## Held, the man drops onto a body he can't stand on, a stand-in for a demon's on Knock Off Layers.
func _held_he_falls_through_what_he_can_t_stand_on() -> bool:
	var body: StaticBody2D = make_wall(-BODY_SIZE.x / 2.0, BODY_SIZE.x / 2.0, -BODY_SIZE.y)
	var man: Player = spawn_player(Vector2(0.0, -BODY_SIZE.y - DROP_HEIGHT))
	body.collision_layer = man.knock_off_layers
	var stand_in: StandInInput = put_a_stand_in(man)
	man.soul_points.take_damage(DAMAGE_TO_LOW)
	var escape: GrabEscape = _escape_of(man)
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	var start_x: float = man.position.x
	var through: bool = await wait_until(
			func() -> bool: return man.is_on_floor() and man.position.y > -BODY_SIZE.y / 2.0,
			MOST_FRAMES)
	var across: float = absf(man.position.x - start_x)
	var held: bool = escape.is_held()
	await _press_until_free(escape, stand_in)
	stand_in.run_direction = 1.0
	var colliding: bool = await wait_until(
			func() -> bool: return not man.get_collision_exceptions().has(body), MOST_FRAMES)
	stand_in.run_direction = 0.0
	var passed: bool = through and across <= HELD_DRIFT and held and colliding
	var verdict: bool = report(passed,
			("Held, dropped on a body he can't stand on: through it onto the floor %s, moved %.2f "
			+ "px across (at most %.0f), held %s; free, out of it and colliding with it again %s")
			% [through, across, HELD_DRIFT, held, colliding])
	bite.queue_free()
	body.queue_free()
	await remove_player(man)
	return verdict


## Held, with his SP back above Low Threshold: a second bite lands, but takes no SP.
func _held_with_sp_back_up_a_bite_still_hurts_nothing() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Held with SP back up: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	var heard: Array[StringName] = _signals_of(escape)
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	man.soul_points.heal(SP_BACK_ABOVE_LOW)
	var low: bool = man.soul_points.is_low()
	var sp_before: float = man.soul_points.get_sp()
	var start: Vector2 = man.position
	var landings: Array[int] = _landings_of(bite)
	_bite_again(bite)
	var thrown: bool = false
	for _frame: int in HIT_FRAMES:
		await physics_frame
		thrown = thrown or man.is_knocked_back()
	var moved: float = man.position.distance_to(start)
	var passed: bool = (not low and landings.size() == 1 and man.soul_points.get_sp() >= sp_before
			and not thrown and moved <= HELD_DRIFT and escape.is_held() and heard == [&"grabbed"])
	var verdict: bool = report(passed,
			("Held with SP %.1f, low %s: a bite landed %d times, SP after %.1f, thrown %s, moved "
			+ "%.2f px, held %s, signals %s") % [sp_before, low, landings.size(),
			man.soul_points.get_sp(), thrown, moved, escape.is_held(), heard])
	bite.queue_free()
	await remove_player(man)
	return verdict


## The bite that grabs hears that it holds the man's Hurtbox, once.
func _the_bite_that_grabs_holds_him_until_he_breaks_free() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Hold on the bite: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	var hurtbox: Hurtbox = _hurtbox_of(man)
	var bite: Hitbox = _make_bite_by(man)
	var heard: Array[StringName] = []
	bite.hold_started.connect(func(held: Hurtbox) -> void:
			heard.append(&"hold_started" if held == hurtbox else &"hold_started on another"))
	bite.hold_ended.connect(func(freed: Hurtbox) -> void:
			heard.append(&"hold_ended" if freed == hurtbox else &"hold_ended on another"))
	bite.activate()
	await wait_until(escape.is_held, HIT_FRAMES)
	_bite_again(bite)
	await wait_frames(HIT_FRAMES)
	var while_held: Array[StringName] = heard.duplicate()
	await _press_until_free(escape, man.input as StandInInput)
	var passed: bool = while_held == [&"hold_started"] and heard == [&"hold_started", &"hold_ended"]
	var verdict: bool = report(passed,
			"The bite that grabbed heard %s while he was held, and %s once he broke free"
			% [while_held, heard])
	bite.queue_free()
	await remove_player(man)
	return verdict


## Two more bites, from other demons, while the man is held.
func _a_second_demon_joins_the_grab_and_a_third_does_not() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Second demon: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	var first: Hitbox = await _bite_and_wait_for_the_grab(man)
	var second: Hitbox = _make_bite_by(man)
	var third: Hitbox = _make_bite_by(man)
	var bites: Array[Hitbox] = [first, second, third]
	var started: Array[Hitbox] = []
	var ended: Array[Hitbox] = []
	for bite: Hitbox in bites:
		bite.hold_started.connect(func(_held: Hurtbox) -> void: started.append(bite))
		bite.hold_ended.connect(func(_freed: Hurtbox) -> void: ended.append(bite))
	second.activate()
	await wait_frames(HIT_FRAMES)
	third.activate()
	await wait_frames(HIT_FRAMES)
	var presses: int = await _press_until_free(escape, man.input as StandInInput)
	var needed: int = escape.stats.presses_to_escape + escape.stats.extra_presses_per_demon
	var passed: bool = (started == [second] and presses == needed and ended.size() == 2
			and ended.has(first) and ended.has(second))
	var verdict: bool = report(passed,
			("Held, two more bites: second joined %s, third joined %s; free after %d presses of %d; "
			+ "let go: first %s, second %s, third %s") % [started.has(second), started.has(third),
			presses, needed, ended.has(first), ended.has(second), ended.has(third)])
	for bite: Hitbox in bites:
		bite.queue_free()
	await remove_player(man)
	return verdict


## Held by one demon, the man still takes hits, so another can join; held by GrabRules.MAX_DEMONS.
func _held_by_the_most_demons_he_takes_no_hits_until_he_is_free() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Held by the most: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	var hurtbox: Hurtbox = _hurtbox_of(man)
	var first: Hitbox = await _bite_and_wait_for_the_grab(man)
	var with_one: bool = hurtbox.takes_hits()
	var second: Hitbox = _make_bite_by(man)
	second.activate()
	await wait_frames(HIT_FRAMES)
	var with_two: bool = hurtbox.takes_hits()
	var blinks: bool = hurtbox.is_invulnerable()
	var third: Hitbox = _make_bite_by(man)
	var bites: Array[Hitbox] = [first, second, third]
	var third_landings: Array[int] = _landings_of(third)
	third.activate()
	await wait_frames(HIT_FRAMES)
	await _press_until_free(escape, man.input as StandInInput)
	third.deactivate()
	var invulnerable: bool = hurtbox.is_invulnerable()
	await wait_until(func() -> bool: return not hurtbox.is_invulnerable(), MOST_FRAMES)
	var after: bool = hurtbox.takes_hits()
	var verdict: bool = report(with_one and not with_two and not blinks
			and third_landings.is_empty() and invulnerable and after,
			("Held by one demon: takes hits %s; by two: takes hits %s, invulnerable %s; a third bite "
			+ "landed %d times; free: invulnerable %s, then takes hits %s") % [with_one, with_two,
			blinks, third_landings.size(), invulnerable, after])
	for bite: Hitbox in bites:
		bite.queue_free()
	await remove_player(man)
	return verdict


## A press on each frame: free on the press Presses To Escape asks for.
func _presses_free_him_with_no_jump_and_he_moves_again() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Pressing free: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	var heard: Array[StringName] = _signals_of(escape)
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	var presses: int = await _press_until_free(escape, stand_in)
	var invulnerable: bool = _hurtbox_of(man).is_invulnerable()
	var blocked: bool = _crucifix_of(man).is_blocked()
	var jumped: bool = false
	for _frame: int in WATCH_FRAMES:
		await physics_frame
		jumped = jumped or not man.is_on_floor() or man.velocity.y < 0.0
	var start_x: float = man.position.x
	stand_in.run_direction = 1.0
	await wait_frames(WATCH_FRAMES)
	var ran: float = man.position.x - start_x
	var passed: bool = (presses == escape.stats.presses_to_escape and not escape.is_held()
			and not jumped and invulnerable and not blocked and ran >= MIN_RUN_DISTANCE
			and heard == [&"grabbed", &"broke_free"])
	var verdict: bool = report(passed,
			("Free after %d presses of %d: jumped %s, invulnerable %s, crucifix blocked %s, ran "
			+ "%.1f px, signals %s") % [presses, escape.stats.presses_to_escape, jumped,
			invulnerable, blocked, ran, heard])
	bite.queue_free()
	await remove_player(man)
	return verdict


## A bite on again as he breaks free lands only when Invulnerable Time ends.
func _free_he_is_grabbed_again_only_after_the_invulnerability() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Grabbed again: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	var heard: Array[StringName] = _signals_of(escape)
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	await _press_until_free(escape, stand_in)
	var landings: Array[int] = _landings_of(bite)
	_bite_again(bite)
	var invulnerable_frames: int = roundi(escape.invulnerable_time * Engine.physics_ticks_per_second)
	await wait_frames(invulnerable_frames - SETTLE_FRAMES)
	var held_too_soon: bool = escape.is_held() or not landings.is_empty()
	var held_again: bool = await wait_until(escape.is_held, SETTLE_FRAMES + HIT_FRAMES)
	for _press: int in escape.stats.presses_to_escape - 1:
		await physics_frame
		stand_in.press_jump()
	await physics_frame
	var held_one_short: bool = escape.is_held()
	var passed: bool = (not held_too_soon and held_again and held_one_short
			and heard == [&"grabbed", &"broke_free", &"grabbed"])
	var verdict: bool = report(passed,
			("Bitten again as he broke free: held before Invulnerable Time %s, after it %s; one "
			+ "press short of the new grab, held %s; signals %s") % [held_too_soon, held_again,
			held_one_short, heard])
	bite.queue_free()
	await remove_player(man)
	return verdict


func _free_a_bite_that_pierces_grabs_him_only_after_the_invulnerability() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Grabbed again by a bite that pierces: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	await _press_until_free(escape, man.input as StandInInput)
	var pierceable: bool = _hurtbox_of(man).can_be_pierced()
	var landings: Array[int] = _landings_of(bite)
	bite.pierces_invulnerability = true
	_bite_again(bite)
	var invulnerable_frames: int = roundi(escape.invulnerable_time * Engine.physics_ticks_per_second)
	await wait_frames(invulnerable_frames - SETTLE_FRAMES)
	var held_too_soon: bool = escape.is_held() or not landings.is_empty()
	var held_again: bool = await wait_until(escape.is_held, SETTLE_FRAMES + HIT_FRAMES)
	var verdict: bool = report(not pierceable and not held_too_soon and held_again,
			("A bite that pierces, on again as he broke free: his Hurtbox could be pierced %s; held "
			+ "before Invulnerable Time %s, after it %s") % [pierceable, held_too_soon, held_again])
	bite.queue_free()
	await remove_player(man)
	return verdict


## With SHORT_TIME_TO_DIE and no presses: died once, of what held him, never broke free.
func _with_no_presses_he_dies_and_stays_held() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Dying held: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	_use_short_time_to_die(escape)
	var heard: Array[StringName] = _signals_of(escape)
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	bite.cause = &"test_dog"
	var death_frames: int = roundi(SHORT_TIME_TO_DIE * Engine.physics_ticks_per_second)
	var died: bool = await wait_until(func() -> bool: return &"died" in heard,
			death_frames + SETTLE_FRAMES)
	var start: Vector2 = man.position
	stand_in.run_direction = 1.0
	await wait_frames(WATCH_FRAMES)
	var moved: float = man.position.distance_to(start)
	var blocked: bool = _crucifix_of(man).is_blocked()
	var cause: StringName = man.get_death_cause()
	var passed: bool = (died and moved <= HELD_DRIFT and blocked and cause == &"test_dog"
			and heard == [&"grabbed", &"died"])
	var verdict: bool = report(passed,
			("No presses, Time To Die %.1f s: died %s, moved %.2f px after, crucifix blocked %s, "
			+ "signals %s, died of %s") % [SHORT_TIME_TO_DIE, died, moved, blocked, heard, cause])
	bite.queue_free()
	await remove_player(man)
	return verdict


## With SHORT_TIME_TO_DIE, no presses and one demon holding him.
func _dead_he_takes_no_more_hits() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Hits after death: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	_use_short_time_to_die(escape)
	var heard: Array[StringName] = _signals_of(escape)
	var first: Hitbox = await _bite_and_wait_for_the_grab(man)
	var death_frames: int = roundi(SHORT_TIME_TO_DIE * Engine.physics_ticks_per_second)
	var died: bool = await wait_until(func() -> bool: return &"died" in heard,
			death_frames + SETTLE_FRAMES)
	var takes_hits: bool = _hurtbox_of(man).takes_hits()
	var second: Hitbox = _make_bite_by(man)
	var landings: Array[int] = _landings_of(second)
	second.activate()
	await wait_frames(HIT_FRAMES)
	var passed: bool = died and not takes_hits and landings.is_empty()
	var verdict: bool = report(passed,
			"Dead with one demon holding him: died %s, takes hits %s, another bite landed %d times"
			% [died, takes_hits, landings.size()])
	for bite: Hitbox in [first, second]:
		bite.queue_free()
	await remove_player(man)
	return verdict


## Jump held from before the grab, for longer than Hold Time To Escape, gives nothing.
func _holding_frees_him_only_from_a_press_in_the_grab() -> bool:
	var settings: GameSettings = _autoload_settings()
	if settings == null:
		return report(false, "Holding free: the autoload Settings is missing")
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Holding free: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	settings.set_hold_to_escape(true)
	var hold_frames: int = roundi(escape.stats.hold_time_to_escape * Engine.physics_ticks_per_second)
	stand_in.hold_jump = true
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	await wait_frames(hold_frames + HIT_FRAMES)
	var held_with_old_hold: bool = escape.is_held()
	await physics_frame
	stand_in.press_jump()
	var frames: int = 0
	while frames < MOST_FRAMES:
		frames += 1
		await physics_frame
		if not escape.is_held():
			break
	var passed: bool = held_with_old_hold and frames == hold_frames
	var verdict: bool = report(passed,
			("Hold To Escape: held from before, still held after %d frames %s; from a press, free "
			+ "after %d frames of %d") % [hold_frames + HIT_FRAMES, held_with_old_hold, frames,
			hold_frames])
	settings.set_hold_to_escape(GameSettings.DEFAULT_HOLD_TO_ESCAPE)
	bite.queue_free()
	await remove_player(man)
	return verdict


## Hold To Escape is off with no file; turned on, it is saved and read back on.
func _the_option_is_off_by_default_saved_and_read_back() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var with_no_file: bool = settings.is_hold_to_escape_on()
	settings.set_constant_vibration(false)
	settings.set_hold_to_escape(true)
	var vibration_alone: bool = not settings.is_constant_vibration_on()
	settings.queue_free()
	var again: GameSettings = await _new_settings()
	var read_back: bool = again.is_hold_to_escape_on()
	again.reset_to_defaults()
	var after_reset: bool = again.is_hold_to_escape_on()
	again.queue_free()
	await process_frame
	var wrong_values: Array[String] = []
	for value: String in ["\"yes\"", "1"]:
		var file: FileAccess = FileAccess.open(TEST_PATH, FileAccess.WRITE)
		file.store_string("[accessibility]\n\nhold_to_escape=%s\n" % value)
		file.close()
		var from_file: GameSettings = await _new_settings()
		if from_file.is_hold_to_escape_on() != GameSettings.DEFAULT_HOLD_TO_ESCAPE:
			wrong_values.append(value)
		from_file.queue_free()
		await process_frame
	var old_file: FileAccess = FileAccess.open(TEST_PATH, FileAccess.WRITE)
	old_file.store_string("[meta]\n\nversion=1\n\n[accessibility]\n\nconstant_vibration=false\n")
	old_file.close()
	var from_old_file: GameSettings = await _new_settings()
	var old_file_read: bool = (from_old_file.is_hold_to_escape_on()
			== GameSettings.DEFAULT_HOLD_TO_ESCAPE and not from_old_file.is_constant_vibration_on())
	from_old_file.queue_free()
	await process_frame
	_delete_test_file()
	var default_on: bool = GameSettings.DEFAULT_HOLD_TO_ESCAPE
	return report(with_no_file == default_on and vibration_alone and read_back
			and after_reset == default_on and wrong_values.is_empty() and old_file_read,
			("Hold To Escape with no file %s (%s); turned on, Constant Vibration stays off: %s; "
			+ "read back: %s (true); after Reset: %s; values in the file that did not give the "
			+ "default: %s; a file from before the option gives the default and keeps Constant "
			+ "Vibration off: %s") % [with_no_file, default_on, vibration_alone, read_back,
			after_reset, wrong_values, old_file_read])


## Grabbed with the option off, the prompt asks for presses.
func _turned_on_in_the_pause_the_grab_under_way_asks_for_holding() -> bool:
	var settings: GameSettings = _autoload_settings()
	if settings == null:
		return report(false, "Turned on in the pause: the autoload Settings is missing")
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Turned on in the pause: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	var label: Label = _prompt_label_of(man)
	var hold_frames: int = roundi(escape.stats.hold_time_to_escape * Engine.physics_ticks_per_second)
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	await _after_a_drawn_frame()
	var asked_to_press: bool = label.text == GrabPrompt.PRESS_TEXT
	paused = true
	settings.set_hold_to_escape(true)
	await process_frame
	paused = false
	await _after_a_drawn_frame()
	var asked_to_hold: bool = label.text == GrabPrompt.HOLD_TEXT
	await physics_frame
	stand_in.hold_jump = true
	stand_in.press_jump()
	var frames: int = 0
	while frames < MOST_FRAMES:
		frames += 1
		await physics_frame
		if not escape.is_held():
			break
	stand_in.hold_jump = false
	var verdict: bool = report(asked_to_press and asked_to_hold and frames == hold_frames,
			("Turned on in the pause: asked to press before %s, to hold after %s (\"%s\"); from a "
			+ "press held, free after %d frames of %d") % [asked_to_press, asked_to_hold, label.text,
			frames, hold_frames])
	settings.set_hold_to_escape(GameSettings.DEFAULT_HOLD_TO_ESCAPE)
	bite.queue_free()
	await remove_player(man)
	return verdict


## Grabbed with the option on, the prompt asks for holding.
func _turned_off_in_a_grab_holding_counts_no_more() -> bool:
	var settings: GameSettings = _autoload_settings()
	if settings == null:
		return report(false, "Turned off in a grab: the autoload Settings is missing")
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Turned off in a grab: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	var label: Label = _prompt_label_of(man)
	var hold_frames: int = roundi(escape.stats.hold_time_to_escape * Engine.physics_ticks_per_second)
	settings.set_hold_to_escape(true)
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	await _after_a_drawn_frame()
	var asked_to_hold: bool = label.text == GrabPrompt.HOLD_TEXT
	await physics_frame
	stand_in.hold_jump = true
	stand_in.press_jump()
	await wait_frames(floori(hold_frames / 2.0))
	var progress_on: float = escape.get_escape_progress()
	settings.set_hold_to_escape(false)
	await _after_a_drawn_frame()
	var asked_to_press: bool = label.text == GrabPrompt.PRESS_TEXT
	await wait_frames(hold_frames)
	var progress_off: float = escape.get_escape_progress()
	var still_held: bool = escape.is_held()
	stand_in.hold_jump = false
	var passed: bool = (asked_to_hold and progress_on > 0.0 and asked_to_press and still_held
			and progress_off <= progress_on)
	var verdict: bool = report(passed,
			("Turned off in a grab: asked to hold before %s; bar at %.3f after half the hold; asked "
			+ "to press after %s (\"%s\"); still held %s after a whole hold more, bar at %.3f")
			% [asked_to_hold, progress_on, asked_to_press, label.text, still_held, progress_off])
	settings.set_hold_to_escape(GameSettings.DEFAULT_HOLD_TO_ESCAPE)
	bite.queue_free()
	await remove_player(man)
	return verdict


func _turned_on_after_his_death_the_prompt_stays_away() -> bool:
	var settings: GameSettings = _autoload_settings()
	if settings == null:
		return report(false, "Turned on after his death: the autoload Settings is missing")
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Turned on after his death: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	_use_short_time_to_die(escape)
	var heard: Array[StringName] = _signals_of(escape)
	var prompt: GrabPrompt = man.get_node(^"GrabPrompt") as GrabPrompt
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	var shown_before: bool = prompt.visible
	var death_frames: int = roundi(SHORT_TIME_TO_DIE * Engine.physics_ticks_per_second)
	var died: bool = await wait_until(func() -> bool: return &"died" in heard,
			death_frames + SETTLE_FRAMES)
	settings.set_hold_to_escape(true)
	await _after_a_drawn_frame()
	var shown_after: bool = prompt.visible
	settings.set_hold_to_escape(GameSettings.DEFAULT_HOLD_TO_ESCAPE)
	var verdict: bool = report(shown_before and died and not shown_after,
			"Turned on after his death: shown in the grab %s, died %s, shown after %s"
			% [shown_before, died, shown_after])
	bite.queue_free()
	await remove_player(man)
	return verdict


## With SHORT_TIME_TO_DIE, PAUSE_FRAMES of pause, longer than it, kill nothing: after it.
func _the_pause_stops_the_grabs_clock() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Pause in a grab: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	_use_short_time_to_die(escape)
	var heard: Array[StringName] = _signals_of(escape)
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	paused = true
	await wait_frames(PAUSE_FRAMES)
	paused = false
	var held_after_pause: bool = escape.is_held()
	var death_frames: int = roundi(SHORT_TIME_TO_DIE * Engine.physics_ticks_per_second)
	var died: bool = await wait_until(func() -> bool: return &"died" in heard,
			death_frames + SETTLE_FRAMES)
	var verdict: bool = report(held_after_pause and died,
			("Paused %d frames in a grab of %.1f s: held after %s, died within Time To Die after "
			+ "%s") % [PAUSE_FRAMES, SHORT_TIME_TO_DIE, held_after_pause, died])
	bite.queue_free()
	await remove_player(man)
	return verdict


## The stand-in prompt: hidden before the grab, shown from it with the press text.
func _the_prompt_shows_while_held_with_the_progress() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Prompt: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	var prompt: GrabPrompt = man.get_node(^"GrabPrompt") as GrabPrompt
	var label: Label = prompt.get_node(^"%Label") as Label
	var bar: ProgressBar = prompt.get_node(^"%Bar") as ProgressBar
	var hidden_before: bool = not prompt.visible
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	var shown: bool = prompt.visible and label.text == GrabPrompt.PRESS_TEXT
	for _press: int in PROMPT_PRESSES:
		await physics_frame
		stand_in.press_jump()
	await physics_frame
	await process_frame
	var expected: float = float(PROMPT_PRESSES) / escape.stats.presses_to_escape
	var bar_value: float = bar.value
	await _press_until_free(escape, stand_in)
	var hidden_after: bool = not prompt.visible
	var passed: bool = (hidden_before and shown and is_equal_approx(bar_value, expected)
			and hidden_after)
	var verdict: bool = report(passed,
			("Prompt hidden before %s, shown with \"%s\" %s, bar %.3f of %.3f after %d presses, "
			+ "hidden once free %s") % [hidden_before, label.text, shown, bar_value, expected,
			PROMPT_PRESSES, hidden_after])
	bite.queue_free()
	await remove_player(man)
	return verdict


func _the_prompt_goes_with_its_mist_when_he_dies() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Prompt at death: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	_use_short_time_to_die(escape)
	var heard: Array[StringName] = _signals_of(escape)
	var prompt: GrabPrompt = man.get_node(^"GrabPrompt") as GrabPrompt
	var parts: Array[CanvasItem] = []
	for path: NodePath in [^"%Label", ^"%Glyph", ^"%Bar", ^"%Plate"]:
		parts.append(prompt.get_node(path) as CanvasItem)
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	var all_shown: bool = parts.all(func(part: CanvasItem) -> bool: return part.is_visible_in_tree())
	var death_frames: int = roundi(SHORT_TIME_TO_DIE * Engine.physics_ticks_per_second)
	var died: bool = await wait_until(func() -> bool: return &"died" in heard,
			death_frames + SETTLE_FRAMES)
	await process_frame
	var left: int = parts.filter(func(part: CanvasItem) -> bool: return part.is_visible_in_tree()).size()
	var verdict: bool = report(all_shown and died and left == 0,
			"Prompt at death: words, key, bar and mist shown in the grab %s, died %s, %d of them left"
			% [all_shown, died, left])
	bite.queue_free()
	await remove_player(man)
	return verdict


## With SHORT_TIME_TO_DIE, at half of it his drawing is about half Depth down.
func _his_drawing_sinks_with_the_time_and_is_back_as_he_breaks_free() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Sinking: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	_use_short_time_to_die(escape)
	var full: float = (man.get_node(^"SinkingDrawing") as SinkingDrawing).depth
	var drawing: Node2D = man.get_node(^"Sprite") as Node2D
	var depth_on_free: Array[float] = []
	escape.broke_free.connect(func() -> void: depth_on_free.append(_sink_depth_of(man)))
	var start: Vector2 = man.position
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	await wait_frames(roundi(SHORT_TIME_TO_DIE * Engine.physics_ticks_per_second / 2.0))
	var half_way: float = _sink_depth_of(man) / full
	var moved: float = man.position.distance_to(start)
	var drawing_moved: bool = drawing.position != Vector2.ZERO
	await _press_until_free(escape, stand_in)
	var passed: bool = (absf(half_way - 0.5) <= SINK_TOLERANCE and moved <= HELD_DRIFT
			and not drawing_moved and depth_on_free == [0.0] and _sink_depth_of(man) == 0.0)
	var verdict: bool = report(passed,
			("Sinking: at half Time To Die %.2f of Depth down, man moved %.2f px, drawing's node "
			+ "moved %s; depth as he broke free %s") % [half_way, moved, drawing_moved,
			depth_on_free])
	bite.queue_free()
	await remove_player(man)
	return verdict


## With SHORT_TIME_TO_DIE and no presses, his drawing is the whole Depth down once he dies.
func _dead_his_drawing_is_all_the_way_down() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Sunk at death: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	_use_short_time_to_die(escape)
	var heard: Array[StringName] = _signals_of(escape)
	var full: float = (man.get_node(^"SinkingDrawing") as SinkingDrawing).depth
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	var death_frames: int = roundi(SHORT_TIME_TO_DIE * Engine.physics_ticks_per_second)
	var died: bool = await wait_until(func() -> bool: return &"died" in heard,
			death_frames + SETTLE_FRAMES)
	var depth: float = _sink_depth_of(man)
	var verdict: bool = report(died and depth == full,
			"Sunk at death: died %s, drawing %.1f px down of %.1f" % [died, depth, full])
	bite.queue_free()
	await remove_player(man)
	return verdict


## Two more bites after WATCH_FRAMES held: the first of them joins, the second can't.
func _the_demons_holding_him_sink_with_him_and_come_back_up() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Demons sinking: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	var first: Hitbox = await _bite_and_wait_for_the_grab(man)
	var first_heard: Array = _hold_log_of(first)
	await wait_frames(WATCH_FRAMES)
	var second: Hitbox = _make_bite_by(man)
	var third: Hitbox = _make_bite_by(man)
	var second_heard: Array = _hold_log_of(second)
	var third_heard: Array = _hold_log_of(third)
	second.activate()
	await wait_frames(HIT_FRAMES)
	third.activate()
	await wait_frames(HIT_FRAMES)
	await _press_until_free(escape, man.input as StandInInput)
	var joined_at: float = second_heard[0] if not second_heard.is_empty() else 0.0
	var joined_where_he_was: bool = joined_at > 0.0 and first_heard.has(joined_at)
	var both_back_up: bool = (first_heard.slice(-2) == [0.0, &"ended"]
			and second_heard.slice(-2) == [0.0, &"ended"])
	var passed: bool = joined_where_he_was and both_back_up and third_heard.is_empty()
	var verdict: bool = report(passed,
			("Demons sinking: second joined at %.3f, where the first was %s; both back at 0 before "
			+ "letting go %s; third heard %d") % [joined_at, joined_where_he_was, both_back_up,
			third_heard.size()])
	for bite: Hitbox in [first, second, third]:
		bite.queue_free()
	await remove_player(man)
	return verdict


## On the floor before the bite; GRABBED from the frame after it, playing escape on its own.
func _held_he_is_grabbed_and_shows_escape_until_he_breaks_free() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Grabbed state: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	var sprite: AnimatedSprite2D = man.get_node(^"Sprite") as AnimatedSprite2D
	# Frames escape's own clock shows each frame for, and enough to be sure it moved on once.
	var clock_frame: int = ceili(Engine.physics_ticks_per_second / ESCAPE_FPS)
	var clock_wait: int = clock_frame + SETTLE_FRAMES
	await wait_frames(SETTLE_FRAMES)
	var before: Player.State = man.get_state()
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	await physics_frame
	await process_frame
	var held_state: Player.State = man.get_state()
	var pulled: StringName = sprite.animation
	var pulled_frame: int = sprite.frame
	await wait_frames(clock_wait)
	var on_its_own: bool = (sprite.animation == ESCAPE and sprite.is_playing()
			and sprite.frame != pulled_frame)
	var pressed_on: Array[int] = []
	var swaps: Array[String] = []
	var other_hand_each: bool = true
	for press: int in STRUGGLE_PRESSES:
		# Before the second press, escape's own clock swaps hands, two frames on.
		if press == 1:
			await wait_frames(clock_frame + clock_wait)
		elif press == 2:
			await wait_frames(clock_wait)
		elif press > 2:
			await wait_frames(PRESS_GAP_FRAMES)
		# A stand-in's press counts on the physics frame it is made on, before that frame is drawn.
		await physics_frame
		var on_screen: int = sprite.frame
		stand_in.press_jump()
		await physics_frame
		var other_hand: int = RIGHT_HAND_UP if on_screen < RIGHT_HAND_UP else LEFT_HAND_UP
		other_hand_each = other_hand_each and sprite.frame == other_hand
		pressed_on.append(on_screen)
		swaps.append("%d to %d" % [on_screen, sprite.frame])
	var every_frame: bool = range(ESCAPE_FRAMES).all(
			func(frame: int) -> bool: return frame in pressed_on)
	await wait_frames(clock_wait)
	var after_presses: StringName = sprite.animation
	var still_playing: bool = sprite.is_playing()
	var still_held: bool = escape.is_held()
	var fps: float = sprite.sprite_frames.get_animation_speed(ESCAPE) if (
			sprite.sprite_frames.has_animation(ESCAPE)) else 0.0
	var loops: bool = sprite.sprite_frames.has_animation(ESCAPE) and (
			sprite.sprite_frames.get_animation_loop(ESCAPE))
	await _press_until_free(escape, stand_in)
	await physics_frame
	await process_frame
	var free_state: Player.State = man.get_state()
	var free_shown: StringName = sprite.animation
	var passed: bool = (before == Player.State.ON_FLOOR and held_state == Player.State.GRABBED
			and pulled == ESCAPE and on_its_own and other_hand_each and every_frame
			and after_presses == ESCAPE and still_playing and is_equal_approx(fps, ESCAPE_FPS)
			and loops and still_held and free_state == Player.State.ON_FLOOR
			and free_shown == &"idle")
	var verdict: bool = report(passed,
			("Grabbed state: %s before, %s held; pulled showing %s, moving on its own %s; "
			+ "presses from frame to frame %s, each to the other hand %s, on every frame %s; with "
			+ "no press showing %s, playing %s (%.0f fps, loop %s, held %s); %s free showing %s")
			% [_state_name(before), _state_name(held_state), pulled, on_its_own, swaps,
			other_hand_each, every_frame, after_presses, still_playing, fps, loops, still_held,
			_state_name(free_state), free_shown])
	bite.queue_free()
	await remove_player(man)
	return verdict


## Grabbed going up in a jump, the man is GRABBED on every frame until he lands and after it.
func _grabbed_in_the_air_he_stays_grabbed_and_lands() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Grabbed in the air: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	stand_in.hold_jump = true
	stand_in.press_jump()
	await wait_frames(RISE_FRAMES)
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	await physics_frame
	var landings: Array[int] = [0]
	man.landed.connect(func() -> void: landings[0] += 1)
	var other_states: Array[String] = []
	var landed: bool = false
	for _frame: int in MOST_FRAMES:
		if man.get_state() != Player.State.GRABBED:
			other_states.append(_state_name(man.get_state()))
		if landed:
			break
		landed = man.is_on_floor()
		await physics_frame
	await wait_frames(SETTLE_FRAMES)
	var still_grabbed: bool = man.get_state() == Player.State.GRABBED
	var passed: bool = landed and other_states.is_empty() and still_grabbed and landings[0] == 1
	var verdict: bool = report(passed,
			("Grabbed in the air: landed %s, other states %s, grabbed after landing %s, landings "
			+ "heard %d") % [landed, other_states, still_grabbed, landings[0]])
	bite.queue_free()
	await remove_player(man)
	return verdict


## Held still as Velvet holds him while she talks, the man stays on the floor, standing idle.
func _held_still_by_something_else_he_is_not_grabbed() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Held still: the man never landed")
	var sprite: AnimatedSprite2D = man.get_node(^"Sprite") as AnimatedSprite2D
	man.hold_still()
	await wait_frames(SETTLE_FRAMES)
	await process_frame
	var state: Player.State = man.get_state()
	var shown: StringName = sprite.animation
	man.let_go()
	var passed: bool = state == Player.State.ON_FLOOR and shown == &"idle"
	var verdict: bool = report(passed, "Held still: %s, showing %s" % [_state_name(state), shown])
	await remove_player(man)
	return verdict


## Grabbed on the floor and lifted LIFT px, as when a lunge grabs him at the top of a jump.
func _grabbed_high_up_he_falls_slowly() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Grabbed high up: the man never landed")
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	await physics_frame
	man.position.y -= LIFT
	var fastest: float = 0.0
	var frames: int = 0
	var landed: bool = false
	for _frame: int in MOST_FRAMES:
		await physics_frame
		frames += 1
		fastest = maxf(fastest, man.velocity.y)
		if man.is_on_floor():
			landed = true
			break
	var top_speed: float = man.stats.grabbed_fall_speed
	var least_frames: int = floori(LIFT / top_speed * Engine.physics_ticks_per_second)
	var passed: bool = landed and fastest <= top_speed + 0.01 and frames >= least_frames
	var verdict: bool = report(passed,
			("Grabbed %.0f px up: fell at up to %.0f px/s (Grabbed Fall Speed %.0f), landed %s after "
			+ "%d frames (at least %d)") % [LIFT, fastest, top_speed, landed, frames, least_frames])
	bite.queue_free()
	await remove_player(man)
	return verdict


## With Hold To Escape on and the game camera.
func _holding_to_escape_plays_escape_and_shakes_nothing() -> bool:
	var settings: GameSettings = _autoload_settings()
	if settings == null:
		return report(false, "Holding to escape: the autoload Settings is missing")
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Holding to escape: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	settings.set_hold_to_escape(true)
	var sprite: AnimatedSprite2D = man.get_node(^"Sprite") as AnimatedSprite2D
	var camera: GameCamera = CAMERA_SCENE.instantiate() as GameCamera
	camera.player = man
	root.add_child(camera)
	# The camera's impacts start listening at the end of its first frame.
	await process_frame
	var shake: CameraShake = camera.get_node(^"CameraShake") as CameraShake
	var heard: Array[bool] = []
	escape.struggled.connect(func(pressed: bool) -> void: heard.append(pressed))
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	await physics_frame
	stand_in.hold_jump = true
	stand_in.press_jump()
	var clock_frame: int = ceili(Engine.physics_ticks_per_second / ESCAPE_FPS)
	var frames_held: int = 2 * clock_frame + SETTLE_FRAMES
	var shown: Array[int] = []
	var one_on_each: bool = true
	var playing: bool = true
	for _frame: int in frames_held:
		await physics_frame
		playing = playing and sprite.animation == ESCAPE and sprite.is_playing()
		if shown.is_empty():
			shown.append(sprite.frame)
		elif sprite.frame != shown.back():
			one_on_each = one_on_each and sprite.frame == posmod(shown.back() + 1, ESCAPE_FRAMES)
			shown.append(sprite.frame)
	var by_its_clock: bool = (one_on_each and shown.size() >= 2
			and shown.size() - 1 <= ceili(float(frames_held) / clock_frame))
	var still_held: bool = escape.is_held()
	var trauma: float = shake.get_trauma()
	stand_in.hold_jump = false
	var only_holding: bool = not heard.is_empty() and not heard.has(true)
	var passed: bool = (still_held and playing and by_its_clock and only_holding
			and is_zero_approx(trauma))
	var verdict: bool = report(passed,
			("Holding to escape for %d frames: held %s, escape playing %s, frames %s moved by its "
			+ "clock only %s, heard as holding only %s (%d times), trauma at the end %.3f")
			% [frames_held, still_held, playing, shown, by_its_clock, only_holding, heard.size(),
			trauma])
	settings.set_hold_to_escape(GameSettings.DEFAULT_HOLD_TO_ESCAPE)
	camera.queue_free()
	bite.queue_free()
	await remove_player(man)
	return verdict


## Dead from something else while held, as on the lethal spikes, which call die().
func _dead_from_something_else_while_held_he_cannot_break_free() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Dead while held: the man never landed")
	var stand_in: StandInInput = man.input as StandInInput
	var escape: GrabEscape = _escape_of(man)
	var hurtbox: Hurtbox = man.get_node(^"Hurtbox") as Hurtbox
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	var struggles: Array[bool] = []
	var ends: Array[String] = []
	escape.struggled.connect(func(pressed: bool) -> void: struggles.append(pressed))
	escape.broke_free.connect(func() -> void: ends.append("broke free"))
	escape.died.connect(func() -> void: ends.append("died"))
	man.die()
	for _press: int in escape.stats.presses_to_escape + SETTLE_FRAMES:
		await physics_frame
		stand_in.press_jump()
		await wait_frames(PRESS_GAP_FRAMES)
	var state: Player.State = man.get_state()
	var closed: bool = not hurtbox.takes_hits() and not hurtbox.is_invulnerable()
	var passed: bool = (struggles.is_empty() and ends.size() == 1 and ends[0] == "died"
			and state == Player.State.GRABBED and not escape.is_held() and closed)
	var verdict: bool = report(passed,
			("Dead while held: struggles heard %s, the grab ended %s, %s, held %s, Hurtbox closed "
			+ "%s") % [struggles, ends, _state_name(state), escape.is_held(), closed])
	bite.queue_free()
	await remove_player(man)
	return verdict


## A dog and a man falling side by side, with no floor near: its bite hurts and throws him, and one
## that would leave him with no SP leaves him alive.
func _bitten_by_a_dog_in_a_fall_he_is_thrown_and_not_held() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Dog in a fall: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	man.soul_points.take_damage(man.soul_points.get_sp() - 1.0)
	man.position.y = -FALL_HEIGHT
	var dog: Demon = _dog_at(Vector2(-DOG_GAP, -FALL_HEIGHT))
	dog._attack = dog.stats.attacks[0]
	var held: bool = false
	var thrown: bool = false
	for _frame: int in WATCH_FRAMES:
		if dog.get_state() != Demon.State.LUNGE:
			dog.change_state(Demon.State.LUNGE)
		await physics_frame
		held = held or escape.is_held()
		thrown = thrown or man.velocity.x > 0.0
	var passed: bool = not held and thrown and not man.is_dead()
	var verdict: bool = report(passed, "Bitten by a dog in a fall: held %s, thrown %s, dead %s"
			% [held, thrown, man.is_dead()])
	dog.queue_free()
	await remove_player(man)
	return verdict


## Grabbed high up, he starts to sink, and his time to run, only with his feet on the floor.
func _grabbed_in_the_air_he_sinks_only_once_he_lands() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Sinking in the air: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	var sunk: Array[float] = [0.0]
	escape.sink_changed.connect(func(sink: float) -> void: sunk[0] = sink)
	man.position.y = -LIFT
	await physics_frame
	var bite: Hitbox = await _bite_and_wait_for_the_grab(man)
	var held: bool = escape.is_held()
	var most_in_the_air: float = 0.0
	var frames_in_the_air: int = 0
	while not man.is_on_floor() and frames_in_the_air < MOST_FRAMES:
		most_in_the_air = maxf(most_in_the_air, sunk[0])
		frames_in_the_air += 1
		await physics_frame
	await wait_frames(WATCH_FRAMES)
	var passed: bool = held and frames_in_the_air > SETTLE_FRAMES and most_in_the_air == 0.0 \
			and sunk[0] > 0.0
	var verdict: bool = report(passed,
			"Grabbed in the air: held %s, %d frames in the air, sunk %.3f there and %.3f on the floor"
			% [held, frames_in_the_air, most_in_the_air, sunk[0]])
	bite.queue_free()
	await remove_player(man)
	return verdict


## Two dogs on top of each other bite him: one holds him and stands still, sunk only on the floor.
func _the_dog_holding_him_stands_still_on_the_floor() -> bool:
	var man: Player = await _low_sp_man()
	if man == null:
		return report(false, "Dogs standing still: the man never landed")
	var escape: GrabEscape = _escape_of(man)
	var dogs: Array[Demon] = [_dog_at(Vector2(-DOG_GAP, START.y)),
			_dog_at(Vector2(-DOG_GAP - DOGS_APART, START.y))]
	await wait_frames(SETTLE_FRAMES)
	for dog: Demon in dogs:
		var teeth: Hitbox = dog.get_node(^"%Hitbox")
		teeth.damage = BITE_DAMAGE
		escape.hurtbox.hit_received.emit(teeth)
	var holders: int = escape.get_holders().size()
	var from: float = dogs[0].position.x
	var moved: float = 0.0
	var sunk_dog: Array[float] = [0.0]
	(dogs[0].get_node(^"%Hitbox") as Hitbox).hold_sink_changed.connect(
			func(sink: float) -> void: sunk_dog[0] = sink)
	for _frame: int in WATCH_FRAMES:
		await physics_frame
		moved = maxf(moved, absf(dogs[0].position.x - from))
	var sunk_on_the_floor: float = sunk_dog[0]
	dogs[0].position.y = -LIFT
	await wait_frames(SETTLE_FRAMES)
	var passed: bool = holders == 1 and moved <= HELD_DRIFT and sunk_on_the_floor > 0.0 \
			and sunk_dog[0] == 0.0
	var verdict: bool = report(passed,
			"Two dogs bite him from one side: %d holding, moved %.1f px, one sunk %.3f on the floor and %.3f lifted"
			% [holders, moved, sunk_on_the_floor, sunk_dog[0]])
	for dog: Demon in dogs:
		dog.queue_free()
	await remove_player(man)
	return verdict


func _dog_at(where: Vector2) -> Demon:
	var dog: Demon = DOG_SCENE.instantiate() as Demon
	dog.stats = DOG_STATS.duplicate()
	dog.position = where
	root.add_child(dog)
	return dog


func _state_name(state: Player.State) -> String:
	return str(Player.State.find_key(state))


## A man on the floor, with a stand-in input and SP below Low Threshold; null if he never lands.
func _low_sp_man() -> Player:
	var man: Player = await spawn_on_floor(START)
	if man == null:
		return null
	put_a_stand_in(man)
	man.soul_points.take_damage(DAMAGE_TO_LOW)
	return man


## A bite on the man's left, on, and waits for it to grab him.
func _bite_and_wait_for_the_grab(man: Player) -> Hitbox:
	var bite: Hitbox = _make_bite_by(man)
	bite.activate()
	await wait_until(_escape_of(man).is_held, HIT_FRAMES)
	return bite


## A bite on the man's left, still off.
func _make_bite_by(man: Player) -> Hitbox:
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = BITE_SIZE
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = rectangle
	shape.position = Vector2(0.0, -BITE_SIZE.y / 2.0)
	var bite: Hitbox = HITBOX_SCENE.instantiate() as Hitbox
	bite.add_child(shape)
	bite.position = man.position + Vector2(-BITE_OFFSET, 0.0)
	bite.damage = BITE_DAMAGE
	bite.knockback_distance = BITE_DISTANCE
	bite.knockback_height = BITE_HEIGHT
	root.add_child(bite)
	return bite


## Turns the bite off and on again, so it can land once more.
func _bite_again(bite: Hitbox) -> void:
	bite.deactivate()
	bite.activate()


## The frames the bite lands on from now on, one entry each.
func _landings_of(bite: Hitbox) -> Array[int]:
	var landings: Array[int] = []
	bite.hit_landed.connect(
			func(_hurtbox: Hurtbox) -> void: landings.append(Engine.get_physics_frames()))
	return landings


## Presses Jump on each physics frame until the man is free, and gives the presses that took.
func _press_until_free(escape: GrabEscape, stand_in: StandInInput) -> int:
	var presses: int = 0
	for _frame: int in MOST_FRAMES:
		await physics_frame
		if not escape.is_held():
			break
		stand_in.press_jump()
		presses += 1
	return presses


## Gives the grab its own copy of Stats with SHORT_TIME_TO_DIE, so the .tres stays as it is.
func _use_short_time_to_die(escape: GrabEscape) -> void:
	escape.stats = escape.stats.duplicate() as GrabStats
	escape.stats.time_to_die = SHORT_TIME_TO_DIE


## How far the bite hears the man sink, each time, and &"ended" when it lets him go, in order.
func _hold_log_of(bite: Hitbox) -> Array:
	var heard: Array = []
	bite.hold_sink_changed.connect(func(sink: float) -> void: heard.append(sink))
	bite.hold_ended.connect(func(_freed: Hurtbox) -> void: heard.append(&"ended"))
	return heard


## The names of the grab's signals, in the order they come from now on.
func _signals_of(escape: GrabEscape) -> Array[StringName]:
	var heard: Array[StringName] = []
	escape.grabbed.connect(func() -> void: heard.append(&"grabbed"))
	escape.broke_free.connect(func() -> void: heard.append(&"broke_free"))
	escape.died.connect(func() -> void: heard.append(&"died"))
	return heard


## World px the man's drawing is down now: its shader's px, in the drawing's own px.
func _sink_depth_of(man: Player) -> float:
	var drawing: CanvasItem = man.get_node(^"Sprite") as CanvasItem
	var own_px: float = float((drawing.material as ShaderMaterial).get_shader_parameter(
			SinkingDrawing.DEPTH_PARAMETER))
	return own_px * absf(drawing.get_global_transform().get_scale().y)


func _escape_of(man: Player) -> GrabEscape:
	return man.get_node(^"GrabEscape") as GrabEscape


## The text of the man's grab prompt.
func _prompt_label_of(man: Player) -> Label:
	return (man.get_node(^"GrabPrompt") as GrabPrompt).get_node(^"%Label") as Label


## Waits until a frame has been drawn since now.
func _after_a_drawn_frame() -> void:
	await process_frame
	await process_frame


## The autoload Settings, where the grab reads Hold To Escape; null if it is missing.
func _autoload_settings() -> GameSettings:
	return root.get_node_or_null(^"Settings") as GameSettings


## A settings node of the test's own, on TEST_PATH, ready.
func _new_settings() -> GameSettings:
	var settings: GameSettings = SETTINGS_SCRIPT.new() as GameSettings
	settings.path = TEST_PATH
	root.add_child(settings)
	await process_frame
	return settings


func _delete_test_file() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func _crucifix_of(man: Player) -> Crucifix:
	return man.get_node(^"Crucifix") as Crucifix


func _hurtbox_of(man: Player) -> Hurtbox:
	return man.get_node(^"Hurtbox") as Hurtbox
