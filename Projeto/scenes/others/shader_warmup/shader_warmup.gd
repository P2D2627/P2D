class_name ShaderWarmup
extends Node

const WarmupList = preload("res://scenes/others/shader_warmup/shader_warmup_list.gd")
const VIEW_SIZE := Vector2i(320, 180)
const CENTRE: Vector2 = Vector2(VIEW_SIZE) / 2.0
const STAND_IN_SIZE: float = 16.0

@export var effects: WarmupList = preload("res://scenes/others/shader_warmup/effects.tres")

var _texture: ImageTexture


static func can_run() -> bool:
	return DisplayServer.get_name() != "headless"


func run(level: Node) -> void:
	var views: Array[SubViewport] = make_views(level)
	for view: SubViewport in views:
		add_child(view)
	await RenderingServer.frame_post_draw
	for view: SubViewport in views:
		if is_instance_valid(view):
			view.queue_free()


func make_views(level: Node) -> Array[SubViewport]:
	var views: Array[SubViewport] = []
	var bounds: Rect2 = bounds_of(level)
	if bounds.has_area():
		views.append(_level_view(level, bounds))
	if effects != null:
		views.append(_lit_view())
		views.append(_unlit_view())
	return views


static func bounds_of(level: Node) -> Rect2:
	var bounds := Rect2()
	for node: Node in level.find_children("*", "TileMapLayer", true, false):
		var layer := node as TileMapLayer
		var used: Rect2i = layer.get_used_rect()
		if layer.tile_set == null or not used.has_area():
			continue
		var tile := Vector2(layer.tile_set.tile_size)
		var rect: Rect2 = layer.global_transform * Rect2(Vector2(used.position) * tile, Vector2(used.size) * tile)
		bounds = rect if not bounds.has_area() else bounds.merge(rect)
	return bounds


func _level_view(level: Node, bounds: Rect2) -> SubViewport:
	var view: SubViewport = _make_view()
	view.world_2d = (level as CanvasItem).get_world_2d() if level is CanvasItem else get_viewport().world_2d
	var camera := Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position = bounds.get_center()
	var fit: float = minf(VIEW_SIZE.x / bounds.size.x, VIEW_SIZE.y / bounds.size.y)
	camera.zoom = Vector2(fit, fit)
	view.add_child(camera)
	return view


func _lit_view() -> SubViewport:
	var view: SubViewport = _make_view()
	var light := PointLight2D.new()
	var glow := GradientTexture2D.new()
	glow.gradient = Gradient.new()
	glow.width = VIEW_SIZE.x * 2
	glow.height = VIEW_SIZE.y * 2
	light.texture = glow
	light.position = CENTRE
	view.add_child(light)
	for material: Material in effects.lit_rects:
		view.add_child(_rect(material))
	for material: Material in effects.lit_polygons:
		view.add_child(_polygon(material))
	for material: Material in effects.lit_particles:
		view.add_child(_particles(material))
	return view


func _unlit_view() -> SubViewport:
	var view: SubViewport = _make_view()
	for material: Material in effects.unlit_rects:
		view.add_child(_rect(material))
	for material: Material in effects.unlit_polygons:
		view.add_child(_polygon(material))
	for material: Material in effects.unlit_ninepatches:
		view.add_child(_ninepatch(material))
	for material: Material in effects.unlit_clipped:
		view.add_child(_clipped(material))
	for material: Material in effects.unlit_particles:
		view.add_child(_particles(material))
	return view


func _make_view() -> SubViewport:
	var view := SubViewport.new()
	view.size = VIEW_SIZE
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	return view


func _rect(material: Material) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = _white()
	sprite.position = CENTRE
	sprite.material = material
	return sprite


func _polygon(material: Material) -> Polygon2D:
	var polygon := Polygon2D.new()
	var half: float = STAND_IN_SIZE / 2.0
	polygon.polygon = PackedVector2Array([Vector2(-half, -half), Vector2(half, -half),
			Vector2(half, half), Vector2(-half, half)])
	polygon.position = CENTRE
	polygon.material = material
	return polygon


func _ninepatch(material: Material) -> NinePatchRect:
	var patch := NinePatchRect.new()
	patch.texture = _white()
	patch.size = Vector2(STAND_IN_SIZE, STAND_IN_SIZE) * 2.0
	patch.position = CENTRE - patch.size / 2.0
	patch.material = material
	return patch


func _particles(material: Material) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.texture = _white()
	particles.amount = 1
	particles.gravity = Vector2.ZERO
	particles.preprocess = particles.lifetime / 2.0
	particles.position = CENTRE
	particles.material = material
	return particles


func _clipped(material: Material) -> ColorRect:
	var mask := ColorRect.new()
	mask.size = Vector2(STAND_IN_SIZE, STAND_IN_SIZE)
	mask.position = CENTRE - mask.size / 2.0
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var inside := ColorRect.new()
	inside.size = mask.size
	inside.material = material
	mask.add_child(inside)
	return mask


func _white() -> ImageTexture:
	if _texture == null:
		var image := Image.create(int(STAND_IN_SIZE), int(STAND_IN_SIZE), false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_texture = ImageTexture.create_from_image(image)
	return _texture
