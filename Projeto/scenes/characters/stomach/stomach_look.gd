class_name StomachLook
extends Node2D

## The demon's stomach seen: orange shards burst where it ate, and a vortex on the man's belly that fades with his extra SP.

const SETTINGS_PATH: NodePath = ^"/root/Settings"
## The shard's shrink over its life, as the Charm's shards.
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


@export var stomach: Stomach

@export_group("Vortex")
@export var vortex_size: Vector2 = Vector2(60.0, 52.0)
## Turns per second, inward; still with Reduce motion.
@export_range(0.0, 3.0, 0.05, "suffix:turns/s") var spin_speed: float = 0.5
@export_range(1, 6, 1) var arms: int = 3
## How tightly the arms coil toward the middle.
@export_range(0.0, 20.0, 0.5) var twist: float = 7.0
## Its size at almost no extra SP, as a share of Vortex Size.
@export_range(0.0, 1.0, 0.05) var smallest: float = 0.55
## The vortex's strength left with Flashes at 0, as the Charm's Still Brightness.
@export_range(0.0, 1.0, 0.05) var still_brightness: float = 0.5

@export_group("Shards")
@export var shard_material: ShaderMaterial
@export var shard_color: Color = Color(1.0, 0.54, 0.29)
@export_range(1, 16, 1) var shard_amount: int = 7
@export var shard_quad: Vector2i = Vector2i(16, 64)
@export var shard_length: Vector2 = Vector2(24.0, 44.0)
@export var shard_speed: Vector2 = Vector2(380.0, 620.0)
@export var shard_damping: Vector2 = Vector2(1600.0, 2200.0)
@export_range(0.1, 1.0, 0.05, "suffix:s") var shard_lifetime: float = 0.35
@export_range(0.0, 1.0, 0.05) var shard_life_variety: float = 0.8
@export_range(0.0, 0.5, 0.05) var shard_jitter: float = 0.3
@export_range(1.0, 60.0, 1.0, "suffix:fps") var ink_fps: float = 20.0

var _settings: GameSettings
## The man's, through the Stomach: their extra SP size the vortex, full right after a meal, gone with the last of them.
var _soul_points: SoulPoints
var _vortex_material: ShaderMaterial
var _shards: Array[Shard] = []

@onready var _vortex: Sprite2D = %Vortex
## Left in the world where the meal was, not carried with the man.
@onready var _shard_layer: Node2D = %Shards


func _ready() -> void:
	assert(stomach != null, "StomachLook: assign the Stomach it shows.")
	assert(stomach.player != null, "StomachLook: its Stomach needs the Player, whose extra SP the vortex shows.")
	assert(shard_material != null, "StomachLook: assign the shards' ShaderMaterial to Shard Material.")
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	_vortex_material = _vortex.material as ShaderMaterial
	_vortex.texture = _make_quad(Vector2i(2, 2))
	_vortex.scale = vortex_size / 2.0
	_vortex_material.set_shader_parameter(&"arms", arms)
	_vortex_material.set_shader_parameter(&"twist", twist)
	_vortex_material.set_shader_parameter(&"smallest", smallest)
	_shard_layer.top_level = true
	_shard_layer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var shard_texture: Texture2D = _make_quad(shard_quad)
	for k: int in shard_amount:
		_shards.append(_make_shard(shard_texture))
	stomach.bit.connect(_on_bit)
	_soul_points = stomach.player.soul_points
	_soul_points.extra_changed.connect(_on_extra_changed)
	_on_extra_changed(_soul_points.get_extra(), _soul_points.stats.extra_max)
	set_process(false)


## Only while shards fly: the vortex turns in its shader.
func _process(delta: float) -> void:
	var shards_out: bool = false
	for shard: Shard in _shards:
		if shard.age >= 0.0:
			_move(shard, delta)
			shards_out = shards_out or shard.age >= 0.0
	if not shards_out:
		set_process(false)


func is_vortex_shown() -> bool:
	return _vortex.visible


## The extra SP left as a share, 0 to 1, while it shows; 0 when hidden.
func get_vortex_amount() -> float:
	return _vortex_material.get_shader_parameter(&"amount") if _vortex.visible else 0.0


func get_vortex_spin() -> float:
	return _vortex_material.get_shader_parameter(&"spin")


func count_shards_out() -> int:
	return _shards.filter(func(shard: Shard) -> bool: return shard.age >= 0.0).size()


## A meal: the vortex takes the options as they are now, and shards fly unless motion is reduced.
func _on_bit(target: Node2D) -> void:
	var calm: bool = _settings != null and _settings.is_reduce_motion_on()
	var flashes: float = _settings.get_flashes() if _settings != null else 1.0
	_vortex_material.set_shader_parameter(&"spin", 0.0 if calm else spin_speed)
	_vortex_material.set_shader_parameter(&"brightness", lerpf(still_brightness, 1.0, flashes))
	if calm:
		return
	var demon: DemonBase = target as DemonBase
	_burst(demon.get_box_center() if demon != null else target.global_position)
	set_process(true)


## Fades with the extra SP, as they wear off or a hit takes them first.
func _on_extra_changed(current: float, maximum: float) -> void:
	var share: float = current / maximum if maximum > 0.0 else 0.0
	_vortex.visible = share > 0.0
	_vortex_material.set_shader_parameter(&"amount", share)


func _burst(at: Vector2) -> void:
	for k: int in _shards.size():
		var slot: float = float(k) + randf_range(-shard_jitter, shard_jitter)
		var shard: Shard = _shards[k]
		shard.origin = at
		shard.direction = Vector2.UP.rotated(TAU * slot / _shards.size())
		shard.speed = randf_range(shard_speed.x, shard_speed.y)
		shard.damping = randf_range(shard_damping.x, shard_damping.y)
		shard.size = randf_range(shard_length.x, shard_length.y) / float(shard_quad.y)
		shard.lifetime = shard_lifetime * randf_range(shard_life_variety, 1.0)
		shard.age = 0.0
		shard.sprite.modulate = shard_color
		shard.sprite.set_instance_shader_parameter(&"seed", randf())
		shard.sprite.visible = true
		_move(shard, 0.0)


## Flies out, slowing down, and wears away at Ink Fps, as the Charm's shards do.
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
