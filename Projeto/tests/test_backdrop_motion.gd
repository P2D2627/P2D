extends "res://tests/support/base_test.gd"

const LitLevel = preload("res://tests/support/lit_level.gd")
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const BACKDROP_PATH: NodePath = ^"Backdrop"
const FIRE_FOLDERS: PackedStringArray = ["res://scenes/others/backdrop_fires/", "res://scenes/others/fire_field/"]
const CLOCK_LOOKS: PackedStringArray = ["layer_air.gdshader", "layer_heat.gdshader", "rock_light.gdshader"]
const TREMBLE_LOOKS: PackedStringArray = ["layer_air.gdshader", "rock_light.gdshader", "fire_field.gdshader",
		"near_rock.gdshader"]
const FLAME_LOOK: String = "band_flame.gdshader"
const FLAME_PACES: Array[StringName] = [&"speed", &"rise"]
const SHADER_CLOCK: String = "TIME"
const HEAT_LOOK: String = "layer_heat.gdshader"
const RUN_FRAMES: int = 30
const FRAME_TIME: float = 1.0 / 60.0
const EMBER_AIM_FRAMES: int = 20
const WRONG_SHOWN: int = 6

var _failed: bool = false
var _settings: GameSettings
var _clocks: Array[ShaderMaterial] = []
var _trembles: Array[ShaderMaterial] = []
var _flames: Array[ShaderMaterial] = []
var _flame_quads: Array[CanvasItem] = []
var _heat_sheets: Array[CanvasItem] = []
var _embers: Array[CPUParticles2D] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_settings = root.get_node(SETTINGS_PATH) as GameSettings
	_settings.set_reduce_motion(false)
	_settings.set_background_motion(true)
	_settings.set_reduced_particles(false)
	var level: Node2D = await LitLevel.open(self)
	_gather(level)
	_check(not _clocks.is_empty() and not _trembles.is_empty() and not _flames.is_empty() and not _embers.is_empty(),
			"the backdrop has smoke and air clocks (%d), trembling lights (%d), flames (%d) and embers (%d)"
			% [_clocks.size(), _trembles.size(), _flames.size(), _embers.size()])
	var depths: Array[Variant] = _depths()
	await _the_smoke_and_air_move_in_play(depths)
	await _they_hold_still_when_asked(&"Reduce motion", _settings.set_reduce_motion.bind(true),
			_settings.set_reduce_motion.bind(false), depths)
	await _they_hold_still_when_asked(&"Background motion off", _settings.set_background_motion.bind(false),
			_settings.set_background_motion.bind(true), depths)
	await _they_hold_in_the_pause()
	await _fewer_particles_cut_the_embers()
	await LitLevel.close(self, level)
	quit(1 if _failed else 0)


func _the_smoke_and_air_move_in_play(depths: Array[Variant]) -> void:
	var before: Array[Variant] = _phases()
	await _frames(RUN_FRAMES)
	var moved: Array[float] = _moved(before, _phases())
	var expected: float = RUN_FRAMES * FRAME_TIME
	var wrong := PackedStringArray()
	for k: int in moved.size():
		if is_nan(moved[k]) or absf(moved[k] - expected) > FRAME_TIME * 0.5:
			wrong.append("%s moved %.3f s" % [_clocks[k].shader.resource_path.get_file(), moved[k]])
	for k: int in depths.size():
		if depths[k] == null or float(depths[k]) <= 0.0:
			wrong.append("%s trembles %s" % [_trembles[k].shader.resource_path.get_file(), depths[k]])
	_check(wrong.is_empty() and _embers_move() and _heat_shown(),
			"in play the smoke and the air move %.3f s in %.3f s, the lights tremble and the embers drift%s"
			% [moved.max() if not moved.is_empty() else NAN, expected, _listed(wrong)])


func _they_hold_still_when_asked(what: StringName, ask: Callable, release: Callable, depths: Array[Variant]) -> void:
	ask.call()
	await _frames(1)
	var held: Array[Variant] = _phases()
	var emitting_at_ask: int = _emitting()
	await _frames(RUN_FRAMES)
	var during: Array[float] = _moved(held, _phases())
	var wrong := PackedStringArray()
	for k: int in during.size():
		if is_nan(during[k]) or not is_zero_approx(during[k]):
			wrong.append("%s moved %.3f s" % [_clocks[k].shader.resource_path.get_file(), during[k]])
	for look: ShaderMaterial in _trembles:
		var depth: Variant = look.get_shader_parameter(&"flicker_depth")
		if depth == null or not is_zero_approx(float(depth)):
			wrong.append("%s trembles %s" % [look.shader.resource_path.get_file(), depth])
	for look: ShaderMaterial in _flames:
		var stopped: String = _what_stops(look)
		if not stopped.is_empty():
			wrong.append("a flame stops (%s)" % stopped)
			break
	for quad: CanvasItem in _flame_quads:
		if not quad.is_visible_in_tree():
			wrong.append("a flame is hidden")
			break
	for embers: CPUParticles2D in _embers:
		if not embers.visible or embers.speed_scale != 0.0 or embers.emitting:
			wrong.append("%s visible %s, speed %.2f, emitting %s" % [embers.name, embers.visible,
					embers.speed_scale, embers.emitting])
			break
	if not _heat_shown():
		wrong.append("the hot air is hidden")
	release.call()
	await _frames(1)
	var resumed: Array[Variant] = _phases()
	await _frames(RUN_FRAMES)
	var after: Array[float] = _moved(resumed, _phases())
	var jump: Array[float] = _moved(held, resumed)
	for k: int in after.size():
		if is_nan(after[k]) or absf(after[k] - RUN_FRAMES * FRAME_TIME) > FRAME_TIME * 0.5 \
				or is_nan(jump[k]) or jump[k] > FRAME_TIME * 1.5:
			wrong.append("%s resumes by %.3f s, then moves %.3f s" % [_clocks[k].shader.resource_path.get_file(),
					jump[k], after[k]])
			break
	var back: Array[Variant] = _depths()
	if back != depths:
		wrong.append("the lights tremble %s after, %s before" % [back.slice(0, 3), depths.slice(0, 3)])
	_check(wrong.is_empty(), ("with %s the smoke and the air hold as they are, the lights stop trembling, the"
			+ " flames go on and the embers stop where they are (%d were emitting); off again, all of it goes on from"
			+ " there%s") % [what, emitting_at_ask, _listed(wrong)])


func _they_hold_in_the_pause() -> void:
	var before: Array[Variant] = _phases()
	paused = true
	await _frames(RUN_FRAMES)
	var during: Array[float] = _moved(before, _phases())
	paused = false
	var wrong := PackedStringArray()
	for k: int in during.size():
		if is_nan(during[k]) or not is_zero_approx(during[k]):
			wrong.append("%s moved %.3f s" % [_clocks[k].shader.resource_path.get_file(), during[k]])
			break
	_check(wrong.is_empty(), "in the pause the smoke and the air hold%s" % _listed(wrong))


func _fewer_particles_cut_the_embers() -> void:
	await _frames(EMBER_AIM_FRAMES)
	var full: Dictionary[Node, Vector2i] = _emitting_by_layer()
	_settings.set_reduced_particles(true)
	await _frames(EMBER_AIM_FRAMES)
	var fewer: Dictionary[Node, Vector2i] = _emitting_by_layer()
	var mosts: Dictionary[Node, int] = {}
	for space: Node in full:
		mosts[space] = _settings.particle_amount(full[space].y)
	_settings.set_reduced_particles(false)
	var wrong := PackedStringArray()
	var told := PackedStringArray()
	var cut_seen: bool = false
	for space: Node in full:
		var most: int = mosts[space]
		told.append("%s %d of %d, then %d of %d" % [space.get_parent().name, full[space].x, full[space].y,
				fewer[space].x, most])
		if fewer[space].x > most:
			wrong.append("%s emits %d" % [space.get_parent().name, fewer[space].x])
		if full[space].x > most:
			cut_seen = true
	_check(wrong.is_empty() and cut_seen, ("Fewer particles cuts the backdrop's embers to its share of each"
			+ " layer's (%s), seen where more were emitting%s") % [", ".join(told), _listed(wrong)])


func _gather(level: Node) -> void:
	var backdrop: Node = level.get_node(BACKDROP_PATH)
	var seen: Dictionary[ShaderMaterial, bool] = {}
	for node: Node in level.find_children("*", "CanvasItem", true, false):
		var item := node as CanvasItem
		var embers := item as CPUParticles2D
		if embers != null and backdrop.is_ancestor_of(embers):
			_embers.append(embers)
		var look := item.material as ShaderMaterial
		if look == null or look.shader == null or not _is_fire(look.shader.resource_path):
			continue
		var kind: String = look.shader.resource_path.get_file()
		if kind == FLAME_LOOK:
			_flame_quads.append(item)
		elif kind == HEAT_LOOK:
			_heat_sheets.append(item)
		if seen.has(look):
			continue
		seen[look] = true
		if kind in CLOCK_LOOKS:
			_clocks.append(look)
		if kind in TREMBLE_LOOKS:
			_trembles.append(look)
		if kind == FLAME_LOOK:
			_flames.append(look)


func _what_stops(flame: ShaderMaterial) -> String:
	for pace: StringName in FLAME_PACES:
		var value: Variant = flame.get_shader_parameter(pace)
		if not value is float or float(value) <= 0.0:
			return "%s %s" % [pace, value]
	return "" if flame.shader.code.contains(SHADER_CLOCK) else "its shader reads no %s" % SHADER_CLOCK


func _phases() -> Array[Variant]:
	var phases: Array[Variant] = []
	for look: ShaderMaterial in _clocks:
		phases.append(look.get_shader_parameter(&"phase"))
	return phases


func _depths() -> Array[Variant]:
	var depths: Array[Variant] = []
	for look: ShaderMaterial in _trembles:
		depths.append(look.get_shader_parameter(&"flicker_depth"))
	return depths


func _moved(before: Array[Variant], after: Array[Variant]) -> Array[float]:
	var moved: Array[float] = []
	for k: int in before.size():
		if before[k] is float and after[k] is float:
			moved.append(float(after[k]) - float(before[k]))
		else:
			moved.append(NAN)
	return moved


func _embers_move() -> bool:
	for embers: CPUParticles2D in _embers:
		if not embers.visible or embers.speed_scale <= 0.0:
			return false
	return true


func _heat_shown() -> bool:
	if _heat_sheets.is_empty():
		return false
	for sheet: CanvasItem in _heat_sheets:
		if not sheet.is_visible_in_tree():
			return false
	return true


func _emitting() -> int:
	var count: int = 0
	for embers: CPUParticles2D in _embers:
		count += 1 if embers.emitting else 0
	return count


func _emitting_by_layer() -> Dictionary[Node, Vector2i]:
	var by_layer: Dictionary[Node, Vector2i] = {}
	for embers: CPUParticles2D in _embers:
		var space: Node = embers.get_parent()
		var tally: Vector2i = by_layer.get(space, Vector2i.ZERO)
		by_layer[space] = tally + Vector2i(1 if embers.emitting else 0, 1)
	return by_layer


func _frames(count: int) -> void:
	for _frame: int in count:
		await process_frame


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
