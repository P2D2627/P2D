# Plays level 1's phase 3 with the real man, without the dogs, from its S: to unlocker 1.
extends "res://tests/support/route_test.gd"

const SCENE_PATH: String = "res://scenes/levels/lust/level1.tscn"
const ROUTE_PATH: String = "res://tests/support/level1_phase3_route.json"
## With these events the level starts at phase 3's S, and Velvet does not stop the man to talk.
const EVENTS: Array[StringName] = [&"velvet_met", &"tutorial_done", &"lust_phase_2_reached", &"lust_phase_3_reached"]


func _initialize() -> void:
	# The GameState autoload joins the tree on the first frame.
	await process_frame
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	for event: StringName in EVENTS:
		progress.mark_event(event)
	await replay(SCENE_PATH, ROUTE_PATH)


func prepare_level(level: Node) -> void:
	super(level)
	level.get_node("Tutorial/BlockerDemon").free()
	# The route is the map's: Asmodeus does not stop the man to talk, as Velvet does not.
	level.get_node("AsmodeusDirector").free()
