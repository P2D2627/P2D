extends Node2D

const SETTINGS_PATH: NodePath = ^"/root/Settings"
const RING_QUAD: Vector2i = Vector2i(2, 2)
const MIN_LIGHT_SCALE: float = 0.01
const WARM_UP_RADIUS: float = 100000.0
const WARM_UP_LIFE_SHARE: float = 2.0
const WARM_UP_DISSOLVE: float = 2.0
const SHRINK_FROM: float = 0.25
const SHRINK_MIDDLE: float = 0.85
const SHRINK_END: float = 0.35


class Shard:
	var sprite: Sprite2D
	var origin: Vector2 = Vector2.ZERO
	var direction: Vector2 = Vector2.UP
	var speed: float = 0.0
	var damping: float = 0.0
	var size: float = 1.0
	var lifetime: float = 1.0
	var age: float = -1.0


@export_group("Colors")
@export var core_color: Color = Color(0.96, 0.86, 1.0)
@export var halo_color: Color = Color(0.62, 0.42, 1.0)
@export var ink_color: Color = Color(0.35, 0.08, 0.25)
@export_range(0.0, 1.0, 0.05) var still_brightness: float = 0.85

@export_group("Ring")
@export_range(4.0, 96.0, 1.0, "suffix:px") var ring_width: float = 28.0
@export_range(0.0, 0.5, 0.01) var ink_width: float = 0.12
@export_range(0.0, 1.0, 0.05) var core_from: float = 0.35
@export_range(1, 24, 1) var noise_repeat: int = 6
@export_range(0.0, 2.0, 0.05) var noise_depth: float = 0.25
@export_range(1.15, 3.0, 0.05) var erosion: float = 1.2
@export_range(0.0, 1.0, 0.05, "suffix:s") var hold_time: float = 0.1
@export_range(0.05, 1.0, 0.05, "suffix:s") var dissolve_time: float = 0.25

@export_group("Warp")
@export_range(0.0, 64.0, 1.0, "suffix:px") var warp_strength: float = 14.0
@export_range(8.0, 200.0, 1.0, "suffix:px") var warp_band: float = 60.0
@export_range(0.0, 16.0, 0.5, "suffix:px") var color_split: float = 3.0

@export_group("Light")
@export_range(0.0, 4.0, 0.05) var light_energy: float = 1.0
@export_range(0.25, 2.0, 0.05) var light_reach: float = 1.0

@export_group("Shards")
@export var shard_material: ShaderMaterial
@export_range(1, 16, 1) var shard_amount: int = 9
@export var shard_quad: Vector2i = Vector2i(16, 64)
@export var shard_length: Vector2 = Vector2(36.0, 64.0)
@export var shard_speed: Vector2 = Vector2(520.0, 820.0)
@export var shard_damping: Vector2 = Vector2(2200.0, 2800.0)
@export_range(0.1, 1.0, 0.05, "suffix:s") var shard_lifetime: float = 0.4
@export_range(0.0, 1.0, 0.05) var shard_life_variety: float = 0.8
@export_range(0.0, 0.5, 0.05) var shard_jitter: float = 0.3
@export_range(1.0, 60.0, 1.0, "suffix:fps") var ink_fps: float = 20.0

var _settings: GameSettings
var _ring_material: ShaderMaterial
var _shards: Array[Shard] = []
var _light_half_size: float = 1.0
var _after_spread: float = 0.0
var _flashes: float = 1.0
var _brightness: float = 1.0
var _warming: bool = false

@onready var _ring: Sprite2D = %Ring
@onready var _light: PointLight2D = %Light
@onready var _shard_layer: Node2D = %Shards
@onready var _look_warm_up: Node2D = %LookWarmUp


func _ready() -> void:
	_ring_material = _ring.material as ShaderMaterial
	assert(_ring_material != null, "CharmWave: give Ring a ShaderMaterial with charm_wave.gdshader.")
	assert(shard_material != null, "CharmWave: assign the shards' ShaderMaterial to Shard Material.")
	assert(shard_amount > 0, "CharmWave: Shard Amount must be at least 1, for the first shard warms up the shards' shader.")
	assert(_light.texture != null, "CharmWave: give Light a texture.")
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	_ring.texture = _make_quad(RING_QUAD)
	_look_warm_up.scale = Vector2(WARM_UP_RADIUS, WARM_UP_RADIUS)
	for warm_up: Node in _look_warm_up.get_children():
		var sprite: Sprite2D = warm_up as Sprite2D
		sprite.texture = _ring.texture
		(sprite.material as ShaderMaterial).set_shader_parameter(&"dissolve", WARM_UP_DISSOLVE)
	_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_shard_layer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_look_warm_up.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_light_half_size = _light.texture.get_width() * 0.5
	var shard_texture: Texture2D = _make_quad(shard_quad)
	for k: int in shard_amount:
		_shards.append(_make_shard(shard_texture))
	_hide()
	_warm_up()


func start(radius: float, max_radius: float) -> void:
	_warming = false
	var calm: bool = _settings != null and _settings.is_reduce_motion_on()
	_flashes = _settings.get_flashes() if _settings != null else 1.0
	_brightness = lerpf(still_brightness, 1.0, _flashes)
	_after_spread = 0.0
	_apply_look(max_radius, calm)
	_light.color = halo_color
	_light.enabled = true
	_ring.visible = true
	_hide_shards()
	if not calm:
		_burst()
	_show(radius, 0.0)


func update(delta: float, radius: float, spreading: bool) -> bool:
	if not spreading:
		_after_spread += delta
	var dissolve: float = clampf((_after_spread - hold_time) / dissolve_time, 0.0, 1.0)
	var shards_out: bool = false
	for shard: Shard in _shards:
		if shard.age >= 0.0:
			_move(shard, delta)
			shards_out = shards_out or shard.age >= 0.0
	if dissolve >= 1.0 and not shards_out:
		_hide()
		return false
	_show(radius, dissolve)
	return true


func _warm_up() -> void:
	_warming = true
	_apply_look(0.0, false)
	_ring_material.set_shader_parameter(&"radius_px", WARM_UP_RADIUS)
	_ring.visible = true
	_look_warm_up.visible = true
	_light.energy = 0.0
	_light.enabled = true
	var shard: Shard = _shards[0] if not _shards.is_empty() else null
	if shard != null:
		shard.sprite.global_position = global_position
		shard.sprite.set_instance_shader_parameter(&"life_share", WARM_UP_LIFE_SHARE)
		shard.sprite.visible = true
	get_tree().process_frame.connect(_end_warm_up_once_drawn, CONNECT_ONE_SHOT)


func _end_warm_up_once_drawn() -> void:
	RenderingServer.frame_post_draw.connect(_end_warm_up, CONNECT_ONE_SHOT)


func _end_warm_up() -> void:
	if _warming:
		_warming = false
		_hide()


func _apply_look(max_radius: float, calm: bool) -> void:
	var half_size: float = max_radius + maxf(warp_band, ring_width * 0.5)
	_ring.scale = Vector2(half_size * 2.0 / RING_QUAD.x, half_size * 2.0 / RING_QUAD.y)
	_ring_material.set_shader_parameter(&"half_size_px", half_size)
	_ring_material.set_shader_parameter(&"core_color", core_color)
	_ring_material.set_shader_parameter(&"halo_color", halo_color)
	_ring_material.set_shader_parameter(&"ink_color", ink_color)
	_ring_material.set_shader_parameter(&"ring_px", ring_width)
	_ring_material.set_shader_parameter(&"ink_width", ink_width)
	_ring_material.set_shader_parameter(&"core_from", core_from)
	_ring_material.set_shader_parameter(&"noise_repeat", float(noise_repeat))
	_ring_material.set_shader_parameter(&"noise_depth", noise_depth)
	_ring_material.set_shader_parameter(&"noise_seed", randf())
	_ring_material.set_shader_parameter(&"erosion", erosion)
	_ring_material.set_shader_parameter(&"brightness", _brightness)
	_ring_material.set_shader_parameter(&"warp_px", 0.0 if calm else warp_strength)
	_ring_material.set_shader_parameter(&"warp_band_px", warp_band)
	_ring_material.set_shader_parameter(&"split_px", 0.0 if calm else color_split)
	shard_material.set_shader_parameter(&"ink_color", halo_color)


func _show(radius: float, dissolve: float) -> void:
	_ring_material.set_shader_parameter(&"radius_px", radius)
	_ring_material.set_shader_parameter(&"dissolve", dissolve)
	_light.texture_scale = maxf(radius * light_reach / _light_half_size, MIN_LIGHT_SCALE)
	_light.energy = light_energy * _flashes * (1.0 - dissolve)


func _hide() -> void:
	_ring.visible = false
	_look_warm_up.visible = false
	_light.enabled = false
	_hide_shards()


func _hide_shards() -> void:
	for shard: Shard in _shards:
		shard.age = -1.0
		shard.sprite.visible = false


func _burst() -> void:
	var tint: Color = Color(core_color.r * _brightness, core_color.g * _brightness,
			core_color.b * _brightness)
	for k: int in _shards.size():
		var slot: float = float(k) + randf_range(-shard_jitter, shard_jitter)
		var shard: Shard = _shards[k]
		shard.origin = global_position
		shard.direction = Vector2.UP.rotated(TAU * slot / _shards.size())
		shard.speed = randf_range(shard_speed.x, shard_speed.y)
		shard.damping = randf_range(shard_damping.x, shard_damping.y)
		shard.size = randf_range(shard_length.x, shard_length.y) / float(shard_quad.y)
		shard.lifetime = shard_lifetime * randf_range(shard_life_variety, 1.0)
		shard.age = 0.0
		shard.sprite.modulate = tint
		shard.sprite.set_instance_shader_parameter(&"seed", randf())
		shard.sprite.visible = true
		_move(shard, 0.0)


func _move(shard: Shard, delta: float) -> void:
	shard.age += delta
	if shard.age >= shard.lifetime:
		shard.age = -1.0
		shard.sprite.visible = false
		return
	var t: float = floorf(shard.age * ink_fps) / ink_fps
	var travel_time: float = minf(t, shard.speed / shard.damping) if shard.damping > 0.0 else t
	var travel: float = shard.speed * travel_time - 0.5 * shard.damping * travel_time * travel_time
	shard.sprite.global_position = shard.origin + shard.direction * travel
	shard.sprite.rotation = shard.direction.angle() - PI * 0.5
	var share: float = t / shard.lifetime
	var shrink: float = (lerpf(1.0, SHRINK_MIDDLE, share / SHRINK_FROM) if share < SHRINK_FROM
			else lerpf(SHRINK_MIDDLE, SHRINK_END, (share - SHRINK_FROM) / (1.0 - SHRINK_FROM)))
	shard.sprite.scale = Vector2(shard.size, shard.size * shrink)
	shard.sprite.set_instance_shader_parameter(&"life_share", share)


func _make_shard(texture: Texture2D) -> Shard:
	var shard: Shard = Shard.new()
	shard.sprite = Sprite2D.new()
	shard.sprite.texture = texture
	shard.sprite.material = shard_material
	shard.sprite.visible = false
	_shard_layer.add_child(shard.sprite)
	return shard


func _make_quad(size: Vector2i) -> Texture2D:
	var image: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	return ImageTexture.create_from_image(image)
