# Dresses level 3 as level 2 is: the backdrop (the cave's shade and the Far, Mid and Near rocks in their haze), the
# tiles through the gold ramp, the rim's stones, the palette and the air. It writes the new nodes into the scene's
# text and leaves the rest as it is, hand edits included; once done, it refuses to run again.
# Run: godot --headless --path Projeto --script res://scenes/levels/greed/builders/add_level3_art.gd
# then --import, for the new shade's image.
extends SceneTree

const SCENE_PATH: String = "res://scenes/levels/greed/level3.tscn"
const SHADE_PATH: String = "res://assets/sprites/backgrounds/level3_cave_shade.png"
const PALETTE_PATH: String = "res://scenes/levels/palette/greed_palette.tres"
const TILE: float = 48.0
## The shade is drawn at this share of the level, then scaled up, as level 1's.
const SHADE_SCALE: float = 8.0
## Its grey in the rock and in the open air: level 1's, measured on level1_cave_shade.png.
const SHADE_ROCK: float = 0x4c / 255.0
const SHADE_AIR: float = 0xed / 255.0
## The same rocks each time.
const ROCK_SEED: int = 3
## Each layer's haze, level 1's: how much and how blurred.
const HAZE: Dictionary[String, Vector2] = {"Far": Vector2(0.8, 4.0), "Mid": Vector2(0.6, 2.0), "Near": Vector2(0.55, 0.0)}
## The rim's fits, level 1's.
const CORNER_FIT: float = 1.15
const CROWDED_FIT: float = 1.45


func _initialize() -> void:
	var text: String = FileAccess.get_file_as_string(SCENE_PATH)
	if text.contains("[node name=\"Backdrop\""):
		printerr("add_level3_art.gd: %s already has its Backdrop, so nothing was added." % SCENE_PATH)
		quit(1)
		return
	var level: Node = (load(SCENE_PATH) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	var tiles: TileMapLayer = level.get_node(^"Tiles") as TileMapLayer
	var backdrop := Node2D.new()
	backdrop.name = "Backdrop"
	level.add_child(backdrop)
	for layer_name: String in HAZE:
		var layer := Node2D.new()
		layer.name = layer_name
		backdrop.add_child(layer)
	var box: Rect2i = tiles.get_used_rect()
	var inside: Dictionary[Vector2i, bool] = _reachable_air(tiles, box, level.get_node(^"Player") as Node2D)
	var laid: int = RockScatter.new(ROCK_SEED).lay(level,
			_facing_inside(RockScatter.surface_runs(tiles, box, false), Vector2i.UP, inside),
			_facing_inside(RockScatter.surface_runs(tiles, box, true), Vector2i.DOWN, inside))
	var shade_at: Vector2 = Vector2(box.position) * TILE
	var shade: Image = _shade(inside, box)
	var error: Error = shade.save_png(ProjectSettings.globalize_path(SHADE_PATH))
	if error != OK:
		printerr("add_level3_art.gd: the shade was not saved (%s)" % error_string(error))
		level.free()
		quit(1)
		return
	var palette: LevelPalette = load(PALETTE_PATH) as LevelPalette
	var problems: PackedStringArray = PackedStringArray()
	text = _insert_before(text, "\n[sub_resource ", _ext_resources(), problems)
	text = _insert_before(text, "\n[node ", _sub_resources(palette.pick(&"background")), problems)
	text = _replace(text, "player = NodePath(\"Player\")\n",
			"player = NodePath(\"Player\")\npalette = ExtResource(\"art_palette\")\n", problems)
	text = _replace(text, "visible = false\ncolor = Color(0.34, 0.29, 0.33, 1)\npolygon = PackedVector2Array(0, 0, 41520",
			"color = %s\npolygon = PackedVector2Array(0, 0, 41520" % _color(palette.pick(&"background")), problems)
	text = _insert_before(text, "\n[node name=\"Gates\"", _backdrop_nodes(backdrop, shade_at), problems)
	var tiles_header: RegExMatch = RegEx.create_from_string("\\[node name=\"Tiles\" type=\"TileMapLayer\" parent=\"\\.\"[^\\]]*\\]\n").search(text)
	if tiles_header == null:
		problems.append("no Tiles")
	else:
		text = text.insert(tiles_header.get_end(), "material = ExtResource(\"art_ramp\")\n")
	text = _insert_before(text, "\n[node name=\"CollapsingPlatforms\"", "\n[node name=\"Art\" type=\"Node2D\" parent=\".\"]\n\n"
			+ "[node name=\"StoneRim\" type=\"Node2D\" parent=\"Art\" node_paths=PackedStringArray(\"tiles\")]\n"
			+ "script = ExtResource(\"art_rim\")\ntiles = NodePath(\"../../Tiles\")\ncorner_fit = %s\ncrowded_fit = %s\n"
			% [CORNER_FIT, CROWDED_FIT], problems)
	text = _insert_before(text, "\n[node name=\"GameCamera\"",
			"\n[node name=\"Ambience\" parent=\".\" instance=ExtResource(\"art_ambience\")]\n", problems)
	level.free()
	if not problems.is_empty():
		printerr("add_level3_art.gd: nothing was saved: %s" % ", ".join(problems))
		quit(1)
		return
	var file: FileAccess = FileAccess.open(SCENE_PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print("Dressed %s: %d rocks, shade %s at %s" % [SCENE_PATH, laid, shade.get_size(), shade_at])
	quit(0)


## The shade, one grey a pixel at Shade Scale: the rock dark, the air light, soft where they meet.
func _shade(inside: Dictionary[Vector2i, bool], box: Rect2i) -> Image:
	var air := Image.create_empty(box.size.x, box.size.y, false, Image.FORMAT_L8)
	for row: int in box.size.y:
		for column: int in box.size.x:
			var cell: Vector2i = box.position + Vector2i(column, row)
			var open: float = 1.0 if inside.has(cell) else 0.0
			air.set_pixel(column, row, Color(open, open, open))
	# Softened over a tile round each, then drawn up to the shade's size, as level 1's blur does.
	var soft := Image.create_empty(box.size.x, box.size.y, false, Image.FORMAT_L8)
	for row: int in box.size.y:
		for column: int in box.size.x:
			var sum: float = 0.0
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					sum += air.get_pixel(clampi(column + dx, 0, box.size.x - 1), clampi(row + dy, 0, box.size.y - 1)).r
			var grey: float = lerpf(SHADE_ROCK, SHADE_AIR, sum / 9.0)
			soft.set_pixel(column, row, Color(grey, grey, grey))
	var per_tile: int = roundi(TILE / SHADE_SCALE)
	soft.resize(box.size.x * per_tile, box.size.y * per_tile, Image.INTERPOLATE_CUBIC)
	return soft


func _ext_resources() -> String:
	var lines: PackedStringArray = PackedStringArray([
		"[ext_resource type=\"Shader\" path=\"res://scenes/others/shaders/distance_haze.gdshader\" id=\"art_haze\"]",
		"[ext_resource type=\"Script\" path=\"res://scenes/levels/parallax_sprite.gd\" id=\"art_parallax\"]",
		"[ext_resource type=\"Texture2D\" path=\"%s\" id=\"art_shade\"]" % SHADE_PATH,
		"[ext_resource type=\"Script\" path=\"res://scenes/levels/stone_rim.gd\" id=\"art_rim\"]",
		"[ext_resource type=\"Material\" path=\"res://scenes/levels/greed/greed_ramp_material.tres\" id=\"art_ramp\"]",
		"[ext_resource type=\"Resource\" path=\"%s\" id=\"art_palette\"]" % PALETTE_PATH,
		"[ext_resource type=\"PackedScene\" path=\"res://scenes/levels/greed/greed_ambience.tscn\" id=\"art_ambience\"]",
	])
	for drawing: int in RockScatter.ROCK_DRAWINGS.size():
		lines.append("[ext_resource type=\"Texture2D\" path=\"%s\" id=\"art_rocha%d\"]"
				% [RockScatter.ROCK_DRAWINGS[drawing], drawing + 1])
	return "\n".join(lines) + "\n"


## The shade multiplies; each layer's haze takes the background's colour, as the rig's one air does.
func _sub_resources(haze: Color) -> String:
	var text: String = "\n[sub_resource type=\"CanvasItemMaterial\" id=\"CanvasItemMaterial_art_shade\"]\nblend_mode = 3\n"
	for layer_name: String in HAZE:
		text += ("\n[sub_resource type=\"ShaderMaterial\" id=\"ShaderMaterial_art_%s\"]\nshader = ExtResource(\"art_haze\")\n"
				+ "shader_parameter/haze_color = %s\nshader_parameter/haze_amount = %s\nshader_parameter/blur_radius = %s\n"
				+ "shader_parameter/use_area_map = false\nshader_parameter/area_map_scale = 8.0\n") \
				% [layer_name.to_lower(), _color(haze), HAZE[layer_name].x, HAZE[layer_name].y]
	return text


func _backdrop_nodes(backdrop: Node2D, shade_at: Vector2) -> String:
	var text: String = "\n[node name=\"Backdrop\" type=\"Node2D\" parent=\".\"]\n"
	text += ("\n[node name=\"Shade\" type=\"Sprite2D\" parent=\"Backdrop\"]\nmaterial = SubResource(\"CanvasItemMaterial_art_shade\")\n"
			+ "position = %s\nscale = Vector2(%s, %s)\ntexture = ExtResource(\"art_shade\")\ncentered = false\n") \
			% [_vector(shade_at), SHADE_SCALE, SHADE_SCALE]
	for layer: Node in backdrop.get_children():
		text += "\n[node name=\"%s\" type=\"Node2D\" parent=\"Backdrop\"]\nmaterial = SubResource(\"ShaderMaterial_art_%s\")\n" \
				% [layer.name, String(layer.name).to_lower()]
		for child: Node in layer.get_children():
			var rock: ParallaxSprite = child as ParallaxSprite
			text += "\n[node name=\"%s\" type=\"Sprite2D\" parent=\"Backdrop/%s\"]\nuse_parent_material = true\n" % [rock.name, layer.name]
			text += "position = %s\n" % _vector(rock.position)
			if not rock.scale.is_equal_approx(Vector2.ONE):
				text += "scale = %s\n" % _vector(rock.scale, 0.001)
			text += "texture = ExtResource(\"art_rocha%d\")\n" % (RockScatter.ROCK_DRAWINGS.find(rock.texture.resource_path) + 1)
			if rock.flip_h:
				text += "flip_h = true\n"
			if rock.flip_v:
				text += "flip_v = true\n"
			text += "script = ExtResource(\"art_parallax\")\ndepth = %s\nmin_x = %s\nmax_x = %s\n" \
					% [rock.depth, snappedf(rock.min_x, 0.1), snappedf(rock.max_x, 0.1)]
	return text


func _insert_before(text: String, mark: String, added: String, problems: PackedStringArray) -> String:
	var at: int = text.find(mark)
	if at < 0:
		problems.append("no %s" % mark.strip_edges())
		return text
	return text.insert(at, added)


func _replace(text: String, old: String, new: String, problems: PackedStringArray) -> String:
	if text.count(old) != 1:
		problems.append("%d times: %s" % [text.count(old), old.strip_edges()])
		return text
	return text.replace(old, new)


func _vector(value: Vector2, step: float = 0.1) -> String:
	return "Vector2(%s, %s)" % [snappedf(value.x, step), snappedf(value.y, step)]


func _color(value: Color) -> String:
	return "Color(%s, %s, %s, 1)" % [snappedf(value.r, 0.001), snappedf(value.g, 0.001), snappedf(value.b, 0.001)]


## The air he can reach, from his start through every cell with no rock: the empty space outside the level's box
## is not air, so it gets no rocks and is shaded as rock.
func _reachable_air(tiles: TileMapLayer, box: Rect2i, player: Node2D) -> Dictionary[Vector2i, bool]:
	var start: Vector2i = Vector2i((player.position / TILE).floor()) + Vector2i.UP
	var inside: Dictionary[Vector2i, bool] = {start: true}
	var open: Array[Vector2i] = [start]
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if box.has_point(next) and not inside.has(next) and not RockScatter.is_rock(tiles, next):
				inside[next] = true
				open.append(next)
	return inside


## The parts of runs, (row, first column, last column), whose air toward_air is air he can reach.
func _facing_inside(runs: Array[Vector3i], toward_air: Vector2i, inside: Dictionary[Vector2i, bool]) -> Array[Vector3i]:
	var kept: Array[Vector3i] = []
	for run: Vector3i in runs:
		var first: int = -1
		for column: int in range(run.y, run.z + 2):
			var facing: bool = column <= run.z and inside.has(Vector2i(column, run.x) + toward_air)
			if facing and first < 0:
				first = column
			elif not facing and first >= 0:
				kept.append(Vector3i(run.x, first, column - 1))
				first = -1
	return kept
