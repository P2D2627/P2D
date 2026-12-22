extends "res://tests/support/player_test.gd"

const ASMODEUS_SCENE: PackedScene = preload("res://scenes/characters/demon/asmodeus.tscn")
const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")
const DrawOrder := preload("res://tests/support/draw_order.gd")
const WATCH_FRAMES: int = 180
## Her aura is her own pink; level 1's fire, from its ramp (LevelPalette), is within 16 of 255 of it.
const COLOR_TOLERANCE: float = 16.0 / 255.0
const LEAST_SWING: float = 0.1
## Each demon's aura as drawn (its gradient's centre under its modulate): the hue range, in degrees, of its level.
const AURA_HUES: Dictionary[String, Vector2] = {
	"res://scenes/characters/demon/asmodeus.tscn": Vector2(300.0, 340.0),
	"res://scenes/characters/demon/beelzebub/beelzebub.tscn": Vector2(15.0, 35.0),
	"res://scenes/characters/demon/mammon/mammon.tscn": Vector2(45.0, 60.0),
}
## How saturated a drawn aura is at least: a colour, not a grey.
const LEAST_SATURATION: float = 0.6

var _man: Player


func _initialize() -> void:
	await process_frame
	_man = spawn_player(Vector2(0.0, -400.0))
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	var was_reduced: bool = settings.is_reduce_motion_on()
	settings.set_reduce_motion(false)
	var results: Array[bool] = []
	results.append(await _a_glow_in_the_level_colour_behind_her())
	for path: String in AURA_HUES:
		results.append(await _each_demon_glows_in_its_level_colour(path))
	results.append(await _it_breathes(settings))
	settings.set_reduce_motion(was_reduced)
	finish(results)


func _a_glow_in_the_level_colour_behind_her() -> bool:
	var asmodeus: Node2D = _add_asmodeus()
	await process_frame
	var aura: Sprite2D = asmodeus.get_node_or_null(^"Aura") as Sprite2D
	var figure: Sprite2D = asmodeus.get_node(^"Sprite") as Sprite2D
	if aura == null:
		asmodeus.queue_free()
		await process_frame
		return report(false, "Asmodeus has no Aura")
	var gradient: Gradient = (aura.texture as GradientTexture2D).gradient if aura.texture is GradientTexture2D else null
	var centre: Color = gradient.sample(0.0) if gradient != null else Color.BLACK
	var hue_matches: bool = (absf(centre.r - LevelPalette.lust().pick(&"fire").r) < COLOR_TOLERANCE
			and absf(centre.g - LevelPalette.lust().pick(&"fire").g) < COLOR_TOLERANCE
			and absf(centre.b - LevelPalette.lust().pick(&"fire").b) < COLOR_TOLERANCE)
	var glows: bool = (aura.material is CanvasItemMaterial
			and (aura.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD
			and (aura.material as CanvasItemMaterial).light_mode == CanvasItemMaterial.LIGHT_MODE_UNSHADED)
	var behind: bool = DrawOrder.drawn_over(figure, aura)
	var wider: bool = aura.get_rect().size.x * aura.scale.x > figure.get_rect().size.x * figure.scale.x
	asmodeus.queue_free()
	await process_frame
	return report(hue_matches and glows and behind and wider,
			"Aura: centre %s (level colour %s), additive and unlit %s, behind her %s, wider than her %s"
			% [centre, LevelPalette.lust().pick(&"fire"), glows, behind, wider])


## Pink for lust, orange for gluttony, yellow for greed: a tint over another demon's gradient mixes them.
func _each_demon_glows_in_its_level_colour(path: String) -> bool:
	var demon: Node2D = (load(path) as PackedScene).instantiate() as Node2D
	demon.set(&"player", _man)
	root.add_child(demon)
	await process_frame
	var aura: Sprite2D = demon.get_node(^"Aura") as Sprite2D
	var gradient: Gradient = (aura.texture as GradientTexture2D).gradient
	var drawn: Color = gradient.sample(0.0) * aura.modulate
	var hue: float = drawn.h * 360.0
	var range_: Vector2 = AURA_HUES[path]
	demon.queue_free()
	await process_frame
	return report(hue >= range_.x and hue <= range_.y and drawn.s >= LEAST_SATURATION,
			"%s's aura as drawn: %s, hue %.0f (%.0f to %.0f), saturation %.2f (at least %.2f)"
			% [path.get_file(), drawn, hue, range_.x, range_.y, drawn.s, LEAST_SATURATION])


func _it_breathes(settings: GameSettings) -> bool:
	var moving: Vector2 = await _alpha_range()
	settings.set_reduce_motion(true)
	var still: Vector2 = await _alpha_range()
	settings.set_reduce_motion(false)
	var breathes: bool = moving.y - moving.x >= LEAST_SWING
	var holds: bool = is_equal_approx(still.x, still.y) and still.x > 0.0
	return report(breathes and holds,
			"Aura's opacity over %d frames: %.2f to %.2f; with Reduce motion %.2f to %.2f"
			% [WATCH_FRAMES, moving.x, moving.y, still.x, still.y])


func _add_asmodeus() -> Node2D:
	var asmodeus: Node2D = ASMODEUS_SCENE.instantiate() as Node2D
	asmodeus.set(&"player", _man)
	root.add_child(asmodeus)
	return asmodeus


func _alpha_range() -> Vector2:
	var asmodeus: Node2D = _add_asmodeus()
	var aura: CanvasItem = asmodeus.get_node_or_null(^"Aura") as CanvasItem
	if aura == null:
		asmodeus.queue_free()
		await process_frame
		return Vector2.ZERO
	var lowest: float = INF
	var highest: float = -INF
	for _frame: int in WATCH_FRAMES:
		await process_frame
		lowest = minf(lowest, aura.self_modulate.a)
		highest = maxf(highest, aura.self_modulate.a)
	asmodeus.queue_free()
	await process_frame
	return Vector2(lowest, highest)
