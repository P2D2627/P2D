# Checks level 2's spikes carry gluttony's brambles, and level 1's keep their own.
extends "res://tests/support/player_test.gd"

const BASE_SCENE: PackedScene = preload("res://scenes/objects/traps/lethal_spikes.tscn")
const GLUTTONY_SCENE: PackedScene = preload("res://scenes/objects/traps/lethal_spikes_gluttony.tscn")
const LEVEL2_PATH: String = "res://scenes/levels/gluttony/level2.tscn"
const LUST_ART: String = "res://assets/sprites/traps/bramble.png"
const GLUTTONY_ART: String = "res://assets/sprites/traps/bramble_gluttony.png"


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(_each_scene_carries_its_own_brambles())
	results.append(_level2_s_spikes_are_gluttony_s())
	finish(results)


func _each_scene_carries_its_own_brambles() -> bool:
	var base: LethalSpikes = BASE_SCENE.instantiate() as LethalSpikes
	var gluttony: LethalSpikes = GLUTTONY_SCENE.instantiate() as LethalSpikes
	var base_art: String = base.art.resource_path if base.art != null else ""
	var gluttony_art: String = gluttony.art.resource_path if gluttony.art != null else ""
	base.free()
	gluttony.free()
	return report(base_art == LUST_ART and gluttony_art == GLUTTONY_ART,
			"Spikes' art: base %s, gluttony's %s" % [base_art, gluttony_art])


## Every LethalSpikes in level 2's scene file is the gluttony one.
func _level2_s_spikes_are_gluttony_s() -> bool:
	var state: SceneState = (load(LEVEL2_PATH) as PackedScene).get_state()
	var gluttony: int = 0
	var other: int = 0
	for index: int in state.get_node_count():
		var instance: PackedScene = state.get_node_instance(index)
		if instance == null:
			continue
		if instance.resource_path == GLUTTONY_SCENE.resource_path:
			gluttony += 1
		elif instance.resource_path == BASE_SCENE.resource_path:
			other += 1
	return report(gluttony > 0 and other == 0,
			"Level 2's spikes: %d gluttony's, %d with level 1's brambles" % [gluttony, other])
