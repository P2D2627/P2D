@tool
class_name CaveBackdrop
extends Node2D

## The cave behind a level: its Shade and the Far, Mid and Near rocks, laid from the level's tiles. Build lays them
## again once the tiles change, and the StoneRim's Build does too; hand edits to the rocks and the shade are lost.

const TILE: float = 48.0
## The shade is drawn a pixel for this many px of the level, then scaled up, as level 1's.
const SHADE_SCALE: float = 8.0
const STEPS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const ROCK_LAYERS: Array[NodePath] = [^"Far", ^"Mid", ^"Near"]
## In a scene made from the level's (level3_lit from level3), what Build lays would come back doubled at the next open.
const INHERITED_WARNING: String = ("%s: this scene is made from the level's own scene: open that one (not the _lit "
		+ "one) and build there.")

## Lays the rocks and draws the shade again from the tiles: open the level's scene and save it after.
@export_tool_button("Build", "Reload") var build_button: Callable = build
## The same rocks each time, for the same tiles.
@export var rock_seed: int = 3
## The shade's grey in the rock and in the open air: level 1's, measured on level1_cave_shade.png.
@export_range(0.0, 1.0, 0.01) var shade_rock: float = 0x4c / 255.0
@export_range(0.0, 1.0, 0.01) var shade_air: float = 0xed / 255.0


## Lays the rocks and draws the shade, over its image file, from the air he can reach from the level's Player.
func build() -> void:
	if in_inherited_scene(self):
		push_warning(INHERITED_WARNING % "CaveBackdrop")
		return
	var level: Node = owner if owner != null else get_parent()
	var tiles: TileMapLayer = level.get_node_or_null(^"Tiles") as TileMapLayer
	var player: Node2D = level.get_node_or_null(^"Player") as Node2D
	if tiles == null or player == null:
		push_warning("CaveBackdrop: the level needs its Tiles and its Player.")
		return
	var box: Rect2i = tiles.get_used_rect()
	var inside: Dictionary[Vector2i, bool] = reachable_air(tiles, box, player.position)
	var laid: int = lay_rocks(level, tiles, box, inside)
	var shade: Sprite2D = get_node_or_null(^"Shade") as Sprite2D
	if shade != null and shade.texture != null and not shade.texture.resource_path.is_empty():
		_save_shade(shade, draw_shade(inside, box, shade_rock, shade_air), box)
	print("CaveBackdrop: %d rocks laid and the shade drawn; save the scene to keep them." % laid)


## Throws the rocks away and lays them again on the floors and ceilings that face inside. How many it laid.
func lay_rocks(level: Node, tiles: TileMapLayer, box: Rect2i, inside: Dictionary[Vector2i, bool]) -> int:
	for layer_path: NodePath in ROCK_LAYERS:
		var layer: Node = get_node_or_null(layer_path)
		if layer == null:
			continue
		for rock: Node in layer.get_children():
			layer.remove_child(rock)
			rock.queue_free()
	return RockScatter.new(rock_seed).lay(level,
			facing_inside(RockScatter.surface_runs(tiles, box, false), Vector2i.UP, inside),
			facing_inside(RockScatter.surface_runs(tiles, box, true), Vector2i.DOWN, inside))


## True in the editor when the scene open there is made from another, as level3_lit is from level3.
static func in_inherited_scene(node: Node) -> bool:
	if not Engine.is_editor_hint() or not node.is_inside_tree():
		return false
	var edited: Node = node.get_tree().edited_scene_root
	return edited != null and edited.get_scene_inherited_state() != null


## The air he can reach from from, through every cell with no rock: the empty space round the level's box is not air.
static func reachable_air(tiles: TileMapLayer, box: Rect2i, from: Vector2) -> Dictionary[Vector2i, bool]:
	var start: Vector2i = Vector2i((from / TILE).floor()) + Vector2i.UP
	var inside: Dictionary[Vector2i, bool] = {start: true}
	var open: Array[Vector2i] = [start]
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		for step: Vector2i in STEPS:
			var next: Vector2i = cell + step
			if box.has_point(next) and not inside.has(next) and not RockScatter.is_rock(tiles, next):
				inside[next] = true
				open.append(next)
	return inside


## The parts of runs, (row, first column, last column), whose air toward_air is air he can reach.
static func facing_inside(runs: Array[Vector3i], toward_air: Vector2i,
		inside: Dictionary[Vector2i, bool]) -> Array[Vector3i]:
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


## The shade, one grey a pixel at Shade Scale: the rock dark, the air light, soft where they meet.
static func draw_shade(inside: Dictionary[Vector2i, bool], box: Rect2i, rock_grey: float, air_grey: float) -> Image:
	var air := Image.create_empty(box.size.x, box.size.y, false, Image.FORMAT_L8)
	for row: int in box.size.y:
		for column: int in box.size.x:
			var open: float = 1.0 if inside.has(box.position + Vector2i(column, row)) else 0.0
			air.set_pixel(column, row, Color(open, open, open))
	# Softened over a tile round each, then drawn up to the shade's size, as level 1's blur does.
	var soft := Image.create_empty(box.size.x, box.size.y, false, Image.FORMAT_L8)
	for row: int in box.size.y:
		for column: int in box.size.x:
			var sum: float = 0.0
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					sum += air.get_pixel(clampi(column + dx, 0, box.size.x - 1), clampi(row + dy, 0, box.size.y - 1)).r
			var grey: float = lerpf(rock_grey, air_grey, sum / 9.0)
			soft.set_pixel(column, row, Color(grey, grey, grey))
	var per_tile: int = roundi(TILE / SHADE_SCALE)
	soft.resize(box.size.x * per_tile, box.size.y * per_tile, Image.INTERPOLATE_CUBIC)
	return soft


## Writes the shade over the Shade's image and, in the editor, imports it again so the Shade shows it.
func _save_shade(shade: Sprite2D, image: Image, box: Rect2i) -> void:
	var path: String = shade.texture.resource_path
	var error: Error = image.save_png(ProjectSettings.globalize_path(path))
	if error != OK:
		push_warning("CaveBackdrop: the shade was not saved (%s)." % error_string(error))
		return
	shade.position = Vector2(box.position) * TILE
	shade.scale = Vector2(SHADE_SCALE, SHADE_SCALE)
	# By name: the editor's singleton is not in a game's build.
	var editor: Object = Engine.get_singleton(&"EditorInterface") if Engine.is_editor_hint() else null
	if editor != null:
		editor.call(&"get_resource_filesystem").call(&"reimport_files", PackedStringArray([path]))
