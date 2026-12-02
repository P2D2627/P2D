extends SceneTree
## Builds the player's sprite sheets in 384 x 384 cells from the artists' sheets, the way the
## first ones were made: each frame scaled down and pasted at the same spot in its cell, so the
## feet sit on the line y = 368 in every animation (see the Sprite node in player.tscn).
##
## Check every sheet against its file, writing nothing:
##   godot --headless --path Projeto --script res://tests/tools/make_player_cells.gd
## Write the named sheets, as <name>_384.png beside the source:
##   godot ... --script res://tests/tools/make_player_cells.gd -- --write <name> [<name> ...]
##
## Exits with 1 if a sheet is missing, has another size or does not match its build.

const SPRITE_DIR := "res://assets/sprites/player/"
const CELL := 384
## A pixel counts as drawn from this alpha up (0 to 255).
const DRAWN_ALPHA := 128
## Mean alpha difference (0 to 255) above which a file no longer matches its build. Measured on
## the first two sheets: their own build differs by 0.45 to 0.64 (another resampler), the build
## 1 px off by 1.21 to 1.59, and the walk scaled 1 px bigger by 0.93.
const MATCH_TOLERANCE := 0.9

## Source sheet: frames in it, side each frame is scaled to, top-left corner of the frame in its
## cell. The walk frames (1000 px) go to 371 px so the man is as tall as in the idle (2080 to
## 384). The cross walk sits 8 px lower than the walk: in its source the feet are 22 px higher.
## Mirror flips each frame across first: the art faces left, as player.gd turns the Sprite for
## every animation alike, except wall_slide (stored turned over and turned by PlayerAnimation);
## the cross walk was drawn facing right. Its x puts its body where the walk's is, not its feet:
## the strides differ, so at a swap the feet jump whatever the x, while the body jumps least at -9
## (README, the player's sprite; test_player_cross_animations.gd checks the body). Each frame is
## cut to its cell: for the cross walk, its first 9 columns and last 2 rows, where nothing is
## drawn (the man starts 73 px into the frame, see drawn columns; rows 953 of 1000 on are empty).
const SHEETS := {
	"main_character_idle": {"frames": 4, "side": 384, "at": Vector2i(0, 0), "mirror": false},
	"main_character_walk": {"frames": 12, "side": 371, "at": Vector2i(7, 7), "mirror": false},
	"main_character_cross_idle": {"frames": 4, "side": 384, "at": Vector2i(0, 0), "mirror": false},
	"main_character_cross_walk": {"frames": 9, "side": 371, "at": Vector2i(-9, 15),
			"mirror": true},
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var writing := args.has("--write")
	var ok := true
	for sheet_name: String in SHEETS:
		if writing and not args.has(sheet_name):
			continue
		ok = _run(sheet_name, writing) and ok
	quit(0 if ok else 1)


## Scales each square frame of `source` to `side` px, flipped across if `mirror`, and pastes it at
## `at` in its own cell, cut to the cell. Returns null if the source is not a row of `frames`
## square frames.
static func build(source: Image, frames: int, side: int, at: Vector2i, mirror: bool) -> Image:
	var frame_side := source.get_height()
	if source.get_width() != frame_side * frames:
		return null
	source.convert(Image.FORMAT_RGBA8)
	var sheet := Image.create_empty(CELL * frames, CELL, false, Image.FORMAT_RGBA8)
	for i: int in frames:
		var frame := source.get_region(Rect2i(i * frame_side, 0, frame_side, frame_side))
		if mirror:
			frame.flip_x()
		# Spreads the colour of the edge into the transparent pixels next to it, so the
		# resampling does not pull a dark fringe in from them.
		frame.fix_alpha_edges()
		frame.resize(side, side, Image.INTERPOLATE_LANCZOS)
		# Cut to the cell: blit_rect copies transparent pixels too, so a frame placed off its
		# corner would wipe the edge of the next cell.
		var corner := Vector2i(i * CELL, 0) + at
		var kept := Rect2i(corner, frame.get_size()).intersection(Rect2i(i * CELL, 0, CELL, CELL))
		sheet.blit_rect(frame, Rect2i(kept.position - corner, kept.size), kept.position)
	return sheet


## Mean difference of alpha per pixel (0 to 255) between two images of the same size.
static func alpha_difference(a: Image, b: Image) -> float:
	var data_a := a.get_data()
	var data_b := b.get_data()
	var total := 0
	for i: int in range(3, data_a.size(), 4):
		total += absi(data_a[i] - data_b[i])
	return float(total) / (data_a.size() / 4.0)


## Leftmost and rightmost drawn column over all the cells, counted in a cell (0 to CELL - 1); x is
## CELL and y is -1 if nothing is drawn.
static func drawn_columns(sheet: Image, frames: int) -> Vector2i:
	var data := sheet.get_data()
	var width := sheet.get_width()
	var columns := Vector2i(CELL, -1)
	for cell: int in frames:
		for y: int in CELL:
			for x: int in CELL:
				if data[(y * width + cell * CELL + x) * 4 + 3] >= DRAWN_ALPHA:
					columns = Vector2i(mini(columns.x, x), maxi(columns.y, x))
	return columns


## Lowest drawn row of each cell, where the feet are; -1 for an empty cell.
static func feet_rows(sheet: Image, frames: int) -> PackedInt32Array:
	var data := sheet.get_data()
	var width := sheet.get_width()
	var rows := PackedInt32Array()
	for cell: int in frames:
		var row := -1
		var y := CELL - 1
		while row < 0 and y >= 0:
			for x: int in range(cell * CELL, (cell + 1) * CELL):
				if data[(y * width + x) * 4 + 3] >= DRAWN_ALPHA:
					row = y
					break
			y -= 1
		rows.append(row)
	return rows


func _run(sheet_name: String, writing: bool) -> bool:
	var spec: Dictionary = SHEETS[sheet_name]
	var frames: int = spec["frames"]
	var side: int = spec["side"]
	var at: Vector2i = spec["at"]
	var mirror: bool = spec["mirror"]
	var source := Image.load_from_file(_path(sheet_name + ".png"))
	var built: Image = null
	if source:
		built = build(source, frames, side, at, mirror)
	if built == null:
		push_error("%s: no source with %d square frames" % [sheet_name, frames])
		return false
	var out_path := _path("%s_%d.png" % [sheet_name, CELL])
	if writing and built.save_png(out_path) != OK:
		push_error("%s: could not write %s" % [sheet_name, out_path])
		return false
	if not FileAccess.file_exists(out_path):
		print("%s: no %d file yet" % [sheet_name, CELL])
		return false
	var file := Image.load_from_file(out_path)
	file.convert(Image.FORMAT_RGBA8)
	if file.get_size() != built.get_size():
		print("%s: file is %s, build is %s" % [sheet_name, file.get_size(), built.get_size()])
		return false
	var difference := alpha_difference(file, built)
	print("%s: %d x %d, alpha difference %.2f, feet rows %s, drawn columns %s" % [sheet_name,
			file.get_width(), file.get_height(), difference, feet_rows(file, frames),
			drawn_columns(file, frames)])
	return difference <= MATCH_TOLERANCE


func _path(file_name: String) -> String:
	return ProjectSettings.globalize_path(SPRITE_DIR + file_name)
