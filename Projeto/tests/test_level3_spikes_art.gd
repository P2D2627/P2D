# Checks level 3's spikes carry greed's brambles, and the base spikes keep level 1's.
extends "res://tests/support/player_test.gd"

const BASE_SCENE: PackedScene = preload("res://scenes/objects/traps/lethal_spikes.tscn")
const GREED_SCENE: PackedScene = preload("res://scenes/objects/traps/lethal_spikes_greed.tscn")
const LEVEL3_PATH: String = "res://scenes/levels/greed/level3.tscn"
const LUST_ART: String = "res://assets/sprites/traps/bramble.png"
const GREED_ART: String = "res://assets/sprites/traps/bramble_greed.png"


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(_each_scene_carries_its_own_brambles())
	results.append(_level3_s_spikes_are_greed_s())
	finish(results)


func _each_scene_carries_its_own_brambles() -> bool:
	var base: LethalSpikes = BASE_SCENE.instantiate() as LethalSpikes
	var greed: LethalSpikes = GREED_SCENE.instantiate() as LethalSpikes
	var base_art: String = base.art.resource_path if base.art != null else ""
	var greed_art: String = greed.art.resource_path if greed.art != null else ""
	base.free()
	greed.free()
	return report(base_art == LUST_ART and greed_art == GREED_ART,
			"Spikes' art: base %s, greed's %s" % [base_art, greed_art])


## Every LethalSpikes in level 3's scene file is the greed one.
func _level3_s_spikes_are_greed_s() -> bool:
	var state: SceneState = (load(LEVEL3_PATH) as PackedScene).get_state()
	var greed: int = 0
	var other: int = 0
	for index: int in state.get_node_count():
		var instance: PackedScene = state.get_node_instance(index)
		if instance == null:
			continue
		if instance.resource_path == GREED_SCENE.resource_path:
			greed += 1
		elif instance.resource_path == BASE_SCENE.resource_path:
			other += 1
	return report(greed > 0 and other == 0,
			"Level 3's spikes: %d greed's, %d with level 1's brambles" % [greed, other])
