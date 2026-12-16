# Checks level 2's camera: level 1's fixed framing, which at an edge peeks down to the floor he would land on, zooming
# out so his jump up stays in sight too; level 1's framing never peeks.
extends "res://tests/support/player_test.gd"

const LEVEL1: String = "res://scenes/levels/lust/level1.tscn"
const LEVEL2: String = "res://scenes/levels/gluttony/level2.tscn"
const SCREEN: Vector2i = Vector2i(1920, 1080)
## An edge facing right with a pit and a floor 15 tiles under it, 3 tiles out.
const EDGE: Vector2 = Vector2(5820.0, 6000.0)
const FLOOR_BELOW: float = 6720.0
const SETTLE_FRAMES: int = 120
const QUIET: Array[String] = ["Gluttons", "WindVents", "Cutscenes", "Beelzebub", "BeelzebubDirector", "Asmodeus",
		"AsmodeusReturnDirector"]


func _initialize() -> void:
	await process_frame
	root.size = SCREEN
	await process_frame
	var results: Array[bool] = []
	results.append(_level_1_never_peeks())
	results.append(await _level_2_peeks_over_the_edge())
	finish(results)


func _level_1_never_peeks() -> bool:
	var level: Node = (load(LEVEL1) as PackedScene).instantiate()
	var camera: GameCamera = level.get_node(^"GameCamera") as GameCamera
	var depth: int = (camera.get_node(^"Fixed") as FixedFraming).stats.peek_depth
	level.free()
	return report(depth == 0, "Level 1's fixed framing peeks %d tiles (0)" % depth)


func _level_2_peeks_over_the_edge() -> bool:
	DebugOverlay.camera_mode = ""
	var level: Level = (load(LEVEL2) as PackedScene).instantiate() as Level
	for quiet: String in QUIET:
		var node: Node = level.get_node_or_null(NodePath(quiet))
		if node != null:
			node.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(level)
	current_scene = level
	await physics_frame
	var camera: GameCamera = level.get_node(^"GameCamera") as GameCamera
	var player: Player = level.player
	player.god_mode = true
	player.global_position = EDGE
	player.reset_physics_interpolation()
	(player.get_node(^"Sprite") as AnimatedSprite2D).flip_h = true
	await wait_until_on_floor(player)
	await wait_frames(SETTLE_FRAMES)
	var view: Rect2 = Rect2(camera.get_screen_center_position() - Vector2(SCREEN) / camera.zoom / 2.0,
			Vector2(SCREEN) / camera.zoom)
	var framing: String = camera.get_framing_name()
	var zoom: float = camera.zoom.x
	var below: bool = view.end.y >= FLOOR_BELOW
	var jump_top: float = EDGE.y - player.stats.jump_height
	var above: bool = view.position.y <= jump_top
	level.queue_free()
	await physics_frame
	return report(framing == "Fixed" and below and above,
			"Level 2 framed by %s; at the edge, zoom %.2f, the screen from y %d to %d: the floor below at %d shown %s, "
			% [framing, zoom, view.position.y, view.end.y, FLOOR_BELOW, below]
			+ "his jump's top at %d shown %s" % [jump_top, above])
