# Measure (#346). Prints how the crucifix walk lines up with the walk, so the man can switch between
# them in step when the crucifix goes up or down. Both sheets are the 384 cells of
# make_player_cells.gd, at the same scale. Their legs are drawn too differently to match pixel by
# pixel (tried: the best pairs differed by 15 to 43 in 100, and no line fitted clearly better than
# the one half a loop away), so it compares the gait: each frame's stride, the width of the drawing
# over the STRIDE_BAND rows up from its lowest drawn row. The stride is widest when a foot lands and
# narrowest when the legs pass, twice a loop. Each sheet's strides are scaled from 0 to 1, and the
# switch is fitted as a line: cross_walk frame c strides like walk frame c * 12 / 9 + offset. A stride
# does not say which leg is in front, so the line half a loop later fits as well: the legs need an eye.
# It checks nothing: the exit code is 1 only if a sheet is missing or has another size.
# Run from the repository root:
# godot --headless --path Projeto --script res://tests/measures/measure_cross_walk_phase.gd
extends SceneTree

const Cells := preload("res://tests/tools/make_player_cells.gd")

const SPRITE_DIR: String = "res://assets/sprites/player/"
const WALK_SHEET: String = "main_character_walk_384.png"
const CROSS_WALK_SHEET: String = "main_character_cross_walk_384.png"
const CELL: int = 384
const WALK_FRAMES: int = 12
## Half the walk's loop, in frames: one step.
const HALF_LOOP: int = 6
const CROSS_WALK_FRAMES: int = 9
## A pixel counts as drawn from this alpha up (0 to 255), as in make_player_cells.gd.
const DRAWN_ALPHA: int = 128
## Rows measured, up from each frame's lowest drawn row: shins and feet, below the hands.
const STRIDE_BAND: int = 45
## Step of the offsets tried for the line, in walk frames.
const OFFSET_STEP: float = 0.25


func _initialize() -> void:
	var walk := _load_sheet(WALK_SHEET, WALK_FRAMES)
	var cross := _load_sheet(CROSS_WALK_SHEET, CROSS_WALK_FRAMES)
	if walk == null or cross == null:
		quit(1)
		return
	var walk_strides := _strides(walk, WALK_FRAMES)
	var cross_strides := _strides(cross, CROSS_WALK_FRAMES)
	print("walk strides, px: %s" % walk_strides)
	print("cross_walk strides, px: %s" % cross_strides)
	var walk_shape := _scaled(walk_strides)
	var cross_shape := _scaled(cross_strides)
	var offset := _best_offset(cross_shape, walk_shape)
	var worst := 0.0
	for k: int in int(WALK_FRAMES / OFFSET_STEP):
		worst = maxf(worst, _error(cross_shape, walk_shape, k * OFFSET_STEP))
	print("line: cross_walk frame c strides like walk frame c x %.3f + %.2f (%.3f of a loop);"
			% [_ratio(), offset, offset / WALK_FRAMES]
			+ " mean error %.2f, half a loop later %.2f, worst offset %.2f" % [
			_error(cross_shape, walk_shape, offset),
			_error(cross_shape, walk_shape, fposmod(offset + HALF_LOOP, WALK_FRAMES)), worst])
	for c: int in CROSS_WALK_FRAMES:
		var position := fposmod(c * _ratio() + offset, WALK_FRAMES)
		print("cross %d: stride %d px (%.2f); the line puts it at walk %.2f, stride %.2f"
				% [c, cross_strides[c], cross_shape[c], position, _walk_at(walk_shape, position)])
	quit(0)


## Each cell's stride, in px: from the first to the last drawn column over the STRIDE_BAND rows up
## from its lowest drawn row.
static func _strides(sheet: Image, frames: int) -> PackedInt32Array:
	var feet: PackedInt32Array = Cells.feet_rows(sheet, frames)
	var data := sheet.get_data()
	var width := sheet.get_width()
	var strides := PackedInt32Array()
	for cell: int in frames:
		var first := CELL
		var last := -1
		for y: int in range(feet[cell] - STRIDE_BAND + 1, feet[cell] + 1):
			for x: int in CELL:
				if data[(y * width + cell * CELL + x) * 4 + 3] >= DRAWN_ALPHA:
					first = mini(first, x)
					last = maxi(last, x)
		strides.append(last - first + 1)
	return strides


## The values scaled so the least is 0 and the most is 1.
static func _scaled(values: PackedInt32Array) -> PackedFloat32Array:
	var least: int = values[0]
	var most: int = values[0]
	for value: int in values:
		least = mini(least, value)
		most = maxi(most, value)
	var scaled := PackedFloat32Array()
	for value: int in values:
		scaled.append(float(value - least) / maxi(most - least, 1))
	return scaled


## The offset, in walk frames, whose line has the least error.
static func _best_offset(cross_shape: PackedFloat32Array, walk_shape: PackedFloat32Array) -> float:
	var best_offset := 0.0
	var best_error := INF
	for k: int in int(WALK_FRAMES / OFFSET_STEP):
		var error := _error(cross_shape, walk_shape, k * OFFSET_STEP)
		if error < best_error:
			best_error = error
			best_offset = k * OFFSET_STEP
	return best_offset


## Mean distance between each cross_walk frame's scaled stride and the walk's where the line puts it.
static func _error(cross_shape: PackedFloat32Array, walk_shape: PackedFloat32Array,
		offset: float) -> float:
	var total := 0.0
	for c: int in cross_shape.size():
		var position := fposmod(c * _ratio() + offset, WALK_FRAMES)
		total += absf(cross_shape[c] - _walk_at(walk_shape, position))
	return total / cross_shape.size()


## The walk's scaled stride at a position between frames, on the line between the two around it.
static func _walk_at(walk_shape: PackedFloat32Array, position: float) -> float:
	var below := int(position)
	return lerpf(walk_shape[below], walk_shape[(below + 1) % WALK_FRAMES], position - below)


static func _ratio() -> float:
	return float(WALK_FRAMES) / CROSS_WALK_FRAMES


static func _load_sheet(file_name: String, frames: int) -> Image:
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(SPRITE_DIR + file_name))
	if sheet == null or sheet.get_size() != Vector2i(CELL * frames, CELL):
		push_error("%s: missing, or not %d cells of %d px" % [file_name, frames, CELL])
		return null
	sheet.convert(Image.FORMAT_RGBA8)
	return sheet
