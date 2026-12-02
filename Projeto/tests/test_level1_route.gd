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
