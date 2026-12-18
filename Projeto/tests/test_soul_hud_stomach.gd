# Checks the soul bar with the demon's stomach: the extra SP apart from the bar, and digestion in the empty slot.
extends "res://tests/support/player_test.gd"

const HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const IMP_SCENE: PackedScene = preload("res://scenes/characters/demon/imp/imp.tscn")
const FLOOR_Y: float = 600.0
const MAN_X: float = 400.0
## An imp within the bite's reach ahead of him.
const IMP_GAP: float = 60.0
const SETTLE_FRAMES: int = 3
## A short digestion, so the case does not wait the file's 20 s.
const SHORT_DIGEST: float = 1.0
## How far a width or a share may be from the expected one.
const TOLERANCE: float = 0.01

var _progress: GameProgress


func _initialize() -> void:
	await process_frame
	make_platform(0.0, 1900.0, FLOOR_Y)
	_progress = root.get_node(^"GameState") as GameProgress
	_progress.reset()
	_progress.grant_upgrade(Stomach.UPGRADE)
	var player: Player = await spawn_on_floor(Vector2(MAN_X, FLOOR_Y))
	(player.get_node(^"Crucifix") as Crucifix).lose()
	player.face(1.0)
	var stand_in: StandInInput = put_a_stand_in(player)
	var hud: SoulHud = HUD_SCENE.instantiate() as SoulHud
	hud.player = player
	root.add_child(hud)
	await wait_frames(SETTLE_FRAMES)
	var results: Array[bool] = []
	results.append(_before_eating_the_slot_is_ready_and_no_extra_shows(hud))
	results.append(_the_extra_is_apart_from_the_bar_at_its_scale(hud, player.soul_points))
	results.append(await _the_slot_counts_digestion_down(hud, player, stand_in))
	hud.queue_free()
	await remove_player(player)
	_progress.reset()
	finish(results)


func _before_eating_the_slot_is_ready_and_no_extra_shows(hud: SoulHud) -> bool:
	var extra: Control = hud.get_node(^"%ExtraBar")
	var diamond: ColorRect = hud.get_node(^"Art/Placeholder/Diamond")
	var mark: CanvasItem = hud.get_node(^"Art/Placeholder/Mark")
	var icon_ready: bool = hud.stomach_icon != null and hud.get_power_icon() == hud.stomach_icon
	var passed: bool = not extra.visible and hud.is_placeholder_shown() and not mark.visible \
			and diamond.color == hud.stomach_ready_color and hud.get_cooldown_text().is_empty() and icon_ready
	return report(passed, "With the stomach, before a meal: extra shown %s, slot shown %s, '?' shown %s, ready %s, its drawing %s"
			% [extra.visible, hud.is_placeholder_shown(), mark.visible, diamond.color == hud.stomach_ready_color,
			icon_ready])


## 25 extra SP over 100 Max SP: a quarter of the bar's width, past its end with a gap; hits take it first.
func _the_extra_is_apart_from_the_bar_at_its_scale(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var extra: Control = hud.get_node(^"%ExtraBar")
	var back: Control = hud.get_node(^"%BarBack")
	soul_points.feed()
	var width: float = back.size.x * soul_points.stats.extra_max / soul_points.stats.max_sp
	var shown: bool = extra.visible and absf(extra.size.x - width) <= TOLERANCE \
			and absf(extra.get_fill_ratio() - 1.0) <= TOLERANCE
	var apart: bool = extra.position.x > back.position.x + back.size.x
	soul_points.take_damage(15.0)
	var after_hit: float = extra.get_fill_ratio()
	var bar_kept: bool = is_equal_approx(hud.get_fill_ratio(), 1.0)
	soul_points.take_damage(10.0)
	var gone: bool = not extra.visible
	return report(shown and apart and absf(after_hit - 0.4) <= TOLERANCE and bar_kept and gone,
			"Extra: %.2f px wide (%.2f expected), apart %s; after 15 of damage %.2f lit, bar full %s; spent, hidden %s"
			% [extra.size.x, width, apart, after_hit, bar_kept, gone])


func _the_slot_counts_digestion_down(hud: SoulHud, player: Player, stand_in: StandInInput) -> bool:
	var stomach: Stomach = player.get_node(^"Stomach") as Stomach
	stomach.stats = stomach.stats.duplicate() as StomachStats
	stomach.stats.digest_time = SHORT_DIGEST
	var imp: Imp = IMP_SCENE.instantiate() as Imp
	imp.get_node(^"OnScreen").free()
	imp.position = Vector2(MAN_X + IMP_GAP, FLOOR_Y)
	root.add_child(imp)
	await wait_frames(SETTLE_FRAMES)
	stand_in.crucifix_held = true
	await wait_frames(SETTLE_FRAMES)
	stand_in.crucifix_held = false
	await process_frame
	var animation: PlayerAnimation = player.get_node(^"PlayerAnimation") as PlayerAnimation
	var sprite: AnimatedSprite2D = player.get_node(^"Sprite") as AnimatedSprite2D
	var eats: bool = animation.is_eating() and sprite.animation == PlayerAnimation.EAT
	var diamond: ColorRect = hud.get_node(^"Art/Placeholder/Diamond")
	var counting: String = hud.get_cooldown_text()
	var grey: bool = diamond.color != hud.stomach_ready_color
	var cyan: bool = hud.stomach_waiting_icon != null and hud.get_power_icon() == hud.stomach_waiting_icon
	await wait_frames(stomach.stats.get_bite_frames() + SETTLE_FRAMES)
	var ate: bool = not animation.is_eating() and sprite.animation != PlayerAnimation.EAT
	await wait_frames(stomach.stats.get_digest_frames() + SETTLE_FRAMES)
	await process_frame
	var ready: bool = hud.get_cooldown_text().is_empty() and diamond.color == hud.stomach_ready_color \
			and hud.get_power_icon() == hud.stomach_icon
	for child: Node in root.get_children():
		if child is Coin:
			child.queue_free()
	return report(counting == "1" and grey and cyan and eats and ate and ready,
			"Ate: plays eat %s, done after the bite %s; slot says '%s', grey %s, cyan drawing %s; digested, ready again %s"
			% [eats, ate, counting, grey, cyan, ready])
