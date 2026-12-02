# Checks the soul bar (SoulHud) against a real player and his crucifix: the bar fills with his SP, from
# 0 to the most; the aura moves at its frames per second; the cross is gold while the crucifix may go
# up, blue with the seconds left while it cools down, and gold again once it is full; darkened, and not
# ready, while something keeps the crucifix down, as the lesson does until it is taught; once the
# crucifix is lost, the placeholder takes its place; and the bar, hidden by name, fades in only once
# every name has let it go.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_soul_hud.gd
extends "res://tests/support/player_test.gd"

const HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const FLOOR_START: Vector2 = Vector2(0.0, 0.0)
## SP taken off the man for the bar's check.
const DAMAGE: float = 40.0
## Frames after a change for what follows from it to have happened.
const SETTLE_FRAMES: int = 3
## Frames past the use time for the crucifix to go up and run out.
const USE_MARGIN_FRAMES: int = 60
## Frames the aura is watched for, a second at 60 fps.
const AURA_FRAMES: int = 60
## Who keeps the crucifix down in the check of the darkened cross.
const BLOCKER: StringName = &"test"
## How far the pulse's largest scale may be from Refuse Pulse Scale, as a factor, and how far the cross's
## centre may move meanwhile, in px: a frame may fall just off the peak.
const PULSE_TOLERANCE: float = 0.02


func _initialize() -> void:
	make_platform(-2000.0, 2000.0)
	var player: Player = await spawn_on_floor(FLOOR_START)
	if player == null:
		finish([report(false, "The player never landed")])
		return
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	var hud: SoulHud = HUD_SCENE.instantiate() as SoulHud
	hud.player = player
	hud.crucifix = crucifix
	root.add_child(hud)
	await process_frame
	var results: Array[bool] = []
	results.append(_the_bar_follows_his_sp(hud, player.soul_points))
	results.append(await _the_aura_moves_at_its_fps(hud))
	results.append(await _the_cross_shows_the_cooldown(hud, crucifix, put_a_stand_in(player)))
	results.append(await _a_blocked_crucifix_darkens_the_cross(hud, crucifix))
	results.append(await _a_refusal_while_blocked_pulses_the_cross(hud, crucifix))
	# Before the crucifix is lost: the bar made in this case needs it whole.
	results.append(await _it_fades_in_once_all_that_hide_it_let_go(hud, player, crucifix))
	results.append(await _a_lost_crucifix_leaves_the_placeholder(hud, crucifix))
	hud.queue_free()
	await remove_player(player)
	finish(results)


func _the_bar_follows_his_sp(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var full: float = hud.get_fill_ratio()
	soul_points.take_damage(DAMAGE)
	var hurt: float = hud.get_fill_ratio()
	var expected: float = soul_points.get_sp() / soul_points.get_max_sp()
	return report(is_equal_approx(full, 1.0) and is_equal_approx(hurt, expected),
			"Bar: full %.3f (1), after %d SP of damage %.3f (%.3f)" % [full, DAMAGE, hurt, expected])


func _the_aura_moves_at_its_fps(hud: SoulHud) -> bool:
	var aura: TextureRect = hud.get_node(^"%Aura") as TextureRect
	var changes: int = 0
	var last: Texture2D = aura.texture
	for _frame: int in AURA_FRAMES:
		await process_frame
		if aura.texture != last:
			changes += 1
			last = aura.texture
	var expected: int = roundi(hud.aura_fps * AURA_FRAMES / 60.0)
	return report(absi(changes - expected) <= 1,
			"Aura: %d drawings in a second (%d)" % [changes, expected])


func _the_cross_shows_the_cooldown(hud: SoulHud, crucifix: Crucifix, stand_in: StandInInput) -> bool:
	var gold_before: bool = hud.is_cross_ready() and hud.get_cooldown_text().is_empty()
	# A press counts on the physics frame it is made in, so it is made right after one.
	await physics_frame
	stand_in.crucifix_held = true
	var cooling: bool = await wait_until(func() -> bool: return crucifix.get_phase() == Crucifix.Phase.COOLDOWN,
			crucifix.stats.get_max_use_frames() + USE_MARGIN_FRAMES)
	stand_in.crucifix_held = false
	await process_frame
	var seconds: String = str(ceili(crucifix.get_cooldown_left()))
	var text: String = hud.get_cooldown_text()
	var blue: bool = not hud.is_cross_ready()
	var ready_again: bool = await wait_until(func() -> bool: return crucifix.get_phase() == Crucifix.Phase.READY,
			crucifix.stats.get_cooldown_frames() + SETTLE_FRAMES)
	await process_frame
	var gold_after: bool = hud.is_cross_ready() and hud.get_cooldown_text().is_empty()
	return report(gold_before and cooling and blue and text == seconds and ready_again and gold_after,
			"Cross: gold before %s; cooling %s, blue %s, text \"%s\" (\"%s\"); full again %s, gold %s"
			% [gold_before, cooling, blue, text, seconds, ready_again, gold_after])


func _a_blocked_crucifix_darkens_the_cross(hud: SoulHud, crucifix: Crucifix) -> bool:
	var cross: TextureRect = hud.get_node(^"%Cross") as TextureRect
	crucifix.block(BLOCKER)
	await process_frame
	var tint: Color = cross.modulate
	var dark: bool = cross.visible and cross.texture == hud.cross_ready and tint == hud.blocked_tint
	var not_ready: bool = not hud.is_cross_ready()
	crucifix.unblock(BLOCKER)
	await process_frame
	var lit: bool = cross.modulate == Color.WHITE and hud.is_cross_ready()
	return report(dark and not_ready and lit,
			"Blocked crucifix: gold cross tinted %s (%s), darkened %s, not ready %s; unblocked, lit and ready %s"
			% [tint, hud.blocked_tint, dark, not_ready, lit])


## A press refused while something keeps the crucifix down pulses the dark cross, about its centre, and
## it comes back to its size; a refusal with the crucifix free, as in the cooldown, leaves it as it is.
func _a_refusal_while_blocked_pulses_the_cross(hud: SoulHud, crucifix: Crucifix) -> bool:
	var cross: TextureRect = hud.get_node(^"%Cross") as TextureRect
	var rest: Vector2 = cross.scale
	var centre: Vector2 = cross.get_global_rect().get_center()
	crucifix.refused.emit()
	await wait_frames(SETTLE_FRAMES)
	var free_scale: Vector2 = cross.scale
	crucifix.block(BLOCKER)
	await process_frame
	crucifix.refused.emit()
	var largest: float = 1.0
	var worst_drift: float = 0.0
	for frame: int in ceili(hud.refuse_pulse_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES:
		await process_frame
		largest = maxf(largest, cross.scale.x / rest.x)
		worst_drift = maxf(worst_drift, cross.get_global_rect().get_center().distance_to(centre))
	var back: Vector2 = cross.scale
	crucifix.unblock(BLOCKER)
	await process_frame
	return report(free_scale == rest and absf(largest - hud.refuse_pulse_scale) <= PULSE_TOLERANCE
			and worst_drift < PULSE_TOLERANCE and back == rest,
			("Refused press: free, the cross stays at %s (rest %s); blocked, it grows %.2f times (pulse %.2f),"
			+ " its centre at most %.1f px off, and comes back to %s") % [free_scale, rest, largest,
			hud.refuse_pulse_scale, worst_drift, back])


func _a_lost_crucifix_leaves_the_placeholder(hud: SoulHud, crucifix: Crucifix) -> bool:
	var before: bool = hud.is_placeholder_shown()
	crucifix.lose()
	await wait_frames(SETTLE_FRAMES)
	await process_frame
	var cross: TextureRect = hud.get_node(^"%Cross") as TextureRect
	return report(not before and hud.is_placeholder_shown() and not cross.visible,
			"Lost crucifix: placeholder before %s, after %s, cross still shown %s"
			% [before, hud.is_placeholder_shown(), cross.visible])


## What hides the bar does so by name, and it fades in over Fade In Time only once every name has let it
## go; a name never held changes nothing; a hold while it fades hides it again at once; with Fade In
## Time at 0 it shows at once; and a hold let go before the bar is ready leaves it showing.
func _it_fades_in_once_all_that_hide_it_let_go(hud: SoulHud, player: Player, crucifix: Crucifix) -> bool:
	var fade_frames: int = roundi(hud.fade_in_time * Engine.physics_ticks_per_second)
	hud.hold_hidden(&"first")
	hud.hold_hidden(&"second")
	hud.release_hidden(&"first")
	hud.release_hidden(&"never_held")
	await wait_frames(SETTLE_FRAMES)
	var one_left: float = hud.get_opacity()
	hud.release_hidden(&"second")
	await wait_frames(floori(fade_frames / 2.0))
	var half_way: float = hud.get_opacity()
	hud.hold_hidden(&"first")
	var held_again: float = hud.get_opacity()
	hud.release_hidden(&"first")
	await wait_frames(fade_frames + SETTLE_FRAMES)
	var shown: float = hud.get_opacity()
	var fade_time: float = hud.fade_in_time
	hud.fade_in_time = 0.0
	hud.hold_hidden(&"first")
	hud.release_hidden(&"first")
	await wait_frames(SETTLE_FRAMES)
	var at_once: float = hud.get_opacity()
	hud.fade_in_time = fade_time
	var early: SoulHud = HUD_SCENE.instantiate() as SoulHud
	early.player = player
	early.crucifix = crucifix
	early.hold_hidden(&"first")
	early.release_hidden(&"first")
	root.add_child(early)
	await process_frame
	var early_shown: float = early.get_opacity()
	early.queue_free()
	await process_frame
	return report(fade_frames > 0 and one_left == 0.0 and half_way > 0.2 and half_way < 0.8
			and held_again == 0.0 and shown >= 0.99 and at_once >= 0.99 and early_shown >= 0.99,
			("Hidden by name: one name left %.2f; half way through the fade %.2f; held again %.2f; faded in"
			+ " %.2f; with no fade %.2f; let go before ready %.2f") % [one_left, half_way, held_again, shown,
			at_once, early_shown])
