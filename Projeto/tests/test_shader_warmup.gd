extends "res://tests/support/player_test.gd"

const Warmup = preload("res://scenes/others/shader_warmup/shader_warmup.gd")
const LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const ROUTE_PATH: String = "res://tests/support/level1_route.json"
const HUD_PATH: String = "res://scenes/screens/soul_hud/soul_hud.tscn"


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(report(not Warmup.can_run(), "headless draws nothing, so the warm-up never runs"))
	results.append_array(_the_effects_load_from_their_exact_paths())
	results.append(await _the_level_picture_holds_the_whole_route())
	results.append_array(await _the_views_draw_the_level_and_each_effect_once())
	finish(results)


func _the_effects_load_from_their_exact_paths() -> Array[bool]:
	var warmup: Warmup = Warmup.new()
	var effects: Warmup.WarmupList = warmup.effects
	warmup.queue_free()
	var lists: Array[Array] = [effects.lit_rects, effects.lit_polygons, effects.unlit_rects,
			effects.unlit_polygons, effects.unlit_ninepatches, effects.lit_particles,
			effects.unlit_particles, effects.unlit_clipped]
	var shaders: Array[Shader] = []
	var wrong: PackedStringArray = []
	for list: Array in lists:
		for material: Material in list:
			if not material is ShaderMaterial:
				continue
			var shader: Shader = (material as ShaderMaterial).shader
			shaders.append(shader)
			var path: String = shader.resource_path if shader != null else ""
			if path.is_empty() or not DirAccess.get_files_at(path.get_base_dir()).has(path.get_file()):
				wrong.append(path if not path.is_empty() else "an empty entry")
	return [
		report(not shaders.is_empty(), "the effects list has %d shaders" % shaders.size()),
		report(wrong.is_empty(), "every effect's file is on disk as named: %s"
				% ("yes" if wrong.is_empty() else ", ".join(wrong))),
	]


func _the_level_picture_holds_the_whole_route() -> bool:
	var level: Node = (load(LEVEL_PATH) as PackedScene).instantiate()
	root.add_child(level)
	await process_frame
	var bounds: Rect2 = Warmup.bounds_of(level)
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTE_PATH))
	var outside: Array[Vector2] = []
	var floors: int = 0
	for leg: Dictionary in route["legs"]:
		for step: Dictionary in leg["steps"]:
			var spot := Vector2(float(step["move"]["x"]), float(step["move"]["y"]))
			floors += 1
			if not bounds.has_point(spot):
				outside.append(spot)
	var player: Node2D = level.get_node(^"Player") as Node2D
	var start_inside: bool = bounds.has_point(player.global_position)
	level.queue_free()
	await process_frame
	return report(bounds.has_area() and outside.is_empty() and start_inside,
			"level 1's picture, %s, holds his start and all %d route floors (outside: %s)"
			% [bounds, floors, outside])


func _the_views_draw_the_level_and_each_effect_once() -> Array[bool]:
	var level: Node2D = (load(LEVEL_PATH) as PackedScene).instantiate() as Node2D
	root.add_child(level)
	await process_frame
	var warmup: Warmup = Warmup.new()
	var effects: Warmup.WarmupList = warmup.effects
	var views: Array[SubViewport] = warmup.make_views(level)
	var once: int = 0
	for view: SubViewport in views:
		if view.size == Warmup.VIEW_SIZE and view.render_target_update_mode == SubViewport.UPDATE_ONCE:
			once += 1
	var bounds: Rect2 = Warmup.bounds_of(level)
	var level_view: SubViewport = views[0] if views.size() == 3 else null
	var camera: Camera2D = level_view.get_child(0) as Camera2D if level_view != null else null
	var whole: bool = (camera != null and camera.position == bounds.get_center()
			and bounds.size.x * camera.zoom.x <= Warmup.VIEW_SIZE.x + 0.5
			and bounds.size.y * camera.zoom.y <= Warmup.VIEW_SIZE.y + 0.5)
	var lit: int = (effects.lit_rects.size() + effects.lit_polygons.size()
			+ effects.lit_particles.size())
	var unlit: int = (effects.unlit_rects.size() + effects.unlit_polygons.size()
			+ effects.unlit_ninepatches.size() + effects.unlit_clipped.size()
			+ effects.unlit_particles.size())
	var results: Array[bool] = [
		report(views.size() == 3 and once == 3, "three views, each drawn once at %s (%d of %d)"
				% [Warmup.VIEW_SIZE, once, views.size()]),
		report(level_view != null and level_view.world_2d == level.get_world_2d() and whole,
				"the first view looks at the level's own world, all of it"),
		report(views.size() == 3 and views[1].get_child_count() == lit + 1 and _has_light(views[1]),
				"the lit view draws the %d lit effects under a light" % lit),
		report(views.size() == 3 and views[2].get_child_count() == unlit and not _has_light(views[2]),
				"the unlit view draws the %d unlit effects without one" % unlit),
		views.size() == 3 and _the_unlit_view_draws_every_hud_particle(views[2]),
	]
	for view: SubViewport in views:
		view.queue_free()
	warmup.queue_free()
	level.queue_free()
	await process_frame
	return results


func _the_unlit_view_draws_every_hud_particle(view: SubViewport) -> bool:
	var drawn: Array[Material] = []
	for node: Node in view.find_children("*", "CPUParticles2D", false, false):
		drawn.append((node as CPUParticles2D).material)
	var hud: Node = (load(HUD_PATH) as PackedScene).instantiate()
	var particles: Array[Node] = hud.find_children("*", "CPUParticles2D", true, false)
	var cold: PackedStringArray = []
	for node: Node in particles:
		if not drawn.has((node as CPUParticles2D).material):
			cold.append(node.name)
	hud.queue_free()
	return report(not particles.is_empty() and cold.is_empty(), ("the unlit view draws the material of each of"
			+ " the soul bar's %d particles, without light as the bar draws them (#375): %s")
			% [particles.size(), "yes" if cold.is_empty() else "not " + ", ".join(cold)])


func _has_light(view: SubViewport) -> bool:
	return not view.find_children("*", "PointLight2D", true, false).is_empty()
