# Checks phase 3's wind: one floor cannon as wide as the shaft blowing up all the time, through everything,
# and a few regular side cannons, none of whose wind leaves the shaft.
extends "res://tests/support/player_test.gd"

const SCENE_PATH: String = "res://scenes/levels/gluttony/level2.tscn"
const TILE: float = 48.0
## The shaft: its air between the walls' faces, and between the ceiling and the floor.
const LEFT_FACE: float = 48.0
const RIGHT_FACE: float = 4416.0
const CEILING_Y: float = 18.0 * TILE
const FLOOR_Y: float = 226.0 * TILE
const FIRST_ROW: int = 18
const LAST_ROW: int = 224
const WALL_STRIPS: Array[String] = ["Spikes168", "Spikes169", "Spikes174", "Spikes175"]
## The side cannons: a few, this many rows apart at least on one wall.
const MIN_SIDE_CANNONS: int = 6
const MAX_SIDE_CANNONS: int = 24
const MIN_SIDE_GAP: int = 15
## Each side cannon blows up off its wall, tilted this many degrees above flat.
const MIN_TILT: float = 15.0
const MAX_TILT: float = 40.0
## The least share of the shaft's air the floor's wind reaches.
const MIN_COVERAGE: float = 0.99
## A side gust pushes him across at least this fast, in px/s.
const MIN_PUSH: float = 250.0
## How long the floor wind is watched for a stop, in frames.
const WATCH_FRAMES: int = 5 * 60
const RIDE_FRAMES: int = 20
## The floor wind's speed while his fall is measured: it should settle at his top fall speed less this.
const TEST_WIND_SPEED: float = 400.0
const HOLD_FRAMES: int = 10
const MAX_WAIT: int = 600


func _initialize() -> void:
	await process_frame
	var level: Level = await _new_level()
	var floor_cannon: FloorWindCannon = level.get_node_or_null("WindVents/WindP3Floor") as FloorWindCannon
	var sides: Array[WindVent] = _side_cannons(level)
	var results: Array[bool] = []
	if not report(floor_cannon != null, "phase 3 has a FloorWindCannon named WindP3Floor"):
		level.queue_free()
		finish([false])
		return
	results.append(_the_floor_cannon_covers_the_floor(floor_cannon))
	results.append(_its_strength_is_wind_speed(floor_cannon))
	results.append(await _the_floor_wind_never_stops(floor_cannon))
	results.append(_the_floor_wind_reaches_all_the_shaft(level, floor_cannon))
	results.append(_a_few_regular_cannons_on_each_wall(sides))
	results.append(_no_wall_bush_in_front_of_a_cannon(level, sides))
	results.append(_side_cannons_blow_longer_than_they_wait(sides))
	results.append(_no_wind_is_seen(floor_cannon, sides))
	results.append(await _the_floor_wind_slows_his_fall(level, floor_cannon, sides))
	results.append(await _a_side_gust_pushes_him_across(level, floor_cannon, sides))
	level.queue_free()
	finish(results)


func _the_floor_cannon_covers_the_floor(cannon: FloorWindCannon) -> bool:
	var left: float = cannon.global_position.x - cannon.width / 2.0
	var right: float = cannon.global_position.x + cannon.width / 2.0
	var ok: bool = absf(left - LEFT_FACE) < TILE and absf(right - RIGHT_FACE) < TILE \
			and is_equal_approx(cannon.global_position.y, FLOOR_Y) and cannon.get_blow_direction().y < -0.99 \
			and cannon.blocking_layers == 0 and _ends_in_the_shaft(cannon)
	return report(ok, "the floor cannon spans the floor from %.0f to %.0f px, blows up through everything to the ceiling"
			% [left, right])


func _its_strength_is_wind_speed(cannon: FloorWindCannon) -> bool:
	var before: float = cannon.wind_speed
	cannon.wind_speed = 321.0
	var follows: bool = is_equal_approx(cannon.get_strength(), 321.0)
	cannon.wind_speed = before
	return report(follows and is_equal_approx(cannon.get_strength(), before),
			"its strength is Wind Speed (%.0f px/s), whatever its width" % before)


func _the_floor_wind_never_stops(cannon: FloorWindCannon) -> bool:
	await wait_frames(60)
	var stops: int = 0
	for frame: int in WATCH_FRAMES:
		if cannon.get_phase() != WindVent.Phase.BLOW or cannon.get_blow_share() < 1.0:
			stops += 1
		await physics_frame
	return report(stops == 0, "the floor wind blows at full strength for %d s straight (%d frames off)"
			% [WATCH_FRAMES / 60, stops])


func _the_floor_wind_reaches_all_the_shaft(level: Level, cannon: FloorWindCannon) -> bool:
	var tiles: TileMapLayer = level.get_node("Tiles") as TileMapLayer
	var air: int = 0
	var reached: int = 0
	for row: int in range(FIRST_ROW, LAST_ROW + 1):
		for column: int in range(1, 92):
			if tiles.get_cell_source_id(Vector2i(column, row)) != -1:
				continue
			air += 1
			if cannon.call("_reaches", Vector2((column + 0.5) * TILE, (row + 0.5) * TILE)):
				reached += 1
	var share: float = float(reached) / air
	return report(share >= MIN_COVERAGE, "the floor wind reaches %d%% of the shaft's air, under the ledges too"
			% floori(share * 100.0))


func _a_few_regular_cannons_on_each_wall(sides: Array[WindVent]) -> bool:
	var wrong: Array[String] = []
	var rows: Dictionary[bool, Array] = {true: [], false: []}
	for vent: WindVent in sides:
		var way: Vector2 = vent.get_blow_direction()
		var left: bool = vent.global_position.x < (LEFT_FACE + RIGHT_FACE) / 2.0
		var face: float = LEFT_FACE if left else RIGHT_FACE
		var on_wall: bool = absf(vent.global_position.x - face) <= vent.width / 2.0
		var tilt: float = rad_to_deg(asin(clampf(-way.y, -1.0, 1.0)))
		var off_wall: bool = (way.x > 0.0 if left else way.x < 0.0) and tilt >= MIN_TILT and tilt <= MAX_TILT
		if not on_wall or not off_wall or vent.blocking_layers != 0 or not _ends_in_the_shaft(vent):
			wrong.append(String(vent.name))
		rows[left].append(roundi(vent.global_position.y / TILE))
	for left: bool in rows:
		var wall: Array = rows[left]
		wall.sort()
		for i: int in range(1, wall.size()):
			if wall[i] - wall[i - 1] < MIN_SIDE_GAP:
				wrong.append("rows %d and %d" % [wall[i - 1], wall[i]])
	return report(sides.size() >= MIN_SIDE_CANNONS and sides.size() <= MAX_SIDE_CANNONS and wrong.is_empty(),
			"%d regular side cannons, at least %d rows apart, blowing up off the wall at %.0f-%.0f degrees %s"
			% [sides.size(), MIN_SIDE_GAP, MIN_TILT, MAX_TILT, wrong])


func _no_wall_bush_in_front_of_a_cannon(level: Level, sides: Array[WindVent]) -> bool:
	var wrong: Array[String] = []
	var bushes: Array[Rect2] = []
	for spikes: Node in level.get_node("Spikes").get_children():
		if String(spikes.name).get_slice("_", 0) in WALL_STRIPS:
			var strip: Node2D = spikes as Node2D
			var half: float = int(strip.get("width_tiles")) * TILE / 2.0
			bushes.append(Rect2(strip.global_position.x - TILE, strip.global_position.y - half, 2.0 * TILE,
					2.0 * half))
	for vent: WindVent in sides:
		var mouth: Rect2 = Rect2(vent.global_position.x - TILE, vent.global_position.y - vent.width / 2.0 + 1.0,
				2.0 * TILE, vent.width - 2.0)
		for bush: Rect2 in bushes:
			if bush.intersects(mouth):
				wrong.append(String(vent.name))
	return report(wrong.is_empty() and bushes.size() > WALL_STRIPS.size(),
			"%d wall strips of bushes left, none in front of a side cannon %s" % [bushes.size(), wrong])


## A side cannon spends most of its cycle blowing: its rest and inhale together are shorter than its gust.
func _side_cannons_blow_longer_than_they_wait(sides: Array[WindVent]) -> bool:
	var wrong: Array[String] = []
	for vent: WindVent in sides:
		if vent.rest_time + vent.warn_time >= vent.blow_time:
			wrong.append("%s: %.2f + %.2f s waiting, %.2f s blowing" % [vent.name, vent.rest_time, vent.warn_time,
					vent.blow_time])
	return report(wrong.is_empty(), "each side cannon blows longer than it rests and inhales %s" % [wrong])


## The floor wind is felt, not seen; in each side gust's warning its dust runs the way it will blow, in the dark,
## with no heat column, so it can be read from the middle of the shaft (19/12).
func _no_wind_is_seen(cannon: FloorWindCannon, sides: Array[WindVent]) -> bool:
	var wrong: Array[String] = []
	if (cannon.get_node("Look") as WindVentLook).streak_colour.a > 0.0:
		wrong.append("%s drawn" % cannon.name)
	for vent: WindVent in sides:
		var look: WindVentLook = vent.get_node("Look") as WindVentLook
		if not look.warn_flows_out or look.draw_column:
			wrong.append(String(vent.name))
	return report(wrong.is_empty(), "the floor wind unseen, and each of the %d side gusts runs its dust out in the warning %s"
			% [sides.size(), wrong])


## Dropped at top speed in open air, his fall settles at his top fall speed less Wind Speed, and no slower.
func _the_floor_wind_slows_his_fall(level: Level, cannon: FloorWindCannon, sides: Array[WindVent]) -> bool:
	# The side gusts cross the shaft on a slant: out of the tree, they take their wind off and measure nothing.
	var vents: Node = cannon.get_parent()
	for vent: WindVent in sides:
		vents.remove_child(vent)
	var before: float = cannon.wind_speed
	cannon.wind_speed = TEST_WIND_SPEED
	var feet: Vector2 = _open_drop(level)
	for frame: int in HOLD_FRAMES:
		_hold(level, feet)
		await physics_frame
	var wind: Vector2 = level.player.get_wind()
	var updraft: float = level.player.get_updraft()
	level.player.velocity = Vector2(0.0, level.player.stats.max_fall_speed)
	var lowest: float = INF
	var last: float = 0.0
	var gusts: Vector2 = Vector2.ZERO
	for frame: int in RIDE_FRAMES:
		await physics_frame
		if level.player.is_on_floor() or level.player.velocity.y < 0.0:
			break
		lowest = minf(lowest, level.player.velocity.y)
		last = level.player.velocity.y
		gusts = gusts.max(level.player.get_wind().abs())
	cannon.wind_speed = before
	for vent: WindVent in sides:
		vents.add_child(vent)
	var settles: float = level.player.stats.max_fall_speed - TEST_WIND_SPEED
	var ok: bool = wind == Vector2.ZERO and gusts == Vector2.ZERO and is_equal_approx(updraft, TEST_WIND_SPEED) \
			and absf(last - settles) < 1.0 and lowest >= settles - 1.0
	return report(ok, "a %.0f px/s floor wind (updraft %.0f, wind %s) settles a top-speed fall at %.0f px/s (%.0f expected), never under %.0f"
			% [TEST_WIND_SPEED, updraft, wind, last, settles, lowest])


## Each side cannon, at full blow, pushes him across and up while the floor's updraft stays on him.
func _a_side_gust_pushes_him_across(level: Level, cannon: FloorWindCannon, sides: Array[WindVent]) -> bool:
	var wrong: Array[String] = []
	var weakest: float = INF
	for vent: WindVent in sides:
		var way: Vector2 = vent.get_blow_direction()
		var feet: Vector2 = vent.global_position + way * 3.0 * TILE + Vector2.DOWN * TILE
		await wait_until(_held_in_full_blow.bind(level, feet, vent), MAX_WAIT)
		await physics_frame
		# Its own wind: with long gusts, the other wall's can cross it at the same spot and partly cancel it.
		var wind: Vector2 = vent.get_wind_at(level.player.global_position + Vector2.UP * TILE)
		var push: float = wind.x * signf(way.x)
		weakest = minf(weakest, push)
		if push < MIN_PUSH or wind.y >= 0.0 or not is_equal_approx(level.player.get_updraft(), cannon.wind_speed):
			wrong.append("%s: %s" % [vent.name, wind])
	return report(wrong.is_empty(), "each side gust pushes him across at %.0f px/s or more (weakest %.0f) %s"
			% [MIN_PUSH, weakest, wrong])


## Nothing stops the wind, so its reach must end inside the shaft, or it would blow on the phases around it.
func _ends_in_the_shaft(vent: WindVent) -> bool:
	var shaft: Rect2 = Rect2(LEFT_FACE, CEILING_Y, RIGHT_FACE - LEFT_FACE, FLOOR_Y - CEILING_Y).grow(1.0)
	var way: Vector2 = vent.get_blow_direction()
	var end: Vector2 = vent.global_position + way * vent.max_range
	var far: float = INF
	if absf(way.x) > 0.001:
		far = minf(far, ((shaft.end.x if way.x > 0.0 else shaft.position.x) - vent.global_position.x) / way.x)
	if absf(way.y) > 0.001:
		far = minf(far, ((shaft.end.y if way.y > 0.0 else shaft.position.y) - vent.global_position.y) / way.y)
	return shaft.has_point(end) and vent.max_range > 0.9 * far


## A spot in the middle of the shaft with 10 tiles of open air under it.
func _open_drop(level: Level) -> Vector2:
	var tiles: TileMapLayer = level.get_node("Tiles") as TileMapLayer
	for row: int in range(60, 200):
		for column: int in range(20, 70):
			var open: bool = true
			for below: int in 10:
				for side: int in [-1, 0, 1]:
					open = open and tiles.get_cell_source_id(Vector2i(column + side, row + below)) == -1
			if open:
				return Vector2((column + 0.5) * TILE, (row + 1) * TILE)
	return Vector2(2232.0, 3000.0)


func _hold(level: Level, feet: Vector2) -> void:
	level.player.global_position = feet
	level.player.velocity = Vector2.ZERO
	level.player.reset_physics_interpolation()


func _held_in_full_blow(level: Level, feet: Vector2, vent: WindVent) -> bool:
	_hold(level, feet)
	return vent.get_blow_share() >= 1.0 and vent.get_phase_progress() < 0.6


func _side_cannons(level: Level) -> Array[WindVent]:
	var vents: Array[WindVent] = []
	for vent: Node in level.get_node("WindVents").get_children():
		if vent.name.begins_with("WindP3") and not vent is FloorWindCannon:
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
