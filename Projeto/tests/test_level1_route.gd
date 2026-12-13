# Plays level 1 as one scene with the real man, without the dogs: the tutorial.
extends "res://tests/support/route_test.gd"

const SCENE_PATH: String = "res://scenes/levels/lust/level1.tscn"
const ROUTE_PATH: String = "res://tests/support/level1_route.json"
## With this event, Velvet does not stop the man to talk as he walks past.
const VELVET_MET: StringName = &"velvet_met"


func _initialize() -> void:
	# The GameState autoload joins the tree on the first frame.
	await process_frame
	(root.get_node(^"GameState") as GameProgress).mark_event(VELVET_MET)
	await replay(SCENE_PATH, ROUTE_PATH)


func prepare_level(level: Node) -> void:
	super(level)
	level.get_node("Tutorial/BlockerDemon").free()
	# The route is the map's: Asmodeus does not stop the man to talk, as Velvet does not.
	level.get_node("AsmodeusDirector").free()


func check_route(route: Dictionary) -> Array[bool]:
	var velvet: TutorialDemon = _level.get_node(^"Tutorial/TutorialDemon") as TutorialDemon
	var trunk: CollisionShape2D = velvet.get_node(^"%Body/CollisionShape2D") as CollisionShape2D
	var trunk_size: Vector2 = (trunk.shape as RectangleShape2D).size
	var stroll: Vector2 = Vector2(velvet.walk_reach, 0.0)
	var her_ground: Rect2 = Rect2(velvet.global_position + trunk.position - trunk_size / 2.0 - stroll,
			trunk_size + 2.0 * stroll)
	var man: CollisionShape2D = _player.get_node(^"CollisionShape2D") as CollisionShape2D
	var man_size: Vector2 = (man.shape as RectangleShape2D).size
	var inside: Array[String] = []
	for leg: Dictionary in route["legs"]:
		for step: Dictionary in leg["steps"]:
			var move: Dictionary = step["move"]
			if not move.has("x") or not move.has("y"):
				continue
			var start: Vector2 = Vector2(float(move["x"]), float(move["y"]))
			if Rect2(start + man.position - man_size / 2.0, man_size).intersects(her_ground):
				inside.append("%s %s from %s" % [leg["name"], move["kind"], start])
	return [report(inside.is_empty(), "No move starts where Velvet's trunk can be, x %.0f to %.0f: %s"
			% [her_ground.position.x, her_ground.end.x, inside])]
