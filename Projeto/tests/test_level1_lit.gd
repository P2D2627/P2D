# Holds level 1's approved look in the game (ADR 0068): the lighting prototype, fenced in.
extends "res://tests/support/menu_test.gd"

const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")
const LivingBackdrop := preload("res://scenes/others/backdrop_fires/backdrop_fires.gd")

const BACKDROP_PATH: NodePath = ^"Backdrop"
const LIT_SCENE: String = "res://scenes/levels/lust/level1_lit.tscn"
const PLAIN_SCENE: String = "res://scenes/levels/lust/level1.tscn"
const PROTOTYPE_SCENE: String = "res://scenes/levels/prototypes/lighting/lighting_level1.tscn"
## Lust's shortcut, which takes him from the level to the tent at its end.
const SHORTCUT: StringName = &"lust_shortcut"
## Where the shortcut's case saves, so the player's save is never touched.
const SAVE_TEST_PATH: String = "user://test_level1_lit.cfg"
## Frames the shortcut gets to fade out and bring in the next copy of the level.
const SHORTCUT_FRAMES: int = 600
## Frames the rig gets to set itself up, which it does once the level is in the tree.
const SETUP_FRAMES: int = 120
## Frames the level runs once the rig is set up.
const RUN_FRAMES: int = 60
## The rig's settings as they were approved, played on 18/11 (#263, #266): mode A with the glow.
const APPROVED: Dictionary[StringName, Variant] = {
	&"mode": LightingRig.Mode.HYBRID,
	&"glow_on": true,
	&"shade_on": true,
	&"vision": LightingRig.VISION_OFF,
	&"unseen_blur_on": false,
	&"softness_step": 1,
	&"ambient": 0.45,
	&"man_radius": 900.0,
	&"depth_on": true,
	&"foreground_on": false,
	&"grade_on": false,
	&"fire_ramp_on": true,
	&"fog_on": true,
	&"rim_on": true,
	&"scene_light_on": true,
	&"outline_on": false,
	&"shadow_on": false,
	&"trail": LightingRig.TRAIL_SOUL,
	&"ink_on": true,
	&"crucifix_fx_on": true,
	&"dog_smoke_on": false,
	&"squash_on": true,
	&"background_fires_on": false,
}

var _errors: ErrorCounter = ErrorCounter.new()


func _initialize() -> void:
	OS.add_logger(_errors)
	await process_frame
	var results: Array[bool] = []
	results.append(await _new_game_starts_level_1_with_the_light())
	results.append(_the_lit_level_is_level_1_with_the_rig_and_then_the_backdrop_s_fires())
	results.append(_the_rig_s_settings_are_the_approved_ones())
	results.append(_the_lit_level_counts_as_level_1_in_the_run())
	results.append(await _it_runs_with_no_errors_and_builds_what_the_prototype_builds())
	results.append(await _a_restart_through_main_brings_the_rig_back_with_its_settings())
	results.append(await _lust_s_shortcut_keeps_the_light_and_saves_the_lit_level())
	results.append(await _the_effects_options_reach_the_dust())
	results.append(await _with_the_effects_options_already_chosen_the_dust_starts_fitted())
	OS.remove_logger(_errors)
	finish(results)


## Of the main scene's levels, the one that starts the game, the one New Game plays, is the lit one.
func _new_game_starts_level_1_with_the_light() -> bool:
	var main: Node = (await main_scene()).instantiate()
	var starts: Array[String] = []
	for entry: LevelEntry in main.get(&"levels") as Array[LevelEntry]:
		if entry != null and entry.starts_game and entry.in_menu and entry.scene != null:
			starts.append(entry.scene.resource_path)
	main.free()
	return report(starts == [LIT_SCENE], "The levels that start the game: %s" % [starts])


## The lit level is level 1 itself, the same root and children in the same order.
func _the_lit_level_is_level_1_with_the_rig_and_then_the_backdrop_s_fires() -> bool:
	var lit: Node = (load(LIT_SCENE) as PackedScene).instantiate()
	var plain: Node = (load(PLAIN_SCENE) as PackedScene).instantiate()
	var lit_names: Array[StringName] = []
	for child: Node in lit.get_children():
		lit_names.append(child.name)
	var plain_names: Array[StringName] = []
	for child: Node in plain.get_children():
		plain_names.append(child.name)
	var last_two: Array[Node] = lit.get_children().slice(-2)
	var rig_then_fires: bool = (last_two.size() == 2 and lit_names[-3] == &"Fires"
			and last_two[0].name == &"LightingRig" and last_two[0].get_script() == LightingRig
			and last_two[1].name == &"LivingBackdrop" and last_two[1].get_script() == LivingBackdrop)
	var same_level: bool = (lit is Level and lit.name == plain.name
			and lit_names.slice(0, -3) == plain_names)
	lit.free()
	plain.free()
	return report(same_level and rig_then_fires,
			"Lit level: level 1's root and children %s, then the fires, the rig and the backdrop's fires %s"
			% [same_level, rig_then_fires])


func _the_rig_s_settings_are_the_approved_ones() -> bool:
	var now: Dictionary[StringName, Variant] = _rig_settings()
	var differ: Array[String] = []
	for setting: StringName in APPROVED:
		if now[setting] != APPROVED[setting]:
			differ.append("%s %s (approved %s)" % [setting, now[setting], APPROVED[setting]])
	return report(differ.is_empty(), "The rig's settings that are not the approved ones: %s"
			% [differ])


## The lit level, and then the prototype's own scene.
func _it_runs_with_no_errors_and_builds_what_the_prototype_builds() -> bool:
	_errors.clear()
	var lit: Node = (load(LIT_SCENE) as PackedScene).instantiate()
	root.add_child(lit)
	# Each verdict on a node is taken while it is in the tree: once freed.
	var lit_rig: LightingRig = await _rig_in(lit)
	var lit_set_up: bool = lit_rig != null
	await wait_frames(RUN_FRAMES)
	var errors: PackedStringArray = _errors.take()
	var fires_nodes: Array[Node] = _nodes_of_the_backdrop_s_fires(lit)
	var lit_nodes: Array[String] = _nodes_of(lit, fires_nodes)
	lit.queue_free()
	await process_frame
	var prototype: Node = (load(PROTOTYPE_SCENE) as PackedScene).instantiate()
	root.add_child(prototype)
	var prototype_rig: LightingRig = await _rig_in(prototype)
	var prototype_set_up: bool = prototype_rig != null
	await wait_frames(RUN_FRAMES)
	var prototype_level: Node = prototype_rig.get_parent() if prototype_set_up else null
	var prototype_nodes: Array[String] = _nodes_of(prototype_level,
			_nodes_of_the_backdrop_s_fires(prototype_level))
	prototype.queue_free()
	await process_frame
	var both_set_up: bool = lit_set_up and prototype_set_up
	var same: bool = lit_nodes == prototype_nodes
	var first_difference: String = ""
	for index: int in mini(lit_nodes.size(), prototype_nodes.size()):
		if lit_nodes[index] != prototype_nodes[index]:
			first_difference = "at %d, lit %s, prototype %s" % [index, lit_nodes[index],
					prototype_nodes[index]]
			break
	return report(both_set_up and errors.is_empty() and same and not lit_nodes.is_empty()
			and fires_nodes.size() > 1,
			("Lit level: rigs set up %s; errors %s; but for the %d nodes of the backdrop's fires, the same %d"
			+ " nodes as the prototype's %d %s %s")
			% [both_set_up, errors, fires_nodes.size(), lit_nodes.size(), prototype_nodes.size(), same,
			first_difference])


## Through Main, with the lit level as the menu's only level, outside the run, so nothing is saved.
func _a_restart_through_main_brings_the_rig_back_with_its_settings() -> bool:
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Level 1, lit"
	entry.scene = load(LIT_SCENE) as PackedScene
	var levels: Array[LevelEntry] = [entry]
	var main: Node = await new_main(levels)
	(main.get_node(^"%MainMenu") as MainMenu).level_chosen.emit(0)
	await wait_for_the_change(main)
	var first: Node = level_in(main)
	var first_rig: LightingRig = null
	if first != null:
		first_rig = await _rig_in(first)
	var first_set_up: bool = first_rig != null
	var glow_before: bool = LightingRig.glow_on
	LightingRig.glow_on = not glow_before
	if first is Level:
		(first as Level).restart_requested.emit()
	var next: Node = null
	for _frame: int in SETUP_FRAMES:
		await process_frame
		next = level_in(main)
		if next != null and next != first:
			break
	var is_new: bool = next != null and next != first
	var next_rig: LightingRig = null
	if is_new:
		next_rig = await _rig_in(next)
	var next_set_up: bool = next_rig != null
	await wait_frames(2)
	var glow_shown: Variant = _glow_shown_in(next) if is_new else null
	var path: String = next.scene_file_path if is_new and is_instance_valid(next) else ""
	var kept: bool = LightingRig.glow_on != glow_before
	LightingRig.glow_on = glow_before
	await remove_main(main)
	return report(first_set_up and next_set_up and path == LIT_SCENE and kept
			and glow_shown == (not glow_before),
			("Restart through Main: first rig %s, a new lit copy %s with its rig %s, the glow setting "
			+ "kept %s and shown %s") % [first_set_up, path == LIT_SCENE, next_set_up, kept,
			glow_shown])


## RunStats files deaths and times by the level's run id.
func _the_lit_level_counts_as_level_1_in_the_run() -> bool:
	var ids: Array[StringName] = []
	for path: String in [PLAIN_SCENE, LIT_SCENE]:
		var level: Level = (load(path) as PackedScene).instantiate() as Level
		ids.append(level.get_run_id() if level != null else &"(not a Level)")
		if level != null:
			level.free()
	return report(ids[0] == ids[1], "Run ids, plain and lit: %s" % [ids])


## In a new game on the lit level, Lust's shortcut, accepted with no balloon showing.
func _lust_s_shortcut_keeps_the_light_and_saves_the_lit_level() -> bool:
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	var offers: GameOffers = root.get_node(^"Offers") as GameOffers
	var default_save_path: String = SaveFile.default_path
	SaveFile.default_path = SAVE_TEST_PATH
	_delete_test_save()
	progress.reset()
	offers.clear()
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Level 1, lit"
	entry.scene = load(LIT_SCENE) as PackedScene
	entry.starts_game = true
	var levels: Array[LevelEntry] = [entry]
	var main: Node = await new_main(levels)
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	await wait_for_the_change(main)
	var first: Node = level_in(main)
	var first_rig: LightingRig = await _rig_in(first) if first != null else null
	var first_set_up: bool = first_rig != null
	offers.accept(SHORTCUT)
	var next: Node = null
	for _frame: int in SHORTCUT_FRAMES:
		await process_frame
		next = level_in(main)
		if next != null and next != first:
			break
	var moved: bool = next != null and next != first
	var path: String = next.scene_file_path if moved else ""
	var next_rig: LightingRig = await _rig_in(next) if moved else null
	var next_set_up: bool = next_rig != null
	var saved: Dictionary = SaveFile.new().read()
	var saved_path: String = saved.get("scene", "")
	await remove_main(main)
	progress.reset()
	offers.clear()
	_delete_test_save()
	SaveFile.default_path = default_save_path
	return report(first_set_up and path == LIT_SCENE and next_set_up and saved_path == LIT_SCENE,
			("Lust's shortcut from the lit level: first rig %s; it goes to %s with its rig %s; the save "
			+ "holds %s") % [first_set_up, path, next_set_up, saved_path])


## The case's save, its copy and its run file go; global paths, as DirAccess needs them.
func _delete_test_save() -> void:
	var save: SaveFile = SaveFile.new()
	for path: String in [save.path, save.path + SaveFile.COPY_SUFFIX, save.get_run_path()]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## The rig's settings, as the APPROVED table names them.
func _rig_settings() -> Dictionary[StringName, Variant]:
	return {
		&"mode": LightingRig.mode,
		&"glow_on": LightingRig.glow_on,
		&"shade_on": LightingRig.shade_on,
		&"vision": LightingRig.vision,
		&"unseen_blur_on": LightingRig.unseen_blur_on,
		&"softness_step": LightingRig.softness_step,
		&"ambient": LightingRig.ambient,
		&"man_radius": LightingRig.man_radius,
		&"depth_on": LightingRig.depth_on,
		&"foreground_on": LightingRig.foreground_on,
		&"grade_on": LightingRig.grade_on,
		&"fire_ramp_on": LightingRig.fire_ramp_on,
		&"fog_on": LightingRig.fog_on,
		&"rim_on": LightingRig.rim_on,
		&"scene_light_on": LightingRig.scene_light_on,
		&"outline_on": LightingRig.outline_on,
		&"shadow_on": LightingRig.shadow_on,
		&"trail": LightingRig.trail,
		&"ink_on": LightingRig.ink_on,
		&"crucifix_fx_on": LightingRig.crucifix_fx_on,
		&"dog_smoke_on": LightingRig.dog_smoke_on,
		&"squash_on": LightingRig.squash_on,
		&"background_fires_on": LightingRig.BACKGROUND_FIRES_ON,
	}


## In the lit level, Background motion off hides the air's dust and stops its emitters.
func _the_effects_options_reach_the_dust() -> bool:
	var global_settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if global_settings == null:
		return report(false, "Effects options on the dust: the autoload Settings is missing")
	var lit: Node = (load(LIT_SCENE) as PackedScene).instantiate()
	root.add_child(lit)
	var rig: LightingRig = await _rig_in(lit)
	if rig == null:
		lit.queue_free()
		await process_frame
		return report(false, "Effects options on the dust: the rig was never set up")
	var air: Node2D = lit.find_child("ProtoDust", true, false) as Node2D
	var air_emitters: Array[CPUParticles2D] = _emitters_in(air)
	var emitters: Array[CPUParticles2D] = air_emitters.duplicate()
	emitters.append_array(_emitters_in(lit.find_child("ContactDust", true, false)))
	var full: Array[int] = _amounts_of(emitters)
	global_settings.set_reduced_particles(true)
	await wait_frames(2)
	var expected_fewer: Array[int] = []
	for amount: int in full:
		expected_fewer.append(global_settings.particle_amount(amount))
	var fewer: Array[int] = _amounts_of(emitters)
	global_settings.set_reduced_particles(false)
	await wait_frames(2)
	var full_again: Array[int] = _amounts_of(emitters)
	global_settings.set_background_motion(false)
	await wait_frames(2)
	var air_still: bool = not air.visible and air_emitters.all(
			func(emitter: CPUParticles2D) -> bool: return not emitter.emitting)
	global_settings.set_background_motion(true)
	await wait_frames(2)
	var air_moves: bool = air.visible and air_emitters.all(
			func(emitter: CPUParticles2D) -> bool: return emitter.emitting)
	global_settings.set_background_motion(GameSettings.DEFAULT_BACKGROUND_MOTION)
	global_settings.set_reduced_particles(GameSettings.DEFAULT_REDUCED_PARTICLES)
	lit.queue_free()
	await process_frame
	return report(air_emitters.size() == 2 and emitters.size() > air_emitters.size()
			and fewer == expected_fewer and full_again == full and air_still and air_moves,
			("Effects options on the dust: %d emitters of the air's dust and %d in all; Fewer "
			+ "particles takes %s to %s (expected %s) and back to %s; Background motion off "
			+ "hides and stops the air's dust %s, on shows and starts it %s")
			% [air_emitters.size(), emitters.size(), full, fewer, expected_fewer, full_again,
			air_still, air_moves])


## With Fewer particles on and Background motion off before the lit level comes in.
func _with_the_effects_options_already_chosen_the_dust_starts_fitted() -> bool:
	var global_settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if global_settings == null:
		return report(false, "Effects options from the start: the autoload Settings is missing")
	global_settings.set_reduced_particles(true)
	global_settings.set_background_motion(false)
	var lit: Node = (load(LIT_SCENE) as PackedScene).instantiate()
	root.add_child(lit)
	var rig_ready: bool = await _rig_in(lit) != null
	var air: Node2D = lit.find_child("ProtoDust", true, false) as Node2D if rig_ready else null
	var contact: Node2D = lit.find_child("ContactDust", true, false) as Node2D
	var air_emitters: Array[CPUParticles2D] = _emitters_in(air)
	var contact_emitters: Array[CPUParticles2D] = _emitters_in(contact)
	var expected: Array[int] = []
	for amount: int in LightingRig.DUST_AMOUNTS:
		expected.append(global_settings.particle_amount(amount))
	for emitter: CPUParticles2D in contact_emitters:
		expected.append(global_settings.particle_amount(int(emitter.get_meta(&"full_amount", 0))))
	var emitters: Array[CPUParticles2D] = air_emitters.duplicate()
	emitters.append_array(contact_emitters)
	var amounts: Array[int] = _amounts_of(emitters)
	var air_still: bool = (air != null and not air.visible and air_emitters.all(
			func(emitter: CPUParticles2D) -> bool: return not emitter.emitting))
	var contact_runs: bool = (contact != null and contact.is_visible_in_tree()
			and contact.can_process())
	global_settings.set_background_motion(GameSettings.DEFAULT_BACKGROUND_MOTION)
	global_settings.set_reduced_particles(GameSettings.DEFAULT_REDUCED_PARTICLES)
	lit.queue_free()
	await process_frame
	return report(rig_ready and air_emitters.size() == 2 and not contact_emitters.is_empty()
			and amounts == expected and air_still and contact_runs,
			("Effects options from the start: rig set up %s; %d emitters of the air's dust and %d "
			+ "of the contact dust, with %s (expected %s); the air's dust hidden and stopped %s; "
			+ "the contact dust shows and runs %s")
			% [rig_ready, air_emitters.size(), contact_emitters.size(), amounts, expected,
			air_still, contact_runs])


## The particle emitters under node.
func _emitters_in(node: Node) -> Array[CPUParticles2D]:
	var emitters: Array[CPUParticles2D] = []
	if node == null:
		return emitters
	for emitter: Node in node.find_children("*", "CPUParticles2D", true, false):
		emitters.append(emitter as CPUParticles2D)
	return emitters


func _amounts_of(emitters: Array[CPUParticles2D]) -> Array[int]:
	var amounts: Array[int] = []
	for emitter: CPUParticles2D in emitters:
		amounts.append(emitter.amount)
	return amounts


## The rig under node once it has set itself up; null if it has not in Setup Frames.
func _rig_in(node: Node) -> LightingRig:
	for _frame: int in SETUP_FRAMES:
		await process_frame
		if not is_instance_valid(node):
			return null
		var rig: LightingRig = node.find_child("LightingRig", true, false) as LightingRig
		if rig != null and rig.is_ready():
			return rig
	return null


## Whether the glow of the rig's environment under level is on; null with no environment.
func _glow_shown_in(level: Node) -> Variant:
	if level == null or not is_instance_valid(level):
		return null
	var found: Array[Node] = level.find_children("*", "WorldEnvironment", true, false)
	if found.is_empty() or (found[0] as WorldEnvironment).environment == null:
		return null
	return (found[0] as WorldEnvironment).environment.glow_enabled


func _nodes_of_the_backdrop_s_fires(level: Node) -> Array[Node]:
	var nodes: Array[Node] = []
	for child: Node in level.get_children():
		if child.get_script() == LivingBackdrop:
			nodes.append(child)
	for layer_name: StringName in LivingBackdrop.LAYER_NAMES:
		var layer: Node = level.get_node(BACKDROP_PATH).get_node(NodePath(layer_name))
		for node: Node in layer.find_children("*", "", true, false):
			if node.owner == null:
				nodes.append(node)
	return nodes


## The nodes under level, in the tree's order, which is the order they are drawn in.
func _nodes_of(level: Node, left_out: Array[Node] = []) -> Array[String]:
	var nodes: Array[String] = []
	if level == null:
		return nodes
	var skipped: Dictionary[Node, bool] = {}
	for node: Node in left_out:
		skipped[node] = true
	for node: Node in level.find_children("*", "", true, false):
		if skipped.has(node):
			continue
		var name_part: String = "" if String(node.name).begins_with("@") else String(node.name)
		var line: String = "%s %s" % [node.get_class(), name_part]
		if node is CanvasItem:
			line += " z%d %s" % [(node as CanvasItem).z_index, (node as CanvasItem).visible]
		elif node is CanvasLayer:
			line += " layer%d %s" % [(node as CanvasLayer).layer, (node as CanvasLayer).visible]
		nodes.append(line)
	return nodes


## Counts what the engine logs as an error, script and shader errors included.
class ErrorCounter extends Logger:
	var _mutex: Mutex = Mutex.new()
	var _errors: PackedStringArray = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		_errors.append("%s:%d %s" % [file, line, rationale if not rationale.is_empty() else code])
		_mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func clear() -> void:
		_mutex.lock()
		_errors.clear()
		_mutex.unlock()

	## The errors logged since the last clear, and a clear.
	func take() -> PackedStringArray:
		_mutex.lock()
		var taken: PackedStringArray = _errors.duplicate()
		_errors.clear()
		_mutex.unlock()
		return taken
