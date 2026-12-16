# Checks that the fires of the lit level 1 burn in the rock's stones and not on top of them (#284).
extends "res://tests/support/base_test.gd"

const LIT_SCENE: String = "res://scenes/levels/lust/level1_lit.tscn"
## Frames the rig gets to set itself up, which it does once the level is in the tree.
const SETUP_FRAMES: int = 120
const DRAWN_ALPHA: float = 0.5
const FULL_WIDTH_SHARE: float = 0.75
const WRONG_SHOWN: int = 8

var _failed: bool = false
var _thin_rows: Dictionary[Texture2D, int] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var level: Node = (load(LIT_SCENE) as PackedScene).instantiate()
	root.add_child(level)
	for i: int in SETUP_FRAMES:
		await physics_frame
	var tiles := level.get_node(^"Tiles") as TileMapLayer
	var rim := level.get_node(^"Art/StoneRim") as StoneRim
	var fires: Node = level.get_node_or_null(^"ProtoFires")
	_check(fires != null and fires.get_child_count() > 0, "The lit level has fires: %s"
			% [fires.get_child_count() if fires != null else 0])
	if fires != null:
		_each_fire_sits_in_the_stones(fires, tiles, rim.surface_row * rim.strip_scale)
	level.queue_free()
	await process_frame
	await process_frame
	quit(1 if _failed else 0)


func _each_fire_sits_in_the_stones(fires: Node, tiles: TileMapLayer, stones_out: float) -> void:
	var tile: Vector2 = Vector2(tiles.tile_set.tile_size) * tiles.global_scale
	var wrong: Array[String] = []
	var on_walls: int = 0
	var sunk_range := Vector2(INF, -INF)
	var thin_range := Vector2(INF, -INF)
	var tipped_down: int = 0
	for node: Node in fires.get_children():
		var fire := node as Node2D
		var base: Vector2 = fire.global_position
		var down: Vector2 = Vector2.DOWN.rotated(fire.global_rotation)
		var out_of_rock := Vector2i(roundi(-down.x), roundi(-down.y))
		var cell: Vector2i = tiles.local_to_map(tiles.to_local(base))
		var on_rock: bool = _is_rock(tiles, cell) and not _is_rock(tiles, cell + out_of_rock)
		var face: Vector2 = tiles.to_global(tiles.map_to_local(cell)) - down * (tile * 0.5).dot(down.abs())
		var sunk: float = (base - face).dot(down)
		var thin: float = _thin_base(fire)
		var tip: Vector2 = _tip(fire, down)
		var rises: bool = out_of_rock != Vector2i.DOWN and tip.y < 0.0
		if out_of_rock != Vector2i.UP:
			on_walls += 1
		if not rises:
			tipped_down += 1
		sunk_range = Vector2(minf(sunk_range.x, sunk), maxf(sunk_range.y, sunk))
		thin_range = Vector2(minf(thin_range.x, thin), maxf(thin_range.y, thin))
		if not on_rock or not rises or sunk < thin or sunk > stones_out:
			wrong.append("%s (cell %s, out %s, on rock %s, tip %s, %.1f px in, its thin base %.1f px)"
					% [base, cell, out_of_rock, on_rock, tip, sunk, thin])
	_check(wrong.is_empty(), ("Each of %d fires (%d on walls) stands on rock with its flame's tip rising (%d tip"
			+ " down), its base sunk along its own axis at least as far as its flame takes to reach %d%% of its"
			+ " widest (%.1f to %.1f px at these sizes) and at most %.1f px (measured %.1f to %.1f)%s")
			% [fires.get_child_count(), on_walls, tipped_down, roundi(FULL_WIDTH_SHARE * 100.0), thin_range.x,
			thin_range.y, stones_out, sunk_range.x, sunk_range.y, "" if wrong.is_empty()
			else "; %d wrong, the first: %s" % [wrong.size(), wrong.slice(0, WRONG_SHOWN)]])


func _tip(fire: Node, down: Vector2) -> Vector2:
	for child: Node in fire.get_children():
		var flame := child as Sprite2D
		if flame != null and flame.hframes > 1:
			var lean: Vector2 = flame.global_transform.x.normalized() * (-1.0 if flame.flip_h else 1.0)
			return -down + lean
	return Vector2.ZERO


func _thin_base(fire: Node) -> float:
	for child: Node in fire.get_children():
		var flame := child as Sprite2D
		if flame != null and flame.hframes > 1:
			return float(_thin_rows_of(flame.texture, flame.hframes)) * flame.global_scale.y
	return INF


func _thin_rows_of(sheet: Texture2D, frames: int) -> int:
	if _thin_rows.has(sheet):
		return _thin_rows[sheet]
	var image: Image = sheet.get_image()
	if image.is_compressed():
		image.decompress()
	var cell := Vector2i(image.get_width() / frames, image.get_height())
	var most: int = 0
	for frame: int in frames:
		var widths := PackedInt32Array()
		widths.resize(cell.y)
		var widest: int = 0
		for y: int in cell.y:
			for x: int in cell.x:
				if image.get_pixel(frame * cell.x + x, y).a >= DRAWN_ALPHA:
					widths[y] += 1
			widest = maxi(widest, widths[y])
		var full: int = cell.y - 1
		while full > 0 and float(widths[full]) < FULL_WIDTH_SHARE * float(widest):
			full -= 1
		most = maxi(most, cell.y - full)
	_thin_rows[sheet] = most
	return most


func _is_rock(tiles: TileMapLayer, cell: Vector2i) -> bool:
	return tiles.get_cell_source_id(cell) != -1 and tiles.get_cell_alternative_tile(cell) == 0


func _check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	_failed = _failed or not passed
