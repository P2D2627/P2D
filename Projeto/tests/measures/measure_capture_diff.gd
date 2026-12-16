extends SceneTree

const A_ARG: String = "--a="
const B_ARG: String = "--b="
const SHOTS_ARG: String = "--shots="
const GRID_CELLS: int = 32
const SURROUND: int = 6
const LUMA := Vector3(0.2126, 0.7152, 0.0722)
const DIFF_GAIN: float = 6.0
const CHANGE_MARK := Color(1.0, 0.0, 0.0)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var dir_a: String = ""
	var dir_b: String = ""
	var shots_dir: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(A_ARG):
			dir_a = argument.trim_prefix(A_ARG)
		elif argument.begins_with(B_ARG):
			dir_b = argument.trim_prefix(B_ARG)
		elif argument.begins_with(SHOTS_ARG):
			shots_dir = argument.trim_prefix(SHOTS_ARG)
	if dir_a.is_empty() or dir_b.is_empty() or shots_dir.is_empty():
		push_error("measure_capture_diff: give --a=<dir>, --b=<dir> and --shots=<dir>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(shots_dir)
	var names_a: PackedStringArray = DirAccess.get_files_at(dir_a)
	var names_b: PackedStringArray = DirAccess.get_files_at(dir_b)
	var shared := PackedStringArray()
	for filename: String in names_a:
		if filename.ends_with(".png") and names_b.has(filename):
			shared.append(filename)
	shared.sort()
	if shared.is_empty():
		push_error("measure_capture_diff: no PNG shared by both folders")
		quit(1)
		return
	var worst_average: float = 0.0
	var worst_most: float = 0.0
	var worst_stand_out: float = 0.0
	for filename: String in shared:
		var image_a: Image = Image.load_from_file(dir_a.path_join(filename))
		var image_b: Image = Image.load_from_file(dir_b.path_join(filename))
		if image_a.get_size() != image_b.get_size():
			print("%s: skipped, sizes differ (%s vs %s)" % [filename, image_a.get_size(), image_b.get_size()])
			continue
		var result: PackedFloat32Array = _grid_change(image_a, image_b)
		worst_average = maxf(worst_average, result[0])
		worst_most = maxf(worst_most, result[1])
		worst_stand_out = maxf(worst_stand_out, result[2])
		print("%s: changes %.1f on average, adds %.1f at most, a cell stands out by %.1f at (%d%%, %d%%), luma 0-255"
				% [filename, result[0], result[1], result[2], roundi(result[3]), roundi(result[4])])
		_diff_sheet(image_a, image_b).save_png(shots_dir.path_join("diff_%s" % filename))
	print("worst of %d files: average %.1f, most %.1f, stand out %.1f, luma 0-255"
			% [shared.size(), worst_average, worst_most, worst_stand_out])
	quit(0)


func _grid_change(image_a: Image, image_b: Image) -> PackedFloat32Array:
	var across: int = GRID_CELLS
	var down: int = maxi(1, roundi(GRID_CELLS * float(image_a.get_height()) / image_a.get_width()))
	var grids: Array[Image] = []
	for shot: Image in [image_a, image_b]:
		var grid: Image = shot.duplicate() as Image
		grid.convert(Image.FORMAT_RGB8)
		grid.resize(across, down, Image.INTERPOLATE_TRILINEAR)
		grids.append(grid)
	var change := PackedFloat32Array()
	change.resize(across * down)
	var total: float = 0.0
	var most: float = 0.0
	for y: int in down:
		for x: int in across:
			var before: Color = grids[0].get_pixel(x, y)
			var after: Color = grids[1].get_pixel(x, y)
			var added: float = Vector3(after.r - before.r, after.g - before.g, after.b - before.b).dot(LUMA) * 255.0
			change[y * across + x] = added
			total += absf(added)
			most = maxf(most, absf(added))
	var stand_out: float = 0.0
	var where := Vector2i.ZERO
	for y: int in down:
		for x: int in across:
			var sum: float = 0.0
			var cells: int = 0
			for v: int in range(maxi(0, y - SURROUND), mini(down, y + SURROUND + 1)):
				for u: int in range(maxi(0, x - SURROUND), mini(across, x + SURROUND + 1)):
					sum += change[v * across + u]
					cells += 1
			var excess: float = absf(change[y * across + x]) - sum / cells
			if excess > stand_out:
				stand_out = excess
				where = Vector2i(x, y)
	return PackedFloat32Array([total / change.size(), most, stand_out,
			100.0 * (where.x + 0.5) / across, 100.0 * (where.y + 0.5) / down])


func _diff_sheet(image_a: Image, image_b: Image) -> Image:
	var size: Vector2i = image_a.get_size()
	var before: Image = image_a.duplicate() as Image
	var after: Image = image_b.duplicate() as Image
	before.convert(Image.FORMAT_RGB8)
	after.convert(Image.FORMAT_RGB8)
	var diff := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	var marked: Image = before.duplicate() as Image
	for y: int in size.y:
		for x: int in size.x:
			var was: Color = before.get_pixel(x, y)
			var now: Color = after.get_pixel(x, y)
			var change: float = clampf(maxf(maxf(absf(now.r - was.r), absf(now.g - was.g)), absf(now.b - was.b))
					* DIFF_GAIN, 0.0, 1.0)
			diff.set_pixel(x, y, Color(change, change, change))
			marked.set_pixel(x, y, was.lerp(CHANGE_MARK, change))
	var sheet := Image.create(size.x * 2, size.y * 2, false, Image.FORMAT_RGB8)
	var whole := Rect2i(Vector2i.ZERO, size)
	sheet.blit_rect(before, whole, Vector2i.ZERO)
	sheet.blit_rect(after, whole, Vector2i(size.x, 0))
	sheet.blit_rect(diff, whole, Vector2i(0, size.y))
	sheet.blit_rect(marked, whole, size)
	return sheet
