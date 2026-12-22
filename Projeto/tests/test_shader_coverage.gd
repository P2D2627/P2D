extends "res://tests/support/menu_test.gd"

const Warmup = preload("res://scenes/others/shader_warmup/shader_warmup.gd")
const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")
const BrambleDeath = preload("res://scenes/characters/player/bramble_death.gd")
const LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const SHADER_EXTENSION: String = "gdshader"
const SETUP_FRAMES: int = 120
const COLD_ON_PURPOSE: Dictionary[String, String] = {
	"res://scenes/levels/prototypes/lighting/background_fire_blur.gdshader":
			"the background fires are off for good (BACKGROUND_FIRES_ON)",
	"res://scenes/others/shaders/sink.gdshader":
			"with the rim on, the rig gives every SinkingDrawing proto_rim in its place",
	"res://scenes/levels/prototypes/lighting/light_composite.gdshader":
			"lighting mode B only",
	"res://scenes/levels/prototypes/lighting/vision_mask.gdshader":
			"the man's sight is off",
	"res://scenes/levels/prototypes/lighting/vision_polygon.gdshader":
			"the man's sight is off",
	"res://scenes/levels/prototypes/lighting/proto_smoke_stamp.gdshader":
			"the man's ash and light trails and the dogs' smoke are off",
	"res://scenes/levels/prototypes/lighting/proto_smoke_ash.gdshader":
			"the man's ash and light trails and the dogs' smoke are off",
	"res://scenes/levels/prototypes/lighting/proto_smoke_light.gdshader":
			"the man's ash and light trails and the dogs' smoke are off",
	"res://scenes/others/shaders/bramble_cut_piece.gdshader":
			"the brambles pull him in and never cut him apart (cut_apart)",
	"res://scenes/others/shaders/depth_fade.gdshader":
			"no scene or script uses it",
	"res://scenes/others/shaders/rim_fade.gdshader":
			"the fire field draws the stone rim, its fade turned on in the field's look (rim_fade)",
	"res://scenes/others/shaders/distance_haze.gdshader":
			"the living backdrop draws the Far, Mid and Near rocks with looks of its own that carry the haze",
}


func _initialize() -> void:
	var results: Array[bool] = []
	var files: PackedStringArray = _shader_files("res://")
	var listed: Dictionary[String, bool] = _listed_for_the_warm_up()
	var by_menu: Dictionary[String, bool] = await _drawn_by_the_menu()
	var by_level: Dictionary[String, bool] = await _drawn_by_level_1()
	results.append(report(not by_level.is_empty(), "level 1's rig set itself up within %d frames"
			% SETUP_FRAMES))
	results.append(_every_shader_file_is_warmed_or_cold_on_purpose(files, [listed, by_menu, by_level]))
	results.append(_the_cold_ones_are_on_disk_and_drawn_nowhere(files, [listed, by_menu, by_level]))
	results.append(_the_brambles_pull_him_in_rather_than_cut_him_apart())
	finish(results)


func _the_brambles_pull_him_in_rather_than_cut_him_apart() -> bool:
	var player: Node = PLAYER_SCENE.instantiate()
	var cut_apart: Variant = null
	for node: Node in player.find_children("*", "Node", true, false):
		if node.get_script() == BrambleDeath:
			cut_apart = (node.get(&"stats") as Resource).get(&"cut_apart")
	player.queue_free()
	return report(cut_apart == false, ("the player's brambles pull him in, cut_apart is %s: on, put"
			+ " bramble_cut_piece in the warm-up's lit_polygons and out of the cold ones") % [cut_apart])


func _every_shader_file_is_warmed_or_cold_on_purpose(files: PackedStringArray,
		warmers: Array[Dictionary]) -> bool:
	var neither: PackedStringArray = []
	var warmed: int = 0
	for file: String in files:
		if _warmed_by(file, warmers):
			warmed += 1
		elif not COLD_ON_PURPOSE.has(file):
			neither.append(file)
	return report(not files.is_empty() and neither.is_empty(),
			("%d .gdshader files: %d warmed (%d in the warm-up's list, %d drawn by the menu, %d by level 1),"
			+ " %d cold on purpose; neither: %s") % [files.size(), warmed, warmers[0].size(),
			warmers[1].size(), warmers[2].size(), COLD_ON_PURPOSE.size(),
			", ".join(neither) if not neither.is_empty() else "none"])


func _the_cold_ones_are_on_disk_and_drawn_nowhere(files: PackedStringArray,
		warmers: Array[Dictionary]) -> bool:
	var wrong: PackedStringArray = []
	for file: String in COLD_ON_PURPOSE:
		print("  cold on purpose: %s, %s" % [file.get_file(), COLD_ON_PURPOSE[file]])
		if not files.has(file):
			wrong.append("%s is not on disk" % file)
		elif _warmed_by(file, warmers):
			wrong.append("%s is warmed after all" % file)
	return report(wrong.is_empty(), ("the %d cold on purpose are on disk and warmed nowhere, under the"
			+ " rig settings test_level1_lit pins: %s") % [COLD_ON_PURPOSE.size(),
			"yes" if wrong.is_empty() else "; ".join(wrong)])


func _warmed_by(file: String, warmers: Array[Dictionary]) -> bool:
	for warmer: Dictionary in warmers:
		if warmer.has(file):
			return true
	return false


func _shader_files(dir: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == SHADER_EXTENSION:
			found.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			found.append_array(_shader_files(dir.path_join(sub)))
	return found


func _listed_for_the_warm_up() -> Dictionary[String, bool]:
	var warmup: Warmup = Warmup.new()
	var effects: Warmup.WarmupList = warmup.effects
	warmup.queue_free()
	var lists: Array[Array] = [effects.lit_rects, effects.lit_polygons, effects.unlit_rects,
			effects.unlit_polygons, effects.unlit_ninepatches, effects.lit_particles,
			effects.unlit_particles, effects.unlit_clipped]
	var listed: Dictionary[String, bool] = {}
	for list: Array in lists:
		for material: Material in list:
			if material is ShaderMaterial and (material as ShaderMaterial).shader != null:
				listed[(material as ShaderMaterial).shader.resource_path] = true
	return listed


func _drawn_by_the_menu() -> Dictionary[String, bool]:
	var main: Node = await new_main()
	var drawn: Dictionary[String, bool] = _drawn_in(main, main.get_node(^"%LevelSlot"))
	await remove_main(main)
	return drawn


func _drawn_by_level_1() -> Dictionary[String, bool]:
	var level: Node = (load(LEVEL_PATH) as PackedScene).instantiate()
	root.add_child(level)
	var drawn: Dictionary[String, bool] = {}
	if await _rig_is_set_up_in(level):
		drawn = _drawn_in(level, null)
	level.queue_free()
	await process_frame
	return drawn


func _rig_is_set_up_in(level: Node) -> bool:
	for _frame: int in SETUP_FRAMES:
		await process_frame
		var rig: LightingRig = level.find_child("LightingRig", true, false) as LightingRig
		if rig != null and rig.is_ready():
			return true
	return false


func _drawn_in(top: Node, left_out: Node) -> Dictionary[String, bool]:
	var drawn: Dictionary[String, bool] = {}
	for node: Node in top.find_children("*", "CanvasItem", true, false):
		var item: CanvasItem = node as CanvasItem
		if not item.is_visible_in_tree() or (left_out != null and left_out.is_ancestor_of(item)):
			continue
		var shader_material: ShaderMaterial = item.material as ShaderMaterial
		if shader_material != null and shader_material.shader != null:
			drawn[shader_material.shader.resource_path] = true
	return drawn
