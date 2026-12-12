# Checks phase 3's wind: floor vents blowing up and ceiling vents blowing down taking turns across the shaft,
# none over the finish pad, and a few vents on the walls, all blowing all the time and unseen; nothing in the shaft stops them, and none blows out of it.
extends "res://tests/support/player_test.gd"

const SCENE_PATH: String = "res://scenes/levels/gluttony/level2.tscn"
const TILE: float = 48.0
## The shaft: its air between the walls' faces, and the rows it falls through.
const LEFT_FACE: float = 48.0
const RIGHT_FACE: float = 4416.0
const FIRST_ROW: int = 18
const LAST_ROW: int = 224
const FLOOR_Y: float = 226.0 * TILE
const CEILING_Y: float = 18.0 * TILE
## The finish pad and the entry hole, in px across: no vent under or over them.
const PAD: Vector2 = Vector2(23.0 * TILE, 28.0 * TILE)
const HOLE: Vector2 = Vector2(46.0 * TILE, 50.0 * TILE)
## The width of one floor or ceiling slot; the slots take turns, floor first.
const SLOT: float = 3.0 * TILE
const MIN_FLOOR_VENTS: int = 12
const MIN_CEILING_VENTS: int = 12
## The walls' vents: a few, this many rows apart at least.
const MIN_WALL_VENTS: int = 6
const MAX_WALL_VENTS: int = 24
const MIN_WALL_GAP: int = 15
const WALL_STRIPS: Array[String] = ["Spikes168", "Spikes169", "Spikes174", "Spikes175"]
## The most of the streaks' usual look that shows.
const MAX_OPACITY: float = 0.3
## The least share of the shaft's air a gust reaches.
const MIN_COVERAGE: float = 0.3
## A floor gust slows his top fall at least this much, without holding him near still.
const MIN_SLOWING: float = 250.0
const MIN_FALL: float = 150.0
## A ceiling gust throws him down faster than his top fall by at least this much.
const MIN_THROW: float = 200.0
## A wall gust pushes him across at least this fast, in px/s.
const MIN_PUSH: float = 250.0
## How far out from its mouth he is put in a gust, in tiles.
const RIDE_DISTANCE: float = 3.0
const RIDE_FRAMES: int = 20
const HOLD_FRAMES: int = 10
const MAX_WAIT: int = 400


func _initialize() -> void:
	await process_frame
	var level: Level = await _new_level()
	var vents: Array[WindVent] = _phase_3_vents(level)
	var floors: Array[WindVent] = vents.filter(func(v: WindVent) -> bool: return v.name.begins_with("WindP3Floor"))
	var ceilings: Array[WindVent] = vents.filter(func(v: WindVent) -> bool: return v.name.begins_with("WindP3Ceiling"))
	var walls: Array[WindVent] = vents.filter(func(v: WindVent) -> bool: return not (v in floors or v in ceilings))
	var results: Array[bool] = []
	results.append(_floor_and_ceiling_take_turns(floors, ceilings))
	results.append(_a_few_vents_on_each_wall(walls))
	results.append(_no_wall_bush_in_front_of_a_vent(level, walls))
	results.append(await _every_vent_blows_all_the_time_unseen(vents))
	results.append(await _the_gusts_cover_the_shaft(level, vents))
	# Each gust is ridden alone: the others are taken out of the level meanwhile.
	for vent: WindVent in vents:
		vent.get_parent().remove_child(vent)
	results.append(await _a_floor_gust_slows_his_fall(level, floors))
	results.append(await _a_wall_gust_pushes_him_across(level, walls))
	results.append(await _a_ceiling_gust_throws_him_down(level, ceilings))
	for vent: WindVent in vents:
		level.get_node("WindVents").add_child(vent)
	level.queue_free()
	finish(results)


func _floor_and_ceiling_take_turns(floors: Array[WindVent], ceilings: Array[WindVent]) -> bool:
	var wrong: Array[String] = []
	for vent: WindVent in floors + ceilings:
		var on_floor: bool = vent in floors
		var x: float = vent.global_position.x
		var span: Vector2 = Vector2(x - vent.width / 2.0, x + vent.width / 2.0)
		var slot: int = floori((span.x - LEFT_FACE) / SLOT)
		var way: Vector2 = vent.get_blow_direction()
		var keep_off: Vector2 = PAD if on_floor else HOLE
		var ok: bool = is_equal_approx(vent.global_position.y, FLOOR_Y if on_floor else CEILING_Y) \
				and (way.y < -0.99 if on_floor else way.y > 0.99) and slot % 2 == (0 if on_floor else 1) \
				and (span.y <= keep_off.x or span.x >= keep_off.y) and vent.blocking_layers == 0 and _ends_in_the_shaft(vent)
		if not ok:
			wrong.append(String(vent.name))
	return report(floors.size() >= MIN_FLOOR_VENTS and ceilings.size() >= MIN_CEILING_VENTS and wrong.is_empty(),
			"%d floor vents up and %d ceiling vents down, taking turns, none on the pad or the hole %s"
			% [floors.size(), ceilings.size(), wrong])


func _a_few_vents_on_each_wall(walls: Array[WindVent]) -> bool:
	var wrong: Array[String] = []
	var rows: Dictionary[bool, Array] = {true: [], false: []}
	for vent: WindVent in walls:
		var way: Vector2 = vent.get_blow_direction()
		var left: bool = vent.global_position.x < (LEFT_FACE + RIGHT_FACE) / 2.0
		var face: float = LEFT_FACE if left else RIGHT_FACE
		var on_wall: bool = absf(vent.global_position.x - face) <= vent.width / 2.0
		var off_wall: bool = way.x > 0.0 if left else way.x < 0.0
		if not on_wall or not off_wall or absf(way.y) > 0.01 or vent.blocking_layers != 0 or not _ends_in_the_shaft(vent):
			wrong.append(String(vent.name))
		rows[left].append(roundi(vent.global_position.y / TILE))
	for left: bool in rows:
		var wall: Array = rows[left]
		wall.sort()
		for i: int in range(1, wall.size()):
			if wall[i] - wall[i - 1] < MIN_WALL_GAP:
				wrong.append("rows %d and %d" % [wall[i - 1], wall[i]])
	return report(walls.size() >= MIN_WALL_VENTS and walls.size() <= MAX_WALL_VENTS and wrong.is_empty(),
			"%d wall vents, at least %d rows apart, blowing straight off the wall %s" % [walls.size(), MIN_WALL_GAP, wrong])


func _no_wall_bush_in_front_of_a_vent(level: Level, vents: Array[WindVent]) -> bool:
	var wrong: Array[String] = []
	var bushes: Array[Rect2] = []
	for spikes: Node in level.get_node("Spikes").get_children():
		if String(spikes.name).get_slice("_", 0) in WALL_STRIPS:
			var strip: Node2D = spikes as Node2D
			var half: float = int(strip.get("width_tiles")) * TILE / 2.0
			bushes.append(Rect2(strip.global_position.x - TILE, strip.global_position.y - half, 2.0 * TILE,
					2.0 * half))
	for vent: WindVent in vents:
		var mouth: Rect2 = Rect2(vent.global_position.x - TILE, vent.global_position.y - TILE + 1.0, 2.0 * TILE,
				2.0 * TILE - 2.0)
		for bush: Rect2 in bushes:
			if bush.intersects(mouth):
				wrong.append(String(vent.name))
	return report(wrong.is_empty() and bushes.size() > WALL_STRIPS.size(),
			"%d wall strips of bushes left, none in front of a wall vent %s" % [bushes.size(), wrong])


## Every vent blows all the time, its cone hidden and its streaks faint.
func _every_vent_blows_all_the_time_unseen(vents: Array[WindVent]) -> bool:
	await wait_frames(30)
	var wrong: Array[String] = []
	for vent: WindVent in vents:
		if not vent.constant or vent.get_phase() != WindVent.Phase.BLOW or vent.get_blow_share() < 1.0 \
				or vent.show_body or vent.wind_opacity > MAX_OPACITY:
			wrong.append(String(vent.name))
	await wait_frames(5 * 60)
	for vent: WindVent in vents:
		if vent.get_phase() != WindVent.Phase.BLOW or vent.get_blow_share() < 1.0:
			wrong.append("%s stopped" % vent.name)
	return report(wrong.is_empty(), "every vent blows at full strength for 5 s straight, unseen, streaks at most %d%% %s"
			% [roundi(MAX_OPACITY * 100.0), wrong])


## The share of the shaft's air cells some gust reaches.
func _the_gusts_cover_the_shaft(level: Level, vents: Array[WindVent]) -> bool:
	await physics_frame
	var tiles: TileMapLayer = level.get_node("Tiles") as TileMapLayer
	var air: int = 0
	var reached: int = 0
	for row: int in range(FIRST_ROW, LAST_ROW + 1):
		for column: int in range(1, 92):
			if tiles.get_cell_source_id(Vector2i(column, row)) != -1:
				continue
			air += 1
			var centre: Vector2 = Vector2((column + 0.5) * TILE, (row + 0.5) * TILE)
			for vent: WindVent in vents:
				if vent.call("_reaches", centre):
					reached += 1
					break
	var share: float = float(reached) / air
	return report(share >= MIN_COVERAGE, "the gusts reach %d%% of the shaft's air" % roundi(share * 100.0))


## In each floor gust a few tiles up, a man falling at top speed is slowed but keeps falling.
func _a_floor_gust_slows_his_fall(level: Level, vents: Array[WindVent]) -> bool:
	var wrong: Array[String] = []
	var slowest: float = INF
	for vent: WindVent in vents:
		var lowest: float = (await _ride(level, vent)).x
		slowest = minf(slowest, lowest)
		if level.player.stats.max_fall_speed - lowest < MIN_SLOWING or lowest < MIN_FALL:
			wrong.append("%s: down to %.0f px/s" % [vent.name, lowest])
	return report(wrong.is_empty(), ("each up gust slows a top-speed fall by %.0f px/s or more, to no less than %.0f "
			+ "(slowest %.0f) %s") % [MIN_SLOWING, MIN_FALL, slowest, wrong])


## Each wall gust, full, pushes a man a few tiles out across the shaft, and neither up nor down.
func _a_wall_gust_pushes_him_across(level: Level, vents: Array[WindVent]) -> bool:
	var wrong: Array[String] = []
	var weakest: float = INF
	for vent: WindVent in vents:
		level.get_node("WindVents").add_child(vent)
		var way: Vector2 = vent.get_blow_direction()
		var feet: Vector2 = vent.global_position + way * RIDE_DISTANCE * TILE + Vector2.DOWN * TILE
		await wait_until(_held_until_full.bind(level, feet, vent), MAX_WAIT)
		# A vent put back mid-gust blows on him from its next frame on.
		await physics_frame
		var wind: Vector2 = level.player.get_wind()
		vent.get_parent().remove_child(vent)
		var push: float = wind.x * signf(way.x)
		weakest = minf(weakest, push)
		if push < MIN_PUSH or absf(wind.y) > 1.0:
			wrong.append("%s: %s" % [vent.name, wind])
	return report(wrong.is_empty(), "each wall gust pushes him across at %.0f px/s or more (weakest %.0f), not up or down %s"
			% [MIN_PUSH, weakest, wrong])


## In each ceiling gust a few tiles down, a man falling at top speed is thrown down faster.
func _a_ceiling_gust_throws_him_down(level: Level, vents: Array[WindVent]) -> bool:
	var wrong: Array[String] = []
	var weakest: float = INF
	for vent: WindVent in vents:
		var fastest: float = (await _ride(level, vent)).y
		weakest = minf(weakest, fastest)
		if fastest - level.player.stats.max_fall_speed < MIN_THROW:
			wrong.append("%s: up to %.0f px/s" % [vent.name, fastest])
	return report(wrong.is_empty(), "each down gust throws a top-speed fall %.0f px/s faster or more (weakest %.0f) %s"
			% [MIN_THROW, weakest, wrong])


## Holds him in the gust alone until it is full, drops him at top speed: his slowest and fastest fall till he lands.
func _ride(level: Level, vent: WindVent) -> Vector2:
	level.get_node("WindVents").add_child(vent)
	var way: Vector2 = vent.get_blow_direction()
	var feet: Vector2 = vent.global_position + way * RIDE_DISTANCE * TILE + Vector2.DOWN * TILE
	if way.y > 0.99:
		feet += Vector2.DOWN * TILE
	elif way.y < -0.99:
		feet = _high_in_column(level, vent)
	# A vent put back is already at full strength: he is held a few frames so its wind is on him first.
	for frame: int in HOLD_FRAMES:
		_held_until_full(level, feet, vent)
		await physics_frame
	await wait_until(_held_until_full.bind(level, feet, vent), MAX_WAIT)
	level.player.velocity = Vector2(0.0, level.player.stats.max_fall_speed)
	var speeds: Vector2 = Vector2(INF, -INF)
	for frame: int in RIDE_FRAMES:
		await physics_frame
		# A ledge or a bush under him ends the fall: what the gust did before it still counts.
		if level.player.is_on_floor() or level.player.velocity.y < 0.0:
			break
		speeds = Vector2(minf(speeds.x, level.player.velocity.y), maxf(speeds.y, level.player.velocity.y))
	vent.get_parent().remove_child(vent)
	return speeds


## The highest point of a floor vent's column with open air from there down to the vent, up to 30 tiles up.
func _high_in_column(level: Level, vent: WindVent) -> Vector2:
	var tiles: TileMapLayer = level.get_node("Tiles") as TileMapLayer
	var first: int = roundi((vent.global_position.x - vent.width / 2.0) / TILE)
	var last: int = roundi((vent.global_position.x + vent.width / 2.0) / TILE) - 1
	var mouth_row: int = roundi(vent.global_position.y / TILE)
	var up: int = 1
	while up < 30:
		var row: int = mouth_row - up - 3
		var open: bool = true
		for column: int in range(first, last + 1):
			open = open and tiles.get_cell_source_id(Vector2i(column, row)) == -1
		if not open:
			break
		up += 1
	return Vector2(vent.global_position.x, vent.global_position.y - (up - 1) * TILE)


## Nothing stops the wind, so its reach must end inside the shaft, or it would blow on the phases around it.
func _ends_in_the_shaft(vent: WindVent) -> bool:
	var shaft: Rect2 = Rect2(LEFT_FACE, CEILING_Y, RIGHT_FACE - LEFT_FACE, FLOOR_Y - CEILING_Y).grow(1.0)
	var end: Vector2 = vent.global_position + vent.get_blow_direction() * vent.max_range
	return shaft.has_point(end) and vent.max_range > 0.9 * vent.global_position.distance_to(_far_side(vent, shaft))


## Where the vent's middle line leaves the shaft.
func _far_side(vent: WindVent, shaft: Rect2) -> Vector2:
	var way: Vector2 = vent.get_blow_direction()
	var far: float = INF
	if absf(way.x) > 0.001:
		far = minf(far, ((shaft.end.x if way.x > 0.0 else shaft.position.x) - vent.global_position.x) / way.x)
	if absf(way.y) > 0.001:
		far = minf(far, ((shaft.end.y if way.y > 0.0 else shaft.position.y) - vent.global_position.y) / way.y)
	return vent.global_position + way * far


func _held_until_full(level: Level, feet: Vector2, vent: WindVent) -> bool:
	level.player.global_position = feet
	level.player.velocity = Vector2.ZERO
	level.player.reset_physics_interpolation()
	return vent.get_blow_share() >= 1.0 and vent.get_phase_progress() < 0.4


func _phase_3_vents(level: Level) -> Array[WindVent]:
	var vents: Array[WindVent] = []
	for vent: Node in level.get_node("WindVents").get_children():
		if vent.name.begins_with("WindP3"):
			vents.append(vent as WindVent)
	return vents


func _new_level() -> Level:
	(root.get_node(^"/root/GameState") as GameProgress).reset()
	(root.get_node(^"/root/RunStats") as GameRunStats).reset()
	var level: Level = (load(SCENE_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	current_scene = level
	await physics_frame
	# The wind is measured, not the dodging: the bushes and the gluttons' vomit must not end the run.
	level.player.god_mode = true
	return level
