# Checks level 3's vents that blow up: one gust takes the man from just over the mouth to the top of the column.
extends SceneTree

const LEVEL: PackedScene = preload("res://scenes/levels/greed/level3.tscn")
## The demons who talk as the level starts, taken out so nothing holds the man still.
const TALKERS: Array[NodePath] = [^"MammonDirector", ^"BeelzebubReturnDirector"]
const TILE: float = 48.0
## Where the ride starts: this many tiles over the mouth, as a jump in from the side brings him.
const START_TILES: float = 3.0
## How far under the top of the column his feet may stop: his height and a tile.
const TOP_REACH: float = 160.0


func _initialize() -> void:
	var level: Node = LEVEL.instantiate()
	for path: NodePath in TALKERS:
		var talker: Node = level.get_node(path)
		level.remove_child(talker)
		talker.free()
	root.add_child(level)
	var player: Player = level.get_node(^"Player") as Player
	player.god_mode = true
	await physics_frame
	var results: Array[bool] = []
	for vent: WindVent in level.find_children("*", "WindVent", true, false):
		if vent.get_blow_direction().y < -0.5:
			results.append(await _one_gust_reaches_the_top(vent, player))
	if results.is_empty():
		results.append(_report(false, "Level 3 has no vent that blows up"))
	quit(0 if not results.has(false) else 1)


func _one_gust_reaches_the_top(vent: WindVent, player: Player) -> bool:
	while vent.get_phase() != WindVent.Phase.BLOW:
		await physics_frame
	await physics_frame
	var shortest: float = INF
	var longest: float = 0.0
	for lane: int in vent.get_lane_count():
		shortest = minf(shortest, vent.get_lane_length(lane))
		longest = maxf(longest, vent.get_lane_length(lane))
	var top: float = vent.global_position.y - longest
	player.global_position = Vector2(vent.global_position.x, vent.global_position.y - START_TILES * TILE)
	player.velocity = Vector2.ZERO
	var highest: float = player.global_position.y
	while vent.get_phase() == WindVent.Phase.BLOW:
		await physics_frame
		highest = minf(highest, player.global_position.y)
	var short: float = highest - top
	return _report(short <= TOP_REACH and is_equal_approx(shortest, longest),
			"%s, %.0f px/s for %.1f s: from y %.0f up to %.0f, the column's top at %.0f (%.0f px short); "
			% [vent.name, vent.get_strength(), vent.blow_time, vent.global_position.y - START_TILES * TILE,
			highest, top, short] + "every lane reaches it %s" % is_equal_approx(shortest, longest))


func _report(passed: bool, what: String) -> bool:
	print(("PASS: " if passed else "FAIL: ") + what)
	return passed
