# Plays Lust phase 2 from start to finish with the real man in the real scene, without the dogs.
extends "res://tests/support/route_test.gd"

const SCENE_PATH: String = "res://scenes/levels/lust/lust_phase_2.tscn"
const ROUTE_PATH: String = "res://tests/support/lust_phase_2_route.json"


func _initialize() -> void:
	await replay(SCENE_PATH, ROUTE_PATH)
