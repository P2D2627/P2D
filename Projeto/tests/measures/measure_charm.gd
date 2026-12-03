extends "res://tests/support/player_test.gd"

const DOG_SCENE: PackedScene = preload("res://scenes/characters/demon/demon.tscn")
const GLUTTON_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/glutton.tscn")
const CHARM_NODE: NodePath = ^"Charm"
const CRUCIFIX_NODE: NodePath = ^"Crucifix"
const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")
const LOOK_NODE: NodePath = ^"Sprite/CharmedLook"
const WAVE_NODE: NodePath = ^"Charm/Wave"
const WAVE_LIGHT_NODE: NodePath = ^"Light"
const WARM_UP_NODE: String = "LookWarmUp"
const ROCK_COLOR: Color = Color(0.22, 0.2, 0.24)
const ROCK_QUAD: Vector2i = Vector2i(2, 2)
const ROCK_Z: int = -1
const DOG_XS: Array[float] = [-420.0, -300.0, -180.0, 180.0, 300.0, 420.0]
const GLUTTON_X: float = 240.0
const FLOOR_HALF_WIDTH: float = 2000.0
const SPAWN_Y: float = -2.0
const WINDOW_SIZE: Vector2i = Vector2i(1920, 1080)
const HEADLESS: String = "headless"
const SETTLE_FRAMES: int = 3
const BEFORE_TIME: float = 0.5
const WAVE_TIME: float = 0.6
const CHARMED_TIME: float = 2.0
const WARM_UP_CALLS: int = 100
const WARM_CALLS: int = 2000
const USEC_PER_MS: float = 1000.0

var _progress: GameProgress
var _viewport: RID
var _last_frame_usec: int = 0
var _worst_frame_usec: int = 0
var _warm_up_drawn: bool = false


func _initialize() -> void:
	await process_frame
	_progress = root.get_node_or_null(^"GameState") as GameProgress
	var windowed: bool = DisplayServer.get_name() != HEADLESS
	if windowed:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		DisplayServer.window_set_size(WINDOW_SIZE)
	_viewport = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_viewport, true)
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var rock: Sprite2D = _make_rock()
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	await physics_frame
	_last_frame_usec = Time.get_ticks_usec()
	process_frame.connect(_track_frame)
	RenderingServer.frame_pre_draw.connect(_check_warm_up)
	var man: Player = await _spawn_man()
	await process_frame
	process_frame.disconnect(_track_frame)
	RenderingServer.frame_pre_draw.disconnect(_check_warm_up)
	if man == null:
		printerr("The man never landed.")
		quit(1)
		return
	var camera: Camera2D = _follow(man)
	var demons: Array[DemonBase] = []
	for x: float in DOG_XS:
		demons.append(await _spawn_dog(x))
	demons.append(await _spawn_glutton(GLUTTON_X))
	var charm: Charm = man.get_node(CHARM_NODE) as Charm
	var wave: Node2D = man.get_node(WAVE_NODE) as Node2D
	var same_shaders: bool = _warm_ups_match(wave, demons[0].get_node(LOOK_NODE) as CharmedLook)
	(wave.get_node(WAVE_LIGHT_NODE) as PointLight2D).range_item_cull_mask = LightingRig.MASK_EVERYTHING
	var stand_in: StandInInput = put_a_stand_in(man)
	var uses: Array[int] = [0]
	charm.used.connect(func() -> void: uses[0] += 1)
	var window: Vector2i = DisplayServer.window_get_size()
	print("Charm, %d dogs and 1 glutton in reach, %s, vsync off"
			% [DOG_XS.size(), "window %d x %d" % [window.x, window.y] if windowed else "headless"])
	print("phase | frames | frame ms | worst frame ms | render CPU ms | render GPU ms")
	print("man's spawn | - | - | %.3f | - | -" % (_worst_frame_usec / USEC_PER_MS))
	await _measure("before the press", BEFORE_TIME)
	await physics_frame
	stand_in.crucifix_held = false
	stand_in.crucifix_held = true
	await _measure("wave", WAVE_TIME)
	var charmed: int = demons.filter(func(demon: DemonBase) -> bool: return demon.is_charmed()).size()
	await _measure("charmed", CHARMED_TIME)
	var looks: Array[CharmedLook] = []
	for demon: DemonBase in demons:
		looks.append(demon.get_node(LOOK_NODE) as CharmedLook)
	var look_us: float = _look_cost_ms(looks) * USEC_PER_MS
	print("Charmed after the wave: %d of %d; CharmedLook._process(): %.2f us a call for each, while they are"
			% [charmed, demons.size(), look_us])
	var warm_up_ok: bool = _warm_up_drawn or not windowed
	print("The looks' warm-up drawn while the man spawned: %s" % (str(_warm_up_drawn) if windowed else "headless"))
	print("The warm-ups draw with the shaders of the looks and the wisps: %s" % same_shaders)
	var used: bool = uses[0] == 1
	for node: Node in [ground, rock, camera] + demons:
		node.queue_free()
	await remove_player(man)
	await process_frame
	if not used:
		printerr("The press never used the charm.")
	if not warm_up_ok:
		printerr("The looks' warm-up never reached a draw.")
	if not same_shaders:
		printerr("A warm-up draws with another shader than the one it warms up.")
	quit(0 if used and warm_up_ok and same_shaders else 1)


func _make_rock() -> Sprite2D:
	var image: Image = Image.create_empty(ROCK_QUAD.x, ROCK_QUAD.y, false, Image.FORMAT_RGBA8)
	image.fill(ROCK_COLOR)
	var rock: Sprite2D = Sprite2D.new()
	rock.texture = ImageTexture.create_from_image(image)
	rock.scale = Vector2(FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	rock.light_mask = LightingRig.MASK_ROCK
	rock.z_index = ROCK_Z
	root.add_child(rock)
	return rock


func _warm_ups_match(wave: Node2D, look: CharmedLook) -> bool:
	var shard_material: ShaderMaterial = wave.get(&"shard_material") as ShaderMaterial
	if shard_material == null or shard_material.shader != look.wisp_material.shader:
		return false
	for warm_up: Node in wave.get_node(WARM_UP_NODE).get_children():
		var material: ShaderMaterial = (warm_up as CanvasItem).material as ShaderMaterial
		if material == null or material.shader != look.body_material.shader:
			return false
	return true


func _measure(label: String, seconds: float) -> void:
	var end_frame: int = Engine.get_physics_frames() + ceili(seconds * Engine.physics_ticks_per_second)
	var frames: int = 0
	var worst_usec: int = 0
	var cpu_ms: float = 0.0
	var gpu_ms: float = 0.0
	var start: int = Time.get_ticks_usec()
	var last: int = start
	while Engine.get_physics_frames() < end_frame:
		await process_frame
		var now: int = Time.get_ticks_usec()
		worst_usec = maxi(worst_usec, now - last)
		last = now
		frames += 1
		cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(_viewport)
		gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(_viewport)
	var count: float = maxf(float(frames), 1.0)
	print("%s | %d | %.3f | %.3f | %.3f | %.3f" % [label, frames,
			(last - start) / USEC_PER_MS / count, worst_usec / USEC_PER_MS, cpu_ms / count, gpu_ms / count])


func _check_warm_up() -> void:
	var warm_up: Node2D = root.find_child(WARM_UP_NODE, true, false) as Node2D
	_warm_up_drawn = _warm_up_drawn or (warm_up != null and warm_up.is_visible_in_tree())


func _track_frame() -> void:
	var now: int = Time.get_ticks_usec()
	_worst_frame_usec = maxi(_worst_frame_usec, now - _last_frame_usec)
	_last_frame_usec = now


func _look_cost_ms(looks: Array[CharmedLook]) -> float:
	var delta: float = 1.0 / Engine.physics_ticks_per_second
	for _call: int in WARM_UP_CALLS:
		for look: CharmedLook in looks:
			look._process(delta)
	var start: int = Time.get_ticks_usec()
	for _call: int in WARM_CALLS:
		for look: CharmedLook in looks:
			look._process(delta)
	return (Time.get_ticks_usec() - start) / USEC_PER_MS / WARM_CALLS / maxf(float(looks.size()), 1.0)


func _spawn_man() -> Player:
	_progress.reset()
	_progress.grant_upgrade(Charm.UPGRADE)
	var man: Player = await spawn_on_floor(Vector2(0.0, SPAWN_Y))
	if man != null and not _progress.has_crucifix:
		(man.get_node(CRUCIFIX_NODE) as Crucifix).lose()
	return man


func _follow(man: Player) -> Camera2D:
	var camera: Camera2D = Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	root.add_child(camera)
	camera.global_position = man.global_position
	camera.make_current()
	return camera


func _spawn_dog(x: float) -> Demon:
	var dog: Demon = DOG_SCENE.instantiate() as Demon
	dog.stats = dog.stats.duplicate() as DemonStats
	dog.faces_left = x > 0.0
	dog.position = Vector2(x, SPAWN_Y)
	root.add_child(dog)
	await wait_until(dog.is_on_floor)
	return dog


func _spawn_glutton(x: float) -> Glutton:
	var glutton: Glutton = GLUTTON_SCENE.instantiate() as Glutton
	glutton.attacks = 0
	glutton.faces_left = x > 0.0
	glutton.position = Vector2(x, SPAWN_Y)
	root.add_child(glutton)
	await wait_until(glutton.is_on_floor)
	return glutton
