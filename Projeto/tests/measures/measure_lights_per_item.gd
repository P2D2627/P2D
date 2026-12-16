extends SceneTree

const LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const CAVE_MAP_PATH: NodePath = ^"Backdrop/CaveMap"
const WINDOW_SIZE := Vector2i(1920, 1080)
const SCREEN := Vector2(1920.0, 1080.0)
const GRID := Vector2i(5, 4)
const SPACING := Vector2(320.0, 220.0)
const FIRST_SPOT := Vector2(320.0, 210.0)
const LIGHT_RADIUS: float = 60.0
const LIGHT_TEXTURE_SIZE: int = 64
const OFF_SCREEN_LIGHTS: int = 15
const OFF_SCREEN_FROM := Vector2(4000.0, 540.0)
const OFF_SCREEN_STEP: float = 300.0
const OFF_SCREEN_WIDTH: float = 9000.0
const DARKNESS := Color(0.02, 0.02, 0.02)
const LIT_LUMA: float = 0.3
const PIECES := Vector2i(4, 4)
const WHITE_SIZE: int = 8
const SETTLE_FRAMES: int = 4
const MASK_PARALLAX: int = 4
const SCREEN_STEP: float = 120.0
const RIG_WAIT_FRAMES: int = 300
const WIDEST_ZOOM: float = 1.3
const OVER_LIMIT: int = 15
const NEAR_LIMIT: int = 12
const SHOTS_ARG: String = "--shots="

var _shots_dir: String = ""
var _white: ImageTexture
var _light_texture: GradientTexture2D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(SHOTS_ARG):
			_shots_dir = argument.trim_prefix(SHOTS_ARG)
	var white := Image.create(WHITE_SIZE, WHITE_SIZE, false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	_white = ImageTexture.create_from_image(white)
	_light_texture = _make_light_texture()
	print("Renderer: %s" % RenderingServer.get_current_rendering_method())
	await _made_up_case("one drawing, 20 lights on screen", Vector2i.ONE, false, 0)
	await _made_up_case("one drawing, 20 lights added in reverse", Vector2i.ONE, true, 0)
	await _made_up_case("one drawing, 15 lights off screen first", Vector2i.ONE, false, OFF_SCREEN_LIGHTS)
	await _made_up_case("drawing in 4 x 4 pieces, 20 lights", PIECES, false, 0)
	await _count_level_lights()
	quit(0)


func _made_up_case(label: String, pieces: Vector2i, reverse: bool, off_screen: int) -> void:
	var holder := Node2D.new()
	root.add_child(holder)
	var darkness := CanvasModulate.new()
	darkness.color = DARKNESS
	holder.add_child(darkness)
	var width: float = SCREEN.x if off_screen == 0 else OFF_SCREEN_WIDTH
	var piece_size := Vector2(width / pieces.x, SCREEN.y / pieces.y)
	for row: int in pieces.y:
		for column: int in pieces.x:
			var piece := Sprite2D.new()
			piece.texture = _white
			piece.centered = false
			piece.position = Vector2(column, row) * piece_size
			piece.scale = piece_size / float(WHITE_SIZE)
			holder.add_child(piece)
	for k: int in off_screen:
		_add_light(holder, OFF_SCREEN_FROM + Vector2(OFF_SCREEN_STEP * k, 0.0))
	var spots: Array[Vector2] = []
	for k: int in GRID.x * GRID.y:
		spots.append(FIRST_SPOT + Vector2(k % GRID.x, k / GRID.x) * SPACING)
	var order: Array[int] = []
	for k: int in spots.size():
		order.append(spots.size() - 1 - k if reverse else k)
	for k: int in order:
		_add_light(holder, spots[k])
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var to_pixels := Vector2(image.get_size()) / root.get_visible_rect().size
	var lit: Array[int] = []
	for k: int in spots.size():
		if image.get_pixelv(Vector2i(spots[k] * to_pixels)).get_luminance() > LIT_LUMA:
			lit.append(k)
	print("%s: %d of %d lit; lit spots (grid order): %s" % [label, lit.size(), spots.size(), str(lit)])
	if not _shots_dir.is_empty():
		image.save_png(_shots_dir.path_join(label.validate_filename() + ".png"))
	holder.queue_free()
	await process_frame


func _add_light(parent: Node, at: Vector2) -> void:
	var light := PointLight2D.new()
	light.texture = _light_texture
	light.texture_scale = LIGHT_RADIUS / (LIGHT_TEXTURE_SIZE * 0.5)
	light.position = at
	parent.add_child(light)


func _count_level_lights() -> void:
	var level := (load(LEVEL_PATH) as PackedScene).instantiate() as Node2D
	root.add_child(level)
	var rig: Node = null
	for _frame: int in RIG_WAIT_FRAMES:
		await process_frame
		rig = level.get_node_or_null(^"LightingRig")
		if rig != null and bool(rig.call(&"is_ready")):
			break
	var cave := level.get_node(CAVE_MAP_PATH) as Sprite2D
	var player := level.get_node(^"Player") as Node2D
	var cave_rect: Rect2 = cave.get_global_transform() * cave.get_rect()
	print("CaveMap: light mask %d, rect %s" % [cave.light_mask, cave_rect])
	var on_him_now: int = 0
	var on_him_all: int = 0
	var lights_now: Array[Rect2] = []
	var lights_all: Array[Rect2] = []
	for node: Node in level.find_children("*", "PointLight2D", true, false):
		var light := node as PointLight2D
		if light.range_item_cull_mask & cave.light_mask == 0 or light.texture == null:
			continue
		if player.is_ancestor_of(light):
			on_him_all += 1
			on_him_now += 1 if light.enabled else 0
			continue
		var size: Vector2 = Vector2(light.texture.get_size()) * light.texture_scale
		var rect := Rect2(light.global_position + light.offset - size * 0.5, size)
		if not rect.intersects(cave_rect):
			continue
		lights_all.append(rect)
		if light.enabled:
			lights_now.append(rect)
	var camera: Camera2D = level.get_viewport().get_camera_2d()
	var zooms: Array[float] = [camera.zoom.x if camera != null else 1.0, WIDEST_ZOOM]
	print("Lights on the CaveMap's mask: %d in the cave (%d on now), %d on the man (%d on now)"
			% [lights_all.size(), lights_now.size(), on_him_all, on_him_now])
	for zoom: float in zooms:
		_scan(cave_rect, SCREEN / zoom, lights_now, on_him_now, "zoom %.2f, lights on now" % zoom)
		_scan(cave_rect, SCREEN / zoom, lights_all, on_him_all, "zoom %.2f, every light on" % zoom)
	level.queue_free()
	await process_frame


func _scan(cave_rect: Rect2, screen: Vector2, rects: Array[Rect2], on_him: int, label: String) -> void:
	var most: int = 0
	var most_at := Vector2.ZERO
	var screens: int = 0
	var over: int = 0
	var near: int = 0
	var y: float = cave_rect.position.y
	while y < cave_rect.end.y:
		var x: float = cave_rect.position.x
		while x < cave_rect.end.x:
			var view := Rect2(Vector2(x, y) - screen * 0.5, screen)
			var count: int = on_him
			for rect: Rect2 in rects:
				if rect.intersects(view):
					count += 1
			screens += 1
			if count > OVER_LIMIT:
				over += 1
			if count > NEAR_LIMIT:
				near += 1
			if count > most:
				most = count
				most_at = Vector2(x, y)
			x += SCREEN_STEP
		y += SCREEN_STEP
	print("%s: at most %d lights on one screen (centre %s); %d of %d screens over %d, %d over %d"
			% [label, most, most_at, over, screens, OVER_LIMIT, near, NEAR_LIMIT])


func _make_light_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = LIGHT_TEXTURE_SIZE
	texture.height = LIGHT_TEXTURE_SIZE
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture
