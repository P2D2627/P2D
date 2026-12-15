# Checks level 3's look: its gold palette, the tiles through the gold ramp, the backdrop with no two neighbouring
# rocks alike, the rim and the air, and the lit scene the menu opens.
extends "res://tests/support/base_test.gd"

const SCENE_PATH: String = "res://scenes/levels/greed/level3.tscn"
const LIT_PATH: String = "res://scenes/levels/greed/level3_lit.tscn"
const PALETTE_PATH: String = "res://scenes/levels/palette/greed_palette.tres"
const GLUTTONY_PALETTE_PATH: String = "res://scenes/levels/palette/gluttony_palette.tres"
const RAMP_PATH: String = "res://assets/sprites/ramps/ramp_orange_gold.png"
const LAYERS: Array[NodePath] = [^"Backdrop/Far", ^"Backdrop/Mid", ^"Backdrop/Near"]


func _initialize() -> void:
	var level: Level = (load(SCENE_PATH) as PackedScene).instantiate() as Level
	var results: Array[bool] = []
	results.append(_its_palette_is_gold(level))
	results.append(_the_tiles_take_the_gold_ramp(level))
	results.append(_no_two_neighbouring_rocks_alike(level))
	results.append(_it_has_its_rim_shade_and_air(level))
	level.free()
	results.append(_the_lit_scene_is_level_3_with_light())
	var passed: bool = results.all(func(one: bool) -> bool: return one)
	quit(0 if passed else 1)


## Gold: the fire has more green for its red than level 2's orange; the warm whites stay.
func _its_palette_is_gold(level: Level) -> bool:
	var palette: LevelPalette = level.palette
	var gluttony: LevelPalette = load(GLUTTONY_PALETTE_PATH) as LevelPalette
	var ours: bool = palette != null and palette.resource_path == PALETTE_PATH
	var fire: Color = palette.pick(&"fire") if ours else Color.BLACK
	var orange: Color = gluttony.pick(&"fire")
	var gold: bool = ours and fire.r > fire.b and fire.g / fire.r > orange.g / orange.r
	return _report(ours and gold, "Level 3's palette %s; its fire %s more gold than level 2's %s: %s"
			% [ours, fire, orange, gold])


func _the_tiles_take_the_gold_ramp(level: Level) -> bool:
	var material: ShaderMaterial = (level.get_node(^"Tiles") as CanvasItem).material as ShaderMaterial
	var ramp: Texture2D = material.get_shader_parameter(&"ramp") as Texture2D if material != null else null
	return _report(ramp != null and ramp.resource_path == RAMP_PATH,
			"The tiles' ramp: %s" % (ramp.resource_path if ramp != null else "none"))


## Side by side, on one floor or ceiling of one layer, two rocks never share a drawing.
func _no_two_neighbouring_rocks_alike(level: Level) -> bool:
	var per_layer: Array[int] = []
	var alike: Array[String] = []
	for path: NodePath in LAYERS:
		var layer: Node = level.get_node_or_null(path)
		per_layer.append(layer.get_child_count() if layer != null else 0)
		if layer == null:
			continue
		# A run is its ends and its side: its rocks slide between the same ends.
		var runs: Dictionary[String, Array] = {}
		for child: Node in layer.get_children():
			var rock: ParallaxSprite = child as ParallaxSprite
			if rock == null:
				continue
			var key: String = "%s %s %s" % [rock.min_x, rock.max_x, rock.flip_v]
			if not runs.has(key):
				runs[key] = []
			runs[key].append(rock)
		for key: String in runs:
			var rocks: Array = runs[key]
			rocks.sort_custom(func(a: ParallaxSprite, b: ParallaxSprite) -> bool: return a.position.x < b.position.x)
			for index: int in range(1, rocks.size()):
				var left: ParallaxSprite = rocks[index - 1]
				var right: ParallaxSprite = rocks[index]
				if left.texture == right.texture and absf(left.position.y - right.position.y) < RockScatter.TILE * 4.0:
					alike.append("%s/%s" % [left.name, right.name])
	return _report(not per_layer.has(0) and alike.is_empty(),
			"Rocks by layer %s; side by side alike %d %s" % [per_layer, alike.size(), alike.slice(0, 4)])


func _it_has_its_rim_shade_and_air(level: Level) -> bool:
	var rim: bool = level.get_node_or_null(^"Art/StoneRim") != null
	var shade: Sprite2D = level.get_node_or_null(^"Backdrop/Shade") as Sprite2D
	var air: bool = level.get_node_or_null(^"Ambience") != null
	var background: CanvasItem = level.get_node_or_null(^"Background") as CanvasItem
	var seen: bool = background != null and background.visible
	return _report(rim and shade != null and shade.texture != null and air and seen,
			"Rim %s, shade %s, air %s, background shown %s" % [rim, shade != null and shade.texture != null, air, seen])


func _the_lit_scene_is_level_3_with_light() -> bool:
	var lit: Level = (load(LIT_PATH) as PackedScene).instantiate() as Level
	var rig: bool = lit.get_node_or_null(^"LightingRig") != null
	var id: StringName = lit.get_run_id()
	var gold: bool = lit.palette != null and lit.palette.resource_path == PALETTE_PATH
	lit.free()
	return _report(rig and id == &"level3" and gold, "Lit: the rig %s, filed as %s, gold %s" % [rig, id, gold])


func _report(passed: bool, what: String) -> bool:
	print("%s: %s" % ["PASS" if passed else "FAIL", what])
	return passed
