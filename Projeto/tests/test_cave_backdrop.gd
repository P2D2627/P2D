# Checks the cave behind each level: every level's Backdrop can lay itself again; from the tiles as they are, it draws
# the shade saved for levels 2 and 3 and, for level 3, lays the rocks saved. Level 2's rocks are older than the rule
# that never puts two alike side by side, so its Build lays others.
extends "res://tests/support/base_test.gd"

const LEVELS: Array[String] = ["res://scenes/levels/lust/level1.tscn", "res://scenes/levels/gluttony/level2.tscn",
		"res://scenes/levels/greed/level3.tscn"]
## Shades drawn by the builders, with the same greys as the Backdrop's.
const SAME_SHADE: Array[String] = ["res://scenes/levels/gluttony/level2.tscn", "res://scenes/levels/greed/level3.tscn"]
## Rocks laid by the builder with the rock scatter as it is now.
const SAME_ROCKS: Array[String] = ["res://scenes/levels/greed/level3.tscn"]
## The builders write positions to 0.1 px and scales to 0.001; a grey may round one step apart from the image on disk.
const POSITION_STEP: float = 0.06
const SCALE_STEP: float = 0.0006
const GREY_STEP: float = 1.5 / 255.0


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(_every_level_has_a_backdrop())
	for path: String in SAME_SHADE:
		results.append(_it_draws_the_saved_shade(path))
	for path: String in SAME_ROCKS:
		results.append(_it_lays_the_saved_rocks(path))
	var passed: bool = results.all(func(one: bool) -> bool: return one)
	quit(0 if passed else 1)


func _every_level_has_a_backdrop() -> bool:
	var missing: PackedStringArray = PackedStringArray()
	for path: String in LEVELS:
		var level: Node = (load(path) as PackedScene).instantiate()
		if not level.get_node_or_null(^"Backdrop") is CaveBackdrop:
			missing.append(path.get_file())
		level.free()
	return _report(missing.is_empty(), "Every level's Backdrop is a CaveBackdrop; not: %s" % ", ".join(missing))


func _it_draws_the_saved_shade(path: String) -> bool:
	var level: Node = (load(path) as PackedScene).instantiate()
	var backdrop: CaveBackdrop = level.get_node(^"Backdrop") as CaveBackdrop
	var tiles: TileMapLayer = level.get_node(^"Tiles") as TileMapLayer
	var box: Rect2i = tiles.get_used_rect()
	var inside: Dictionary[Vector2i, bool] = CaveBackdrop.reachable_air(tiles, box,
			(level.get_node(^"Player") as Node2D).position)
	var drawn: Image = CaveBackdrop.draw_shade(inside, box, backdrop.shade_rock, backdrop.shade_air)
	var shade_path: String = (backdrop.get_node(^"Shade") as Sprite2D).texture.resource_path
	level.free()
	var on_disk: Image = Image.load_from_file(ProjectSettings.globalize_path(shade_path))
	on_disk.convert(Image.FORMAT_L8)
	var worst: float = 1.0
	if on_disk.get_size() == drawn.get_size():
		worst = 0.0
		for y: int in range(0, drawn.get_height(), 3):
			for x: int in range(0, drawn.get_width(), 3):
				worst = maxf(worst, absf(drawn.get_pixel(x, y).r - on_disk.get_pixel(x, y).r))
	return _report(worst <= GREY_STEP, "%s: shade %s against %s on disk, worst grey step %.4f"
			% [path.get_file(), drawn.get_size(), on_disk.get_size(), worst])


func _it_lays_the_saved_rocks(path: String) -> bool:
	var level: Node = (load(path) as PackedScene).instantiate()
	var backdrop: CaveBackdrop = level.get_node(^"Backdrop") as CaveBackdrop
	var saved: Array[Dictionary] = _rocks(backdrop)
	var tiles: TileMapLayer = level.get_node(^"Tiles") as TileMapLayer
	var box: Rect2i = tiles.get_used_rect()
	backdrop.lay_rocks(level, tiles, box, CaveBackdrop.reachable_air(tiles, box,
			(level.get_node(^"Player") as Node2D).position))
	var laid: Array[Dictionary] = _rocks(backdrop)
	var unlike: int = 0
	for i: int in mini(saved.size(), laid.size()):
		var was: Dictionary = saved[i]
		var now: Dictionary = laid[i]
		var alike: bool = (was["words"] == now["words"] and absf(float(was["scale"]) - float(now["scale"])) <= SCALE_STEP
				and absf((was["at"] as Vector2).x - (now["at"] as Vector2).x) <= POSITION_STEP
				and absf((was["at"] as Vector2).y - (now["at"] as Vector2).y) <= POSITION_STEP)
		unlike += int(not alike)
	var counts: Vector2i = Vector2i(saved.size(), laid.size())
	level.free()
	return _report(counts.x == counts.y and unlike == 0,
			"%s: %d rocks saved, %d laid, %d unlike" % [path.get_file(), counts.x, counts.y, unlike])


## Each rock in the layers' order, leaving out those on their way out: its layer, name, drawing and flips, its
## place and its scale.
func _rocks(backdrop: CaveBackdrop) -> Array[Dictionary]:
	var rocks: Array[Dictionary] = []
	for layer_path: NodePath in CaveBackdrop.ROCK_LAYERS:
		for child: Node in backdrop.get_node(layer_path).get_children():
			var rock: Sprite2D = child as Sprite2D
			if not rock.is_queued_for_deletion():
				rocks.append({"words": "%s %s %s %s %s" % [layer_path, rock.name, rock.texture.resource_path, rock.flip_h,
						rock.flip_v], "at": rock.position, "scale": rock.scale.x})
	return rocks


func _report(passed: bool, what: String) -> bool:
	print("%s: %s" % ["PASS" if passed else "FAIL", what])
	return passed
