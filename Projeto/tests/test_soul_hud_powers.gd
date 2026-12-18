# Checks the power slot with the upgrades: the charm in its colour and its recharge, and the swap's arrows with their keys.
extends "res://tests/support/player_test.gd"

const HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const FLOOR_Y: float = 600.0
const SETTLE_FRAMES: int = 3

var _progress: GameProgress


func _initialize() -> void:
	await process_frame
	make_platform(0.0, 1900.0, FLOOR_Y)
	_progress = root.get_node(^"GameState") as GameProgress
	_progress.reset()
	_progress.grant_upgrade(Charm.UPGRADE)
	var player: Player = await spawn_on_floor(Vector2(400.0, FLOOR_Y))
	(player.get_node(^"Crucifix") as Crucifix).lose()
	var stand_in: StandInInput = put_a_stand_in(player)
	var hud: SoulHud = HUD_SCENE.instantiate() as SoulHud
	hud.player = player
	root.add_child(hud)
	await wait_frames(SETTLE_FRAMES)
	var results: Array[bool] = []
	results.append(_the_charm_shows_ready_with_no_arrows(hud))
	results.append(_the_keys_hide_with_one_power(hud))
	results.append(await _the_slot_counts_the_charm_s_recharge_down(hud, player, stand_in))
	results.append(await _with_the_stomach_too_the_arrows_show_and_swap(hud, stand_in))
	results.append(_over_each_arrow_its_key(hud))
	hud.queue_free()
	await remove_player(player)
	_progress.reset()
	finish(results)


func _the_charm_shows_ready_with_no_arrows(hud: SoulHud) -> bool:
	var arrows: bool = _arrows_shown(hud)
	var pink: bool = _diamond(hud).color == hud.charm_ready_color
	var drawing: bool = hud.charm_icon != null and hud.get_power_icon() == hud.charm_icon
	var mark: bool = (hud.get_node(^"Art/Placeholder/Mark") as CanvasItem).visible
	return report(hud.is_placeholder_shown() and pink and drawing and not mark and not arrows
			and hud.get_cooldown_text().is_empty(),
			"Only the charm: slot shown %s, in its colour %s, its drawing %s, '?' shown %s, arrows shown %s"
			% [hud.is_placeholder_shown(), pink, drawing, mark, arrows])


func _the_slot_counts_the_charm_s_recharge_down(hud: SoulHud, player: Player, stand_in: StandInInput) -> bool:
	var charm: Charm = player.get_node(^"Charm") as Charm
	await _press_crucifix(stand_in)
	var counting: String = hud.get_cooldown_text()
	var want: String = str(ceili(charm.get_recharge_left()))
	var grey: bool = _diamond(hud).color != hud.charm_ready_color
	var cyan: bool = hud.charm_waiting_icon != null and hud.get_power_icon() == hud.charm_waiting_icon
	return report(not counting.is_empty() and counting == want and grey and cyan,
			"Charmed: slot says '%s' (%s s left), grey %s, cyan drawing %s" % [counting, want, grey, cyan])


## The stomach comes active: arrows show; Next brings the charm back with its recharge, Previous the stomach.
func _with_the_stomach_too_the_arrows_show_and_swap(hud: SoulHud, stand_in: StandInInput) -> bool:
	_progress.grant_upgrade(Stomach.UPGRADE)
	await wait_frames(SETTLE_FRAMES)
	var arrows: bool = _arrows_shown(hud)
	var red: bool = _diamond(hud).color == hud.stomach_ready_color and hud.get_cooldown_text().is_empty()
	stand_in.press_power(1)
	await wait_frames(SETTLE_FRAMES)
	var right_lit: bool = _lit(hud.get_node(^"%RightArrow"), hud)
	var charm_back: bool = _progress.active_power == Charm.UPGRADE and not hud.get_cooldown_text().is_empty()
	stand_in.press_power(-1)
	await wait_frames(SETTLE_FRAMES)
	var left_lit: bool = _lit(hud.get_node(^"%LeftArrow"), hud)
	var stomach_back: bool = _diamond(hud).color == hud.stomach_ready_color
	await wait_frames(ceili(hud.swap_flash_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	var white: bool = (hud.get_node(^"%LeftArrow") as CanvasItem).modulate == Color.WHITE \
			and (hud.get_node(^"%RightArrow") as CanvasItem).modulate == Color.WHITE
	return report(arrows and red and right_lit and charm_back and left_lit and stomach_back and white,
			("Both: arrows %s, the stomach ready %s; Next lights the right arrow %s, the charm back with "
			+ "its seconds %s; Previous lights the left %s, the stomach back %s; both white after %s")
			% [arrows, red, right_lit, charm_back, left_lit, stomach_back, white])


func _the_keys_hide_with_one_power(hud: SoulHud) -> bool:
	var shown: bool = _key(hud, "PreviousKey").is_visible_in_tree() or _key(hud, "NextKey").is_visible_in_tree()
	return report(not shown, "Only the charm: a swap key shown %s" % shown)


## Over the left arrow the Previous Power key, over the right one the Next Power key, as the profile has them.
func _over_each_arrow_its_key(hud: SoulHud) -> bool:
	var previous: PromptGlyph = _key(hud, "PreviousKey")
	var next: PromptGlyph = _key(hud, "NextKey")
	var expected: Array[String] = [PromptGlyph.key_text(&"power_previous"), PromptGlyph.key_text(&"power_next")]
	var shown: bool = previous.is_visible_in_tree() and next.is_visible_in_tree()
	var left_ok: bool = previous.get_parent() == hud.get_node(^"%LeftArrow")
	var over: bool = left_ok and next.get_parent() == hud.get_node(^"%RightArrow")
	return report(shown and over and previous.get_text() == expected[0] and next.get_text() == expected[1],
			"Two powers: keys shown %s, each over its arrow %s, reading %s and %s (%s expected)"
			% [shown, over, previous.get_text(), next.get_text(), expected])


func _key(hud: SoulHud, key: String) -> PromptGlyph:
	return hud.get_node("%" + key) as PromptGlyph


func _press_crucifix(stand_in: StandInInput) -> void:
	stand_in.crucifix_held = true
	await wait_frames(SETTLE_FRAMES)
	stand_in.crucifix_held = false
	await process_frame


func _arrows_shown(hud: SoulHud) -> bool:
	return (hud.get_node(^"%LeftArrow") as CanvasItem).visible and (hud.get_node(^"%RightArrow") as CanvasItem).visible


## Still tinted towards the flash colour: not back to white yet.
func _lit(arrow: CanvasItem, hud: SoulHud) -> bool:
	return arrow.modulate != Color.WHITE and arrow.modulate.b < 1.0 and hud.swap_flash_color.b < 1.0


func _diamond(hud: SoulHud) -> ColorRect:
	return hud.get_node(^"Art/Placeholder/Diamond") as ColorRect
