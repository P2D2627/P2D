extends "res://tests/support/base_test.gd"

const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")
const LitLevel = preload("res://tests/support/lit_level.gd")
const SceneSignature = preload("res://tests/support/scene_signature.gd")
const COMPOSITE_SHADER: Shader = preload("res://scenes/levels/prototypes/lighting/light_composite.gdshader")
const AURA_FRAMES: int = 3

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	LightingRig.mode = LightingRig.Mode.HYBRID
	var level: Node2D = await LitLevel.open(self)
	var rig: Node = level.get_node(LitLevel.RIG_PATH)
	_check(_covers(level).is_empty(), "mode A builds no fires' map (%d composites)" % _covers(level).size())
	rig.call(&"set_mode", LightingRig.Mode.PROPAGATION)
	for _frame: int in AURA_FRAMES:
		await process_frame
	var chosen: Array[CanvasItem] = _covers(level)
	_check(chosen.size() == 1 and chosen[0].is_visible_in_tree(),
			"choosing mode B builds one composite, shown (%d)" % chosen.size())
	var map_seen: String = _map_of(chosen)
	_check(not chosen.is_empty() and _look(chosen[0]).get_shader_parameter(&"aura_map") != null,
			"in mode B the man's aura is drawn")
	rig.call(&"set_mode", LightingRig.Mode.HYBRID)
	_check(chosen.size() == 1 and not chosen[0].is_visible_in_tree(), "back in mode A the composite hides")
	rig.call(&"set_mode", LightingRig.Mode.PROPAGATION)
	await process_frame
	_check(_covers(level).size() == 1, "mode B chosen again builds nothing new (%d)" % _covers(level).size())
	await LitLevel.close(self, level)
	level = await LitLevel.open(self)
	var reopened: Array[CanvasItem] = _covers(level)
	_check(reopened.size() == 1 and reopened[0].is_visible_in_tree(),
			"a level opened in mode B builds it with the level (%d)" % reopened.size())
	_check(_map_of(reopened) == map_seen, "the map is the same either way (%s, %s)" % [map_seen, _map_of(reopened)])
	await LitLevel.close(self, level)
	LightingRig.mode = LightingRig.Mode.HYBRID
	var fingerprint: String = SceneSignature.of_lines(PackedStringArray([map_seen]))
	print("fingerprint of mode B's fires' map: %s" % fingerprint)
	var expected: String = SceneSignature.expected()
	if not expected.is_empty():
		_check(fingerprint == expected, "the map is as it was (%s, expected %s)" % [fingerprint, expected])
	quit(1 if _failed else 0)


func _covers(level: Node) -> Array[CanvasItem]:
	var found: Array[CanvasItem] = []
	for node: Node in level.find_children("*", "CanvasItem", true, false):
		var look := _look(node as CanvasItem)
		if look != null and look.shader == COMPOSITE_SHADER:
			found.append(node as CanvasItem)
	return found


func _look(item: CanvasItem) -> ShaderMaterial:
	return item.material as ShaderMaterial


func _map_of(covers: Array[CanvasItem]) -> String:
	if covers.size() != 1:
		return "no map"
	return SceneSignature.describe(_look(covers[0]).get_shader_parameter(&"fire_map"))


func _check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	_failed = _failed or not passed
