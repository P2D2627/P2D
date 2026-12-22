extends "res://tests/support/base_test.gd"

const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")
const CharmWave := preload("res://scenes/characters/charm/charm_wave.gd")
const WAVE_SCENE: PackedScene = preload("res://scenes/characters/charm/charm_wave.tscn")
const LIT_SCENE: String = "res://scenes/levels/lust/level1_lit.tscn"
const PLAYER_NODE: NodePath = ^"Player"
const CRUCIFIX_LIGHT: NodePath = ^"Crucifix/Light"
const WAVE_LIGHT: NodePath = ^"Charm/Wave/Light"
const WAVE_LIGHT_UNIQUE: NodePath = ^"%Light"
const LIGHTS_ON_THE_ROCK: Array[NodePath] = [CRUCIFIX_LIGHT, WAVE_LIGHT]
const MOVED_LIGHT_NAME: StringName = &"MovedAway"
const RIG_ERROR: String = "LightingRig: no PointLight2D"
const SETUP_FRAMES: int = 120
const WARM_UP_FRAMES: int = 2
const WAVE_RADIUS: float = 40.0
const WAVE_MAX_RADIUS: float = 480.0
const WAVE_STEP: float = 1.0 / 60.0
const MAX_WAVE_STEPS: int = 600
const FLASHES_ON: float = 1.0
const FLASHES_OFF: float = 0.0


class RigErrorCounter:
	extends Logger
	var marker: String = ""
	var errors: int = 0

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtrace: Array[ScriptBacktrace]) -> void:
		if code.contains(marker) or rationale.contains(marker):
			errors += 1


var _failed: bool = false
var _settings: GameSettings


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_settings = root.get_node_or_null(^"Settings") as GameSettings
	await _both_lights_light_the_rock()
	await _a_missing_light_is_reported_and_the_other_still_lights_everything()
	await _with_flashes_off_the_wave_gives_no_light()
	quit(1 if _failed else 0)


func _both_lights_light_the_rock() -> void:
	var level: Node = await _load_lit_level(false)
	var player: Node = level.get_node(PLAYER_NODE)
	for light_path: NodePath in LIGHTS_ON_THE_ROCK:
		var light: PointLight2D = player.get_node_or_null(light_path) as PointLight2D
		var mask: int = light.range_item_cull_mask if light != null else 0
		_check(light != null and mask == LightingRig.MASK_EVERYTHING and mask & LightingRig.MASK_ROCK != 0,
				"%s on the man lights everything, the rock with it: found %s, mask %d (%d due)"
				% [light_path, light != null, mask, LightingRig.MASK_EVERYTHING])
	await _free(level)


func _a_missing_light_is_reported_and_the_other_still_lights_everything() -> void:
	var counter: RigErrorCounter = RigErrorCounter.new()
	counter.marker = RIG_ERROR
	OS.add_logger(counter)
	var level: Node = await _load_lit_level(true)
	OS.remove_logger(counter)
	var light: PointLight2D = level.get_node(PLAYER_NODE).get_node_or_null(CRUCIFIX_LIGHT) as PointLight2D
	var mask: int = light.range_item_cull_mask if light != null else 0
	_check(counter.errors == 1 and mask == LightingRig.MASK_EVERYTHING,
			"Without %s the rig reported %d error (1 due) and %s still lights everything: mask %d (%d due)"
			% [WAVE_LIGHT, counter.errors, CRUCIFIX_LIGHT, mask, LightingRig.MASK_EVERYTHING])
	await _free(level)


func _with_flashes_off_the_wave_gives_no_light() -> void:
	var peaks: Array[float] = []
	for flashes: float in [FLASHES_ON, FLASHES_OFF]:
		_settings.set_flashes(flashes)
		var wave: CharmWave = WAVE_SCENE.instantiate() as CharmWave
		root.add_child(wave)
		for _frame: int in WARM_UP_FRAMES:
			await process_frame
		var light: PointLight2D = wave.get_node(WAVE_LIGHT_UNIQUE) as PointLight2D
		wave.start(WAVE_RADIUS, WAVE_MAX_RADIUS)
		var peak: float = light.energy
		var steps: int = 0
		while steps < MAX_WAVE_STEPS and wave.update(WAVE_STEP, WAVE_MAX_RADIUS, false):
			peak = maxf(peak, light.energy)
			steps += 1
		peaks.append(peak)
		await _free(wave)
	_settings.set_flashes(GameSettings.DEFAULT_FLASHES)
	_check(peaks[0] > 0.0 and peaks[1] == 0.0,
			"The wave's light peaked at %.2f with Flashes on and %.2f with them off (0 due)" % [peaks[0], peaks[1]])


func _load_lit_level(move_wave_light: bool) -> Node:
	var level: Node = (load(LIT_SCENE) as PackedScene).instantiate()
	root.add_child(level)
	if move_wave_light:
		level.get_node(PLAYER_NODE).get_node(WAVE_LIGHT).name = MOVED_LIGHT_NAME
	var rig: LightingRig = null
	for _frame: int in SETUP_FRAMES:
		await process_frame
		rig = level.find_child("LightingRig", true, false) as LightingRig
		if rig != null and rig.is_ready():
			break
	var rig_ready: bool = rig != null and rig.is_ready()
	_check(rig_ready, "The lit level's rig set itself up: %s" % rig_ready)
	return level


func _free(node: Node) -> void:
	node.queue_free()
	await process_frame
	await process_frame


func _check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	_failed = _failed or not passed
