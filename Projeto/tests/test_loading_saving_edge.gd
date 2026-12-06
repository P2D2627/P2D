extends "res://tests/support/player_test.gd"

const INDICATOR_SCENE: PackedScene = preload("res://scenes/screens/save_indicator.tscn")
const MAIN_SCENE_PATH: String = "res://main.tscn"
const LOADING_NAME: StringName = &"Loading"
const EDGE_TOLERANCE: float = 0.5


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	await process_frame
	finish([await _loading_and_saving_start_at_the_same_x()])


func _loading_and_saving_start_at_the_same_x() -> bool:
	var indicator: SaveIndicator = INDICATOR_SCENE.instantiate() as SaveIndicator
	root.add_child(indicator)
	var loading: Label = _loading_like_main()
	root.add_child(loading)
	await process_frame
	await process_frame
	var saving: Label = indicator.get_node(^"%Label") as Label
	var saving_x: float = saving.get_global_rect().position.x
	var loading_x: float = loading.get_global_rect().position.x
	indicator.queue_free()
	loading.queue_free()
	await process_frame
	return report(absf(saving_x - loading_x) <= EDGE_TOLERANCE,
			"Saving starts at x %.1f and Loading at x %.1f (at most %.1f px apart)"
			% [saving_x, loading_x, EDGE_TOLERANCE])


func _loading_like_main() -> Label:
	var state: SceneState = (load(MAIN_SCENE_PATH) as PackedScene).get_state()
	var label := Label.new()
	for node: int in state.get_node_count():
		if state.get_node_name(node) != LOADING_NAME:
			continue
		for property: int in state.get_node_property_count(node):
			var property_name: StringName = state.get_node_property_name(node, property)
			if property_name != &"unique_name_in_owner":
				label.set(property_name, state.get_node_property_value(node, property))
	label.visible = true
	return label
