extends "res://tests/support/base_test.gd"

const LitLevel = preload("res://tests/support/lit_level.gd")
const SceneSignature = preload("res://tests/support/scene_signature.gd")
const FIRES_PATH: NodePath = ^"ProtoFires"
const TILES_PATH: NodePath = ^"Tiles"
const SHEET_SCALES: Dictionary[String, float] = {"fire_bonfire_sheet.png": 0.45, "fire_low_sheet.png": 0.4,
		"fire_leaning_sheet.png": 0.5, "fire_creeping_sheet.png": 0.45}
const LEAD_SHARE := Vector2(0.16, 0.40)
const COMPANION_SHARE := Vector2(0.6, 0.85)
const SHARE_SLACK: float = 0.001
const ANGLE_SLACK: float = 0.001
const BIG_LIGHT_RADIUS: float = 950.0
const RADIUS_SLACK: float = 1.0
const LIT_SPACING_TILES: float = 20.0
const LIT_COVER_TILES: float = 22.0
const WRONG_SHOWN: int = 6

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var level: Node2D = await LitLevel.open(self)
	var tiles := level.get_node(TILES_PATH) as TileMapLayer
	var holder: Node = level.get_node_or_null(FIRES_PATH)
	var fires: Array[Node2D] = []
	if holder != null:
		for child: Node in holder.get_children():
			if child is Node2D and _flame(child) != null:
				fires.append(child as Node2D)
	_check(not fires.is_empty(), "the lit level has small fires (%d)" % fires.size())
	if not fires.is_empty():
		var tile: float = float(tiles.tile_set.tile_size.x) * tiles.global_scale.x
		_each_fire_is_small(fires)
		_every_fire_lies_flat_on_a_floor(fires)
		_only_big_fires_carry_lights(fires)
		_big_fires_spread_along_the_floors(fires, tile)
		_fingerprint(fires)
	await LitLevel.close(self, level)
	quit(1 if _failed else 0)


func _each_fire_is_small(fires: Array[Node2D]) -> void:
	var smallest: float = LEAD_SHARE.x * COMPANION_SHARE.x - SHARE_SLACK
	var largest: float = LEAD_SHARE.y + SHARE_SLACK
	var seen := Vector2(INF, -INF)
	var wrong := PackedStringArray()
	for fire: Node2D in fires:
		var share: float = _share(fire)
		seen = Vector2(minf(seen.x, share), maxf(seen.y, share))
		if is_nan(share) or share < smallest or share > largest:
			wrong.append("%s at %s" % ["unknown sheet" if is_nan(share) else "%.3f" % share, fire.global_position])
	_check(wrong.is_empty(), ("each of %d fires is %.3f to %.3f of its sheet's size, within a group's first at"
			+ " %.2f to %.2f and the others %.2f to %.2f of it (measured %.3f to %.3f)%s")
			% [fires.size(), smallest, largest, LEAD_SHARE.x, LEAD_SHARE.y, COMPANION_SHARE.x, COMPANION_SHARE.y,
			seen.x, seen.y, _listed(wrong)])


func _every_fire_lies_flat_on_a_floor(fires: Array[Node2D]) -> void:
	var flat: int = 0
	var wrong := PackedStringArray()
	for fire: Node2D in fires:
		if _side(fire) != 0:
			wrong.append("%s lies at %.1f degrees" % [fire.global_position, rad_to_deg(fire.global_rotation)])
		elif _flame(fire).flip_h:
			wrong.append("%s is mirrored" % fire.global_position)
		else:
			flat += 1
	_check(wrong.is_empty(), ("all %d fires lie flat on floors, unmirrored, none on a wall (%d)%s")
			% [fires.size(), flat, _listed(wrong)])


func _only_big_fires_carry_lights(fires: Array[Node2D]) -> void:
	var big: int = 0
	var wrong := PackedStringArray()
	for fire: Node2D in fires:
		var lights: int = 0
		for child: Node in fire.get_children():
			lights += 1 if child is Light2D else 0
		if _has_big_light(fire):
			big += 1
			if _side(fire) != 0:
				wrong.append("%s has the big light on a wall" % fire.global_position)
		elif lights > 0:
			wrong.append("%s carries %d lights without the big one" % [fire.global_position, lights])
	_check(big > 0 and wrong.is_empty(), ("%d of %d fires carry the big light (%.0f px), all on floors, and the"
			+ " others carry no light of their own%s") % [big, fires.size(), BIG_LIGHT_RADIUS, _listed(wrong)])


func _big_fires_spread_along_the_floors(fires: Array[Node2D], tile: float) -> void:
	var lit: Array[Vector2] = []
	for fire: Node2D in fires:
		if _has_big_light(fire):
			lit.append(fire.global_position)
	var closest: float = INF
	for a: int in lit.size():
		for b: int in range(a + 1, lit.size()):
			closest = minf(closest, lit[a].distance_to(lit[b]))
	var farthest: float = 0.0
	var uncovered := PackedStringArray()
	for fire: Node2D in fires:
		if _side(fire) != 0:
			continue
		var nearest: float = INF
		for at: Vector2 in lit:
			nearest = minf(nearest, at.distance_to(fire.global_position))
		farthest = maxf(farthest, nearest)
		if nearest > LIT_COVER_TILES * tile:
			uncovered.append("%s (%.1f tiles)" % [fire.global_position, nearest / tile])
	_check(not lit.is_empty() and closest >= LIT_SPACING_TILES * tile and uncovered.is_empty(),
			("no two of the %d fires with the big light are closer than %.0f tiles (closest %.1f), and every floor"
			+ " fire has one within %.0f tiles (farthest %.1f)%s") % [lit.size(), LIT_SPACING_TILES, closest / tile,
			LIT_COVER_TILES, farthest / tile, _listed(uncovered)])


func _fingerprint(fires: Array[Node2D]) -> void:
	var ordered: Array[Node2D] = fires.duplicate()
	ordered.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.x < b.global_position.x or (a.global_position.x == b.global_position.x
				and a.global_position.y < b.global_position.y))
	var lines := PackedStringArray()
	for fire: Node2D in ordered:
		var flame: Sprite2D = _flame(fire)
		lines.append("%s %.2f %s %s %.4f %s" % [SceneSignature.describe(fire.global_position),
				rad_to_deg(fire.global_rotation), flame.flip_h, flame.texture.resource_path.get_file(),
				flame.scale.x, _has_big_light(fire)])
	var fingerprint: String = SceneSignature.of_lines(lines)
	print("fingerprint of the %d fires: %s" % [fires.size(), fingerprint])
	var expected: String = SceneSignature.expected()
	if not expected.is_empty():
		_check(fingerprint == expected, "every fire is where it was (%s, expected %s)" % [fingerprint, expected])


func _side(fire: Node2D) -> int:
	var angle: float = wrapf(fire.global_rotation, -PI, PI)
	for side: int in [-1, 0, 1]:
		if absf(angle - float(side) * PI * 0.5) < ANGLE_SLACK:
			return side
	return -2


func _share(fire: Node2D) -> float:
	var flame: Sprite2D = _flame(fire)
	var sheet: String = flame.texture.resource_path.get_file() if flame.texture != null else ""
	if not SHEET_SCALES.has(sheet):
		return NAN
	return flame.scale.x / SHEET_SCALES[sheet]


func _has_big_light(fire: Node) -> bool:
	for child: Node in fire.get_children():
		var light := child as PointLight2D
		if light != null and light.texture != null and absf(light.texture_scale
				* float(light.texture.get_width()) * 0.5 - BIG_LIGHT_RADIUS) <= RADIUS_SLACK:
			return true
	return false


func _flame(fire: Node) -> Sprite2D:
	for child: Node in fire.get_children():
		var flame := child as Sprite2D
		if flame != null and flame.hframes > 1:
			return flame
	return null


func _listed(wrong: PackedStringArray) -> String:
	return "" if wrong.is_empty() else "; %d wrong, the first: %s" % [wrong.size(), ", ".join(wrong.slice(0, WRONG_SHOWN))]


func _check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	_failed = _failed or not passed
