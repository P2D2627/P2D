extends "res://tests/support/base_test.gd"

const LitLevel = preload("res://tests/support/lit_level.gd")
const BACKDROP_NODE: NodePath = ^"LivingBackdrop"
const FIRE_FOLDERS: PackedStringArray = ["res://scenes/others/backdrop_fires/", "res://scenes/others/fire_field/"]
const MOST_HZ: float = 3.0
const SLACK: float = 0.0001
const SINE_LOOKS: PackedStringArray = ["fire_field.gdshader", "near_rock.gdshader"]
const NOISE_LOOKS: PackedStringArray = ["layer_air.gdshader", "rock_light.gdshader", "band_flame.gdshader"]
const REQUIRED: PackedStringArray = ["fire_field.gdshader", "near_rock.gdshader", "layer_air.gdshader",
		"rock_light.gdshader", "band_flame.gdshader"]
const WRONG_SHOWN: int = 6

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var level: Node2D = await LitLevel.open(self)
	var backdrop: Node = level.get_node_or_null(BACKDROP_NODE)
	var noise: Dictionary = _noise_of(backdrop)
	_check(not noise.is_empty(), "the living backdrop tells how its noise was made (%s)" % noise)
	var looks: Dictionary[String, Array] = _fire_looks(level)
	for kind: String in REQUIRED:
		_check(looks.has(kind), "the level has %s looks (%d)" % [kind, looks.get(kind, []).size()])
	for kind: String in looks:
		var wrong := PackedStringArray()
		var highest: float = 0.0
		for look: ShaderMaterial in looks[kind]:
			var top: float = _top_hz(look, kind, noise, wrong)
			highest = maxf(highest, top)
			if top > MOST_HZ + SLACK:
				wrong.append("%.2f Hz" % top)
		_check(wrong.is_empty(), "the %d %s looks flicker at %.2f Hz at most, not past %.1f Hz%s"
				% [looks[kind].size(), kind, highest, MOST_HZ, _listed(wrong)])
	await LitLevel.close(self, level)
	quit(1 if _failed else 0)


func _fire_looks(level: Node) -> Dictionary[String, Array]:
	var seen: Dictionary[ShaderMaterial, bool] = {}
	var looks: Dictionary[String, Array] = {}
	for node: Node in level.find_children("*", "CanvasItem", true, false):
		var look := (node as CanvasItem).material as ShaderMaterial
		if look == null or look.shader == null or seen.has(look) or not _is_fire(look.shader.resource_path):
			continue
		seen[look] = true
		var kind: String = look.shader.resource_path.get_file()
		if kind in SINE_LOOKS or kind in NOISE_LOOKS:
			if not looks.has(kind):
				looks[kind] = []
			looks[kind].append(look)
	return looks


func _top_hz(look: ShaderMaterial, kind: String, noise: Dictionary, wrong: PackedStringArray) -> float:
	var hz: Variant = look.get_shader_parameter(&"flicker_hz")
	if kind in SINE_LOOKS:
		if not hz is Vector2:
			wrong.append("flicker_hz is %s, not two sines in Hz" % [hz])
			return 0.0
		return maxf((hz as Vector2).x, (hz as Vector2).y)
	if not (hz is float) or noise.is_empty():
		wrong.append("flicker_hz is %s" % [hz])
		return 0.0
	var cycles: Variant = look.get_shader_parameter(&"noise_cycles")
	var expected_cycles: float = float(noise["frequency"]) * float(noise["size"])
	if cycles == null or not is_equal_approx(float(cycles), expected_cycles):
		wrong.append("noise_cycles is %s, not the noise's %.3f per UV" % [cycles, expected_cycles])
	var speed: Variant = look.get_shader_parameter(&"speed")
	var pace: float = 1.0 if speed == null else float(speed)
	return float(hz) * pace * pow(float(noise["lacunarity"]), int(noise["octaves"]) - 1)


func _noise_of(backdrop: Node) -> Dictionary:
	if backdrop == null or backdrop.get_script() == null:
		return {}
	var constants: Dictionary = (backdrop.get_script() as Script).get_script_constant_map()
	for name: String in ["NOISE_FREQUENCY", "NOISE_SIZE", "NOISE_OCTAVES", "NOISE_LACUNARITY"]:
		if not constants.has(name):
			return {}
	return {"frequency": constants["NOISE_FREQUENCY"], "size": constants["NOISE_SIZE"],
			"octaves": constants["NOISE_OCTAVES"], "lacunarity": constants["NOISE_LACUNARITY"]}


func _is_fire(path: String) -> bool:
	for folder: String in FIRE_FOLDERS:
		if path.begins_with(folder):
			return true
	return false


func _listed(wrong: PackedStringArray) -> String:
	if wrong.is_empty():
		return ""
	return " (wrong: %s%s)" % [", ".join(wrong.slice(0, WRONG_SHOWN)),
			"" if wrong.size() <= WRONG_SHOWN else ", %d more" % (wrong.size() - WRONG_SHOWN)]


func _check(passed: bool, what: String) -> void:
	print("%s: %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		_failed = true
