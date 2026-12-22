class_name StomachLook
extends Node2D

## The demon's stomach seen: a still copy of the meal stays until his mouth shuts on it, then orange shards burst.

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
## The eat frame where his mouth shuts on the meal: the copy goes and the shards fly.
@export_range(0, 5, 1) var mouth_shut_frame: int = 4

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
var _shards: Array[Shard] = []
## The man's sprite, whose eat frames time the swallow.
var _mouth: AnimatedSprite2D
## The still copy of the meal's %Art, or null.
var _meal: Node2D
var _meal_at: Vector2 = Vector2.ZERO
var _swallow_waiting: bool = false
## What the meal left, shown at the swallow.
var _leftovers: Array[Node2D] = []

## Left in the world where the meal was, not carried with the man.
@onready var _shard_layer: Node2D = %Shards


func _ready() -> void:
	assert(stomach != null, "StomachLook: assign the Stomach it shows.")
	assert(shard_material != null, "StomachLook: assign the shards' ShaderMaterial to Shard Material.")
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	_shard_layer.top_level = true
	_shard_layer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var shard_texture: Texture2D = _make_quad(shard_quad)
	for k: int in shard_amount:
		_shards.append(_make_shard(shard_texture))
	stomach.bit.connect(_on_bit)
	_mouth = stomach.player.get_node(^"Sprite") as AnimatedSprite2D
	_mouth.frame_changed.connect(_on_mouth_moved)
	_mouth.animation_changed.connect(_on_mouth_moved)
	set_process(false)


## Only while shards fly.
func _process(delta: float) -> void:
	var shards_out: bool = false
	for shard: Shard in _shards:
		if shard.age >= 0.0:
			_move(shard, delta)
			shards_out = shards_out or shard.age >= 0.0
	if not shards_out:
		set_process(false)


func count_shards_out() -> int:
	return _shards.filter(func(shard: Shard) -> bool: return shard.age >= 0.0).size()


func get_meal_copy() -> Node2D:
	return _meal


## A meal: its look stays, still, where it was eaten until his mouth shuts.
func _on_bit(target: Node2D) -> void:
	_swallow()
	var demon: DemonBase = target as DemonBase
	_meal_at = demon.get_box_center() if demon != null else target.global_position
	_swallow_waiting = true
	var devourable: Devourable = target.get_node_or_null(^"%Devourable") as Devourable
	_leftovers = devourable.leftovers.duplicate() if devourable != null else []
	var art: Node2D = target.get_node_or_null(^"%Art") as Node2D
	if art != null:
		_meal = art.duplicate(0) as Node2D
		_shard_layer.add_child(_meal)
		_shard_layer.move_child(_meal, 0)
		_meal.global_transform = art.global_transform


## Swallows on the mouth-shut frame, or when eat stops short (grabbed, dead).
func _on_mouth_moved() -> void:
	if _swallow_waiting and (_mouth.animation != PlayerAnimation.EAT or _mouth.frame >= mouth_shut_frame):
		_swallow()


## The copy goes, what it left shows and, unless motion is reduced, shards fly.
func _swallow() -> void:
	if not _swallow_waiting:
		return
	_swallow_waiting = false
	if _meal != null:
		_meal.queue_free()
		_meal = null
	for left: Node2D in _leftovers:
		if is_instance_valid(left):
			left.visible = true
			left.process_mode = Node.PROCESS_MODE_INHERIT
	_leftovers.clear()
	if _settings != null and _settings.is_reduce_motion_on():
		return
	_burst(_meal_at)
	set_process(true)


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
