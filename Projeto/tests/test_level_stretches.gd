extends "res://tests/support/player_test.gd"

const LevelStretches := preload("res://scenes/others/path_cover/level_stretches.gd")
const StretchReach := preload("res://scenes/others/path_cover/stretch_reach.gd")
const StretchSplitter := preload("res://scenes/others/path_cover/stretch_splitter.gd")
const LEVELS: Dictionary[String, String] = {
	"res://scenes/levels/lust/level1_lit.tscn": "res://scenes/levels/lust/level1_stretches.res",
	"res://scenes/levels/gluttony/level2_lit.tscn": "res://scenes/levels/gluttony/level2_stretches.res",
	"res://scenes/levels/greed/level3_lit.tscn":"res://scenes/levels/greed/level3_stretches.res",
}
const BUILD_AGAIN: String = "run scenes/others/path_cover/builders/build_level_stretches.gd"
const SAMPLE: int = 400
const SAMPLE_SEED: int = 7


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	for path: String in LEVELS:
		var level: Level = (load(path) as PackedScene).instantiate() as Level
		var stretches: LevelStretches = load(LEVELS[path]) as LevelStretches
		var rocks: RockMap = RockMap.new(level.get_rock_tiles())
		var file: String = LEVELS[path].get_file()
		results.append(_the_key_is_the_levels(file, level, rocks, stretches))
		results.append(_the_split_is_todays(file, rocks, stretches))
		results.append(_all_he_can_reach_has_a_stretch(file, level, rocks, stretches))
		results.append(_the_table_is_the_walk(file, stretches))
		results.append(_the_picture_shows_the_labels(file, stretches))
		level.free()
	finish(results)


func _the_key_is_the_levels(file: String, level: Level, rocks: RockMap, stretches: LevelStretches) -> bool:
	var gates: Array[Rect2i] = LevelStretches.cells_of(LevelStretches.gates_in(level), rocks)
	var key: int = LevelStretches.key_of(rocks.get_cells(), rocks.size, gates)
	return report(key == stretches.key, "%s is of its level's rock and %d gates as they are today: %s"
			% [file, gates.size(), "yes" if key == stretches.key else "no, " + BUILD_AGAIN])


func _the_split_is_todays(file: String, rocks: RockMap, stretches: LevelStretches) -> bool:
	var split: StretchSplitter = StretchSplitter.new(rocks.get_cells(), rocks.size, stretches.gates)
	var same: bool = split.labels == stretches.labels and split.links() == stretches.links \
			and split.gate_labels == stretches.gate_labels and split.count == stretches.count
	return report(same and not stretches.gate_labels.has(0), "%s has the %d stretches the splitter gives today: %s, its gates are %s"
			% [file, split.count, "yes" if same else "no, " + BUILD_AGAIN, stretches.gate_labels])


func _all_he_can_reach_has_a_stretch(file: String, level: Level, rocks: RockMap, stretches: LevelStretches) -> bool:
	var man: Vector2i = rocks.cell_at(level.player.global_position - Vector2(0.0, Gate.TILE / 2.0))
	var space: RockMap.OpenSpace = rocks.open_space(man)
	var reached: int = 0
	var missing: int = 0
	if space != null:
		for cell: int in space.cells.size():
			if space.cells[cell] == RockMap.REACHED:
				reached += 1
				missing += int(stretches.labels[cell] == 0)
	return report(reached > 0 and missing == 0, "%s: of the %d cells the man can reach, %d are in no stretch"
			% [file, reached, missing])


func _the_table_is_the_walk(file: String, stretches: LevelStretches) -> bool:
	var reach: StretchReach = StretchReach.new(stretches.labels, stretches.size)
	var wrong: int = 0
	for cell: Vector2i in _some_cells(stretches):
		var index: int = cell.y * stretches.size.x + cell.x
		var around: Array[PackedInt32Array] = []
		for other: int in reach.touching(index):
			around.append(reach.from(other))
		wrong += int(stretches.near_to(cell) != StretchReach.held(reach.from(index), around, stretches.labels[index]))
	return report(wrong == 0, "%s: in %d of %d cells the table is not what the walk gives" % [file, wrong, SAMPLE])


func _the_picture_shows_the_labels(file: String, stretches: LevelStretches) -> bool:
	var image: Image = stretches.picture.get_image()
	var right_size: bool = image.get_size() == stretches.size * LevelStretches.TEXELS
	var wrong: int = 0
	for cell: Vector2i in _some_cells(stretches):
		var texel: Color = image.get_pixelv(cell * LevelStretches.TEXELS)
		if Vector2i(texel.r8, texel.g8) != LevelStretches.texel_of(stretches.label_at(cell), LevelStretches.FULL_AMOUNT):
			wrong += 1
	return report(right_size and wrong == 0, "%s: a picture of %s, %d of %d cells with another stretch"
			% [file, image.get_size(), wrong, SAMPLE])


func _some_cells(stretches: LevelStretches) -> Array[Vector2i]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = SAMPLE_SEED
	var cells: Array[Vector2i] = []
	while cells.size() < SAMPLE:
		var cell: Vector2i = Vector2i(random.randi_range(0, stretches.size.x - 1), random.randi_range(0, stretches.size.y - 1))
		if stretches.label_at(cell) > 0:
			cells.append(cell)
	return cells
