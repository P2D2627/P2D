extends "res://tests/support/player_test.gd"

const SPIKES_SCENE: PackedScene = preload("res://scenes/objects/traps/lethal_spikes.tscn")
const MAIN_SCENE_PATH: String = "res://main.tscn"
const BRAMBLE_HURTBOX_PATH: NodePath = ^"BrambleHurtbox"
const BRAMBLE_SHAPE_NAME: NodePath = ^"BrambleHurtboxShape"
const WIDTH_TILES: int = 3
const DEPTH: float = 2.0
const CLEAR_OF_THE_SHAPE: float = 19.0
const INTO_THE_SHAPE: float = 17.0
const LEDGE_BACK: float = 300.0
const LEDGE_PAST_MAN: float = 10.0
const CORNER_X: float = -1500.0
const BASE_X: float = 0.0
const MIDDLE_X: float = 1500.0
const CLEAR_X: float = 3000.0
const INTO_X: float = 4500.0
const TWO_AREAS_X: float = 6000.0
const TIPS_X: float = 7500.0
const PAST_THE_END_X: float = 9000.0
const ABOVE_X: float = 10500.0
const IN_THE_TIPS: float = 32.0
const ABOVE_THE_TIPS: float = 37.0
const PAST_THE_END: float = 10.0
const HEAD_CORNER := Vector2(22.0, -84.0)
const HEAD_TOP := Vector2(10.0, -84.0)
const MIDDLE_FLOOR_HALF: float = 400.0
const FALL_HEIGHT: float = 200.0
const AWAY: float = 1000.0
const WATCH_FRAMES: int = 20
const FALL_FRAMES: int = 120
const LEAVE_FRAMES: int = 3


func _initialize() -> void:
	var results: Array[bool] = []
	var half_box: float = _half_box_width()
	var shape: PackedVector2Array = _bramble_shape()
	results.append(await _standing_by_the_zone("Empty corner", CORNER_X, half_box - DEPTH, false, false))
	results.append(await _standing_by_the_zone("Shape's narrow base", BASE_X, _base_half_width(shape) - DEPTH,
			true, false))
	results.append(await _standing_by_the_zone("On the floor, clear of the shape", CLEAR_X, CLEAR_OF_THE_SHAPE,
			false, true))
	results.append(await _standing_by_the_zone("On the floor, into the shape", INTO_X, INTO_THE_SHAPE, true, true))
	results.append(await _a_fall_into_the_middle_kills())
	var half_strip: float = WIDTH_TILES * LethalSpikes.TILE / 2.0
	results.append(await _feet_in_the_drawing("Feet in the tips", TIPS_X, 0.0, IN_THE_TIPS, true))
	results.append(await _feet_in_the_drawing("Feet above the drawing", ABOVE_X, 0.0, ABOVE_THE_TIPS, false))
	results.append(await _feet_in_the_drawing("Beside the rounded end", PAST_THE_END_X,
			half_strip + _base_half_width(shape) - PAST_THE_END, IN_THE_TIPS, false))
	results.append(_his_head_has_no_corners(shape))
	results.append(await _two_of_his_areas_count_as_one())
	results.append(_every_strip_kills_below_the_cut(_cut_height(shape)))
	finish(results)


func _standing_by_the_zone(what: String, man_x: float, zone_from_middle: float, should_die: bool,
		on_the_base: bool) -> bool:
	var spikes: LethalSpikes = SPIKES_SCENE.instantiate() as LethalSpikes
	spikes.width_tiles = WIDTH_TILES
	var feet_y: float = 0.0 if on_the_base else -spikes.hit_height + DEPTH
	var ledge: StaticBody2D = make_platform(man_x - LEDGE_BACK, man_x + LEDGE_PAST_MAN, feet_y)
	var player: Player = await spawn_on_floor(Vector2(man_x, feet_y))
	if player == null:
		spikes.free()
		ledge.queue_free()
		return report(false, "%s: the man never landed" % what)
	var zone_left: float = player.position.x + zone_from_middle
	spikes.position = Vector2(zone_left + _zone_width(spikes) / 2.0, 0.0)
	root.add_child(spikes)
	var died: bool = await wait_until(player.is_dead, WATCH_FRAMES)
	var from_middle: float = _zone_left(spikes) - player.position.x
	var feet_in: float = player.position.y - (spikes.position.y - spikes.hit_height)
	spikes.queue_free()
	ledge.queue_free()
	await remove_player(player)
	return report(died == should_die,
			"%s: died %s (expected %s), the zone's left edge %.1f px from his middle, his feet %.1f px below its top"
			% [what, died, should_die, from_middle, feet_in])


func _a_fall_into_the_middle_kills() -> bool:
	var floor_body: StaticBody2D = make_platform(MIDDLE_X - MIDDLE_FLOOR_HALF, MIDDLE_X + MIDDLE_FLOOR_HALF)
	var spikes: LethalSpikes = SPIKES_SCENE.instantiate() as LethalSpikes
	spikes.width_tiles = WIDTH_TILES
	spikes.position = Vector2(MIDDLE_X, 0.0)
	root.add_child(spikes)
	var player: Player = spawn_player(Vector2(MIDDLE_X, -FALL_HEIGHT))
	var died: bool = await wait_until(player.is_dead, FALL_FRAMES)
	var cause: StringName = player.get_death_cause()
	var at: Vector2 = player.position
	spikes.queue_free()
	floor_body.queue_free()
	await remove_player(player)
	return report(died and cause == LethalSpikes.CAUSE,
			"Middle: died %s of %s, at (%.1f, %.1f)" % [died, cause, at.x, at.y])


## He stands off the strip's middle by aside, his feet feet_up above its base.
func _feet_in_the_drawing(what: String, strip_x: float, aside: float, feet_up: float, should_die: bool) -> bool:
	var man_x: float = strip_x + aside
	var ledge: StaticBody2D = make_platform(man_x - LEDGE_BACK, man_x + LEDGE_BACK, -feet_up)
	var player: Player = await spawn_on_floor(Vector2(man_x, -feet_up))
	if player == null:
		ledge.queue_free()
		return report(false, "%s: the man never landed" % what)
	var spikes: LethalSpikes = SPIKES_SCENE.instantiate() as LethalSpikes
	spikes.width_tiles = WIDTH_TILES
	spikes.position = Vector2(strip_x, 0.0)
	root.add_child(spikes)
	var died: bool = await wait_until(player.is_dead, WATCH_FRAMES)
	var feet: Vector2 = player.position - spikes.position
	spikes.queue_free()
	ledge.queue_free()
	await remove_player(player)
	return report(died == should_die, "%s: died %s (expected %s), feet %.1f px above the base, %.1f px from the middle"
			% [what, died, should_die, -feet.y, feet.x])


func _his_head_has_no_corners(shape: PackedVector2Array) -> bool:
	var corner: bool = Geometry2D.is_point_in_polygon(HEAD_CORNER, shape)
	var top: bool = Geometry2D.is_point_in_polygon(HEAD_TOP, shape)
	return report(top and not corner, "Head: top in the shape %s, empty corner in it %s" % [top, corner])


func _two_of_his_areas_count_as_one() -> bool:
	var floor_body: StaticBody2D = make_platform(TWO_AREAS_X - MIDDLE_FLOOR_HALF, TWO_AREAS_X + MIDDLE_FLOOR_HALF)
	var player: Player = await spawn_on_floor(Vector2(TWO_AREAS_X, -DEPTH))
	if player == null:
		floor_body.queue_free()
		return report(false, "Two areas: the man never landed")
	var second: Area2D = player.get_node(BRAMBLE_HURTBOX_PATH).duplicate() as Area2D
	player.add_child(second)
	var spikes: LethalSpikes = SPIKES_SCENE.instantiate() as LethalSpikes
	spikes.width_tiles = WIDTH_TILES
	spikes.catches = true
	spikes.position = Vector2(player.position.x, 0.0)
	root.add_child(spikes)
	var caught: bool = await wait_until(player.snag.is_caught, WATCH_FRAMES)
	second.queue_free()
	await wait_frames(LEAVE_FRAMES)
	var held: bool = player.snag.is_caught()
	spikes.position.x += AWAY
	await wait_frames(LEAVE_FRAMES)
	var let_go: bool = not player.snag.is_caught()
	spikes.queue_free()
	floor_body.queue_free()
	await remove_player(player)
	return report(caught and held and let_go,
			"Two areas: caught %s, still caught with one of them left in %s, let go when the last one left %s"
			% [caught, held, let_go])


func _every_strip_kills_below_the_cut(cut: float) -> bool:
	var main: Node = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	var entries: Array = main.get(&"levels")
	var strips: int = 0
	var tallest: float = 0.0
	var where: String = "none"
	for entry: LevelEntry in entries:
		var level: Node = entry.scene.instantiate()
		for node: Node in level.find_children("*", "Area2D", true, false):
			var strip: LethalSpikes = node as LethalSpikes
			if strip == null:
				continue
			strips += 1
			if maxf(strip.hit_height, strip.tips_height) > tallest:
				tallest = maxf(strip.hit_height, strip.tips_height)
				where = "%s in %s" % [strip.name, entry.scene.resource_path]
		level.free()
	main.free()
	return report(strips > 0 and tallest < cut,
			"Levels: %d strips, the tallest part that kills %.0f px (%s); the shape narrows below %.0f px"
			% [strips, tallest, where, cut])


func _half_box_width() -> float:
	var player: Player = PLAYER_SCENE.instantiate() as Player
	var half: float = body_size(player).x / 2.0
	player.free()
	return half


func _bramble_shape() -> PackedVector2Array:
	var player: Player = PLAYER_SCENE.instantiate() as Player
	var hurtbox: Area2D = player.get_node(BRAMBLE_HURTBOX_PATH) as Area2D
	var node: CollisionShape2D = hurtbox.get_node(BRAMBLE_SHAPE_NAME) as CollisionShape2D
	var points: PackedVector2Array = hurtbox.transform * node.transform * (node.shape as ConvexPolygonShape2D).points
	player.free()
	return points


func _base_half_width(shape: PackedVector2Array) -> float:
	var bottom: float = _bottom(shape)
	var half: float = 0.0
	for point: Vector2 in shape:
		if is_equal_approx(point.y, bottom):
			half = maxf(half, absf(point.x))
	return half


func _cut_height(shape: PackedVector2Array) -> float:
	var widest: float = 0.0
	for point: Vector2 in shape:
		widest = maxf(widest, absf(point.x))
	var cut_y: float = -INF
	for point: Vector2 in shape:
		if is_equal_approx(absf(point.x), widest):
			cut_y = maxf(cut_y, point.y)
	return _bottom(shape) - cut_y


func _bottom(shape: PackedVector2Array) -> float:
	var bottom: float = -INF
	for point: Vector2 in shape:
		bottom = maxf(bottom, point.y)
	return bottom


func _zone_width(spikes: LethalSpikes) -> float:
	return WIDTH_TILES * LethalSpikes.TILE - 2.0 * spikes.side_inset


func _zone_left(spikes: LethalSpikes) -> float:
	var shape: CollisionShape2D = spikes.get_node(^"%Shape") as CollisionShape2D
	return shape.global_position.x - (shape.shape as RectangleShape2D).size.x / 2.0
