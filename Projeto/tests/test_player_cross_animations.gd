# Checks the crucifix animations in player.tscn. cross_idle and cross_walk exist, and each frame is
# the next 384 x 384 cell of its _384 sheet, in order, lasting one frame. Each loops like the
# animation it follows and lasts as long per loop (frames over speed): PlayerAnimation scales walk
# by its frames and speed to keep the feet on the ground, so the same scale then fits cross_walk.
# The Sprite still starts on idle: a preview left on in the editor would change it.
# Each crucifix sheet faces the way its plain sheet does: player.gd turns the Sprite for every
# animation alike (wall_slide, stored turned over, is turned by PlayerAnimation), so a sheet drawn
# facing the other way would walk backwards. The man's average pose over a sheet's cells is
# compared with the plain sheet's, as drawn and mirrored, once their centres line up: as drawn must
# match clearly better. Their bodies must also stand at the same x, the mean over the cycle of the
# drawn pixels' x, each pixel weighing alike. The body, not the feet: cross_walk's stride differs
# from walk's, so at a swap its feet jump whatever its x, and the body is what the eye follows.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_player_cross_animations.gd
extends SceneTree

const PLAYER_SCENE: String = "res://scenes/characters/player/player.tscn"
const SHEET_DIR: String = "res://assets/sprites/player/"
const CELL: float = 384.0
const IDLE: StringName = &"idle"
## Each crucifix animation: the one it follows, its sheet, its number of frames and the sheet of
## the one it follows.
const CROSS: Dictionary = {
	&"cross_idle": {"like": &"idle", "sheet": "main_character_cross_idle_384.png", "frames": 4,
			"like_sheet": "main_character_idle_384.png"},
	&"cross_walk": {"like": &"walk", "sheet": "main_character_cross_walk_384.png", "frames": 9,
			"like_sheet": "main_character_walk_384.png"},
}
## A pixel counts as drawn from this alpha up (0 to 255), as in make_player_cells.gd.
const DRAWN_ALPHA: int = 128
## Every POSE_STEP-th pixel across and down a cell is sampled to compare poses: a silhouette needs
## no more.
const POSE_STEP: int = 2
## As drawn, a crucifix pose must differ from its plain pose by less than this share of the
## mirrored difference, so a sheet that faces neither way clearly fails. Measured: 0.76 walking,
## 0.48 standing; with 2 of the 9 cross_walk cells turned the wrong way, 0.91.
const FACING_MARGIN: float = 0.9

var _failures: int = 0


func _initialize() -> void:
	# A script error does not end a SceneTree script, so a scene that fails to load would hang here.
	var scene := load(PLAYER_SCENE) as PackedScene
	if scene == null:
		printerr("player.tscn did not load: open the project in the editor to import it")
		quit(1)
		return
	var player: Node = scene.instantiate()
	var sprite := player.get_node("Sprite") as AnimatedSprite2D
	for animation: StringName in CROSS:
		_check(sprite.sprite_frames, animation, CROSS[animation])
		_check_facing(sprite.sprite_frames, animation, CROSS[animation])
	_expect(sprite.animation == IDLE and sprite.autoplay == String(IDLE),
			"the Sprite starts on %s, autoplay %s" % [sprite.animation, sprite.autoplay])
	player.free()
	print("PASS" if _failures == 0 else "FAIL: %d" % _failures)
	quit(0 if _failures == 0 else 1)


func _check(frames: SpriteFrames, animation: StringName, spec: Dictionary) -> void:
	if not frames.has_animation(animation):
		_expect(false, "%s is missing" % animation)
		return
	var like: StringName = spec["like"]
	var count: int = spec["frames"]
	var sheet: String = SHEET_DIR + spec["sheet"]
	_expect(frames.get_frame_count(animation) == count,
			"%s has %d frames, not %d" % [animation, frames.get_frame_count(animation), count])
	_expect(frames.get_animation_loop(animation) == frames.get_animation_loop(like),
			"%s loops unlike %s" % [animation, like])
	_expect(is_equal_approx(_loop_time(frames, animation), _loop_time(frames, like)),
			"%s lasts %.3f s per loop, %s %.3f s" % [animation, _loop_time(frames, animation),
			like, _loop_time(frames, like)])
	for i: int in frames.get_frame_count(animation):
		var cell := frames.get_frame_texture(animation, i) as AtlasTexture
		if cell == null or cell.atlas == null:
			_expect(false, "%s frame %d is not a cell of a sheet" % [animation, i])
			continue
		_expect(cell.atlas.resource_path == sheet,
				"%s frame %d comes from %s" % [animation, i, cell.atlas.resource_path])
		_expect(cell.region == Rect2(i * CELL, 0.0, CELL, CELL),
				"%s frame %d is the cell at %s" % [animation, i, cell.region])
		_expect(is_equal_approx(frames.get_frame_duration(animation, i), 1.0),
				"%s frame %d lasts %.2f frames" % [animation, i,
				frames.get_frame_duration(animation, i)])


func _check_facing(frames: SpriteFrames, animation: StringName, spec: Dictionary) -> void:
	var like: StringName = spec["like"]
	var cross := _mean_pose(spec["sheet"], spec["frames"])
	var plain := _mean_pose(spec["like_sheet"], frames.get_frame_count(like))
	if cross.is_empty() or plain.is_empty():
		_expect(false, "%s: a sheet in %s is missing or not one %d px cell per frame"
				% [animation, SHEET_DIR, int(CELL)])
		return
	var as_drawn := _pose_difference(plain, cross, false)
	var mirrored := _pose_difference(plain, cross, true)
	var body_gap := (_centre_x(cross, false) - _centre_x(plain, false)) * POSE_STEP
	print("%s against %s: pose difference %.4f as drawn, %.4f mirrored; body %+.1f px across"
			% [animation, like, as_drawn, mirrored, body_gap])
	_expect(as_drawn < FACING_MARGIN * mirrored, "%s does not clearly face like %s"
			% [animation, like])
	# One sampled pixel is as fine as the poses measure.
	_expect(absf(body_gap) <= POSE_STEP, "%s's body stands %+.1f px across from %s's"
			% [animation, body_gap, like])


## The man's average pose over a sheet's cells: how often each sampled pixel is drawn (0 to 1).
## Read from the PNG, not the import, so the sheet on disk is what is checked. Empty if the sheet is
## missing or is not a row of `cells` cells: reading past its end would stop the script, not fail.
func _mean_pose(file_name: String, cells: int) -> PackedFloat32Array:
	var pose := PackedFloat32Array()
	var image := Image.load_from_file(_sheet_file(file_name))
	if image == null or image.get_size() != Vector2i(int(CELL) * cells, int(CELL)):
		return pose
	image.convert(Image.FORMAT_RGBA8)
	var data := image.get_data()
	var width := image.get_width()
	var side := _pose_side()
	pose.resize(side * side)
	for cell: int in cells:
		for y: int in side:
			for x: int in side:
				var pixel := y * POSE_STEP * width + cell * int(CELL) + x * POSE_STEP
				if data[pixel * 4 + 3] >= DRAWN_ALPHA:
					pose[y * side + x] += 1.0 / cells
	return pose


## Mean difference per sampled pixel between pose a and pose b, b mirrored or not and moved across
## so its centre falls on a's.
func _pose_difference(a: PackedFloat32Array, b: PackedFloat32Array, mirrored: bool) -> float:
	var side := _pose_side()
	var shift := roundi(_centre_x(a, false) - _centre_x(b, mirrored))
	var total := 0.0
	for y: int in side:
		for x: int in side:
			var from := x - shift
			var moved := 0.0
			if from >= 0 and from < side:
				moved = b[y * side + (side - 1 - from if mirrored else from)]
			total += absf(a[y * side + x] - moved)
	return total / (side * side)


## Mean x of a pose, in sampled pixels, mirrored or not. Over a mean pose, it is the mean over the
## cycle of the drawn pixels' x, each pixel weighing alike.
func _centre_x(pose: PackedFloat32Array, mirrored: bool) -> float:
	var side := _pose_side()
	var weight := 0.0
	var sum := 0.0
	for y: int in side:
		for x: int in side:
			weight += pose[y * side + x]
			sum += pose[y * side + x] * x
	if weight == 0.0:
		return side / 2.0
	var centre := sum / weight
	return side - 1 - centre if mirrored else centre


## Where a sheet's PNG is on disk.
func _sheet_file(file_name: String) -> String:
	return ProjectSettings.globalize_path(SHEET_DIR + file_name)


func _pose_side() -> int:
	return int(CELL / POSE_STEP)


func _loop_time(frames: SpriteFrames, animation: StringName) -> float:
	return frames.get_frame_count(animation) / frames.get_animation_speed(animation)


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + failure)
