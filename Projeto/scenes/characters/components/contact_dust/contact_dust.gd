class_name ContactDust
extends Node2D

const DustStats := preload("res://scenes/characters/components/contact_dust/contact_dust_stats.gd")
const INK_FPS: int = 20
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const SHAPE_PATH: NodePath = ^"CollisionShape2D"
const SOUNDS_PATH: NodePath = ^"PlayerSounds"
const FULL_AMOUNT_META: StringName = &"full_amount"
const PUFF_SHADER: Shader = preload("res://scenes/levels/prototypes/lighting/proto_puff.gdshader")
const PUFF_UNSHADED_SHADER: Shader = preload(
		"res://scenes/levels/prototypes/lighting/proto_puff_unshaded.gdshader")
const QUAD_SIZE: int = 64
const SPECK_SIZE: int = 32
const SPECK_OFFSETS: PackedFloat32Array = [0.0, 0.35, 1.0]
const SPECK_ALPHAS: PackedFloat32Array = [1.0, 0.55, 0.0]
const NOISE_SIZE: int = 128
const NOISE_FREQUENCY: float = 0.025
const NOISE_OCTAVES: int = 4
const ROLL_PAIRS: int = 2
const SIDE_NAMES: PackedStringArray = ["Left", "Right"]
const WALL_JUMP_NAMES: PackedStringArray = ["WallJumpUp", "WallJumpDown"]
const ROLL_OFFSET: float = 8.0
const ROLL_LIFT: float = 0.25
const ROLL_SPREAD: float = 12.0
const LAND_MIN_SPEED_SHARE: float = 0.6
const WALL_JUMP_LEAN: float = 0.35
const WALL_JUMP_SPREAD: float = 15.0
const WALL_JUMP_DOWN_SHARE: float = 0.6
const WALL_STRIP := Vector2(2.0, 16.0)
const SLIDE_DOWN_SHARE: float = 0.3
const SLIDE_LEAN: float = 0.3
const SLIDE_SPREAD: float = 30.0
const WARN_LIFT: float = 0.25
const WARN_SPREAD: float = 20.0
const PUFF_EXPLOSIVENESS: float = 0.85
const PUFF_LIFETIME_RANDOMNESS: float = 0.35
const PUFF_STRIP := Vector2(14.0, 3.0)
const PUFF_DAMPING := Vector2(200.0, 380.0)
const PUFF_TILT: float = 25.0
const DEBRIS_SPREAD: float = 70.0
const DEBRIS_EXPLOSIVENESS: float = 0.95
const DEBRIS_LIFETIME_RANDOMNESS: float = 0.3
const DEBRIS_STRIP := Vector2(14.0, 2.0)
const DEBRIS_ALPHA: float = 0.9
const DEBRIS_FADE_FROM: float = 0.7
const SMOKE_TILT: float = 30.0
const SMOKE_LIFETIME_RANDOMNESS: float = 0.3
const SMOKE_BODY_SHARE: float = 0.6
const SMOKE_SPREAD: float = 30.0
const SMOKE_DAMPING := Vector2(5.0, 10.0)
const GROW_MAX: float = 1.5
const GROW_POINTS: PackedVector2Array = [Vector2(0.0, 0.55), Vector2(0.3, 1.0), Vector2(1.0, 1.35)]
const FADE_OFFSETS: PackedFloat32Array = [0.0, 0.06, 0.5, 1.0]
const FADE_SHARES: PackedFloat32Array = [0.0, 1.0, 0.8, 0.0]


class Roll:
	var sides: Array[CPUParticles2D] = []


class DogDust:
	var dog: Demon
	var shape: CollisionShape2D
	var holder: Node2D
	var warn: CPUParticles2D
	var land: Roll
	var smoke: CPUParticles2D


@export var stats: DustStats
@export var player: Player
@export var characters: Node
@export var ink_style: bool = true

var _player: Player
var _man_shape: CollisionShape2D
var _sounds: PlayerSounds
var _quad: Texture2D
var _speck: Texture2D
var _lit: ShaderMaterial
var _glow: ShaderMaterial
var _smoke_material: ShaderMaterial
var _lands: Array[Roll] = []
var _next_land: int = 0
var _debris: CPUParticles2D
var _jumps: Array[Roll] = []
var _next_jump: int = 0
var _wall_jump: Roll
var _slide: CPUParticles2D
var _dog_dust: Dictionary[int, DogDust] = {}
var _settings: GameSettings
var _fewer: bool = false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if player != null:
		setup(player, find_dogs(characters) if characters != null else [] as Array[Demon])


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		return
	_trail_the_slide()
	_follow_the_dogs()


static func find_dogs(root: Node) -> Array[Demon]:
	var dogs: Array[Demon] = []
	for node: Node in root.find_children("*", "CharacterBody2D", true, false):
		if node is Demon:
			dogs.append(node as Demon)
	return dogs


func setup(man: Player, dogs: Array[Demon]) -> void:
	if _player != null:
		return
	if stats == null:
		stats = DustStats.new()
	_player = man
	_man_shape = man.get_node(SHAPE_PATH) as CollisionShape2D
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	_fewer = _settings != null and _settings.is_reduced_particles_on()
	if _settings != null:
		_settings.option_changed.connect(_fit_the_amounts.unbind(2))
	_sounds = man.get_node_or_null(SOUNDS_PATH) as PlayerSounds
	_quad = _make_quad()
	_speck = _make_speck()
	var noise: NoiseTexture2D = _make_noise()
	_lit = _make_material(PUFF_SHADER, noise, stats.dust_erosion)
	_glow = _make_material(PUFF_UNSHADED_SHADER, noise, stats.dust_erosion)
	_smoke_material = _make_material(PUFF_SHADER, noise, stats.smoke_erosion)
	for pair: int in ROLL_PAIRS:
		_lands.append(_make_roll(self, _sided("Land%d" % pair), stats.land_amount, stats.land_size,
				stats.puff_alpha, _lit))
		_jumps.append(_make_roll(self, _sided("Jump%d" % pair), stats.jump_amount, stats.jump_size,
				stats.puff_alpha, _lit))
	_debris = _make_debris()
	_wall_jump = _make_roll(self, WALL_JUMP_NAMES, stats.wall_jump_amount, stats.jump_size,
			stats.puff_alpha, _lit)
	_slide = _make_puff(self, "Slide", stats.slide_amount, stats.slide_size,
			stats.puff_alpha * stats.slide_alpha_share, _lit)
	_slide.one_shot = false
	_slide.explosiveness = 0.0
	_slide.spread = SLIDE_SPREAD
	_slide.initial_velocity_min = stats.slide_speed.x
	_slide.initial_velocity_max = stats.slide_speed.y
	var wall_puffs: Array[CPUParticles2D] = [_slide]
	wall_puffs.append_array(_wall_jump.sides)
	for wall_puff: CPUParticles2D in wall_puffs:
		wall_puff.emission_rect_extents = WALL_STRIP
	set_ink(ink_style)
	man.jumped.connect(_on_man_jumped.unbind(1))
	man.wall_jumped.connect(_on_man_wall_jumped.unbind(2))
	if _sounds != null:
		_sounds.land_played.connect(_on_man_landed.unbind(1))
	else:
		man.landed.connect(_on_man_landed)
	for dog: Demon in dogs:
		dog.warning_started.connect(_on_dog_warned.bind(dog).unbind(1))
		dog.landed.connect(_on_dog_landed.bind(dog))
		dog.state_changed.connect(_on_dog_state_changed.bind(dog))


func set_ink(on: bool) -> void:
	ink_style = on
	for look: ShaderMaterial in [_lit, _glow, _smoke_material]:
		if look != null:
			look.set_shader_parameter(&"ink_style", on)
	for emitter: CPUParticles2D in _emitters():
		emitter.fixed_fps = INK_FPS if on else 0


func get_dog_holder(dog: Demon) -> Node2D:
	var dust: DogDust = _dog_dust.get(dog.get_instance_id())
	return dust.holder if dust != null else null


func _trail_the_slide() -> void:
	var sliding: bool = _player.is_on_wall_only() and _player.velocity.y > stats.slide_min_speed
	if sliding:
		var normal: Vector2 = _player.get_wall_normal()
		_slide.global_position = _side(_man_shape, -normal.x, SLIDE_DOWN_SHARE)
		_slide.direction = Vector2(normal.x, -SLIDE_LEAN).normalized()
	_slide.emitting = sliding


func _follow_the_dogs() -> void:
	for id: int in _dog_dust:
		var dust: DogDust = _dog_dust[id]
		dust.holder.modulate.a = dust.dog.modulate.a
		if dust.smoke.emitting:
			dust.smoke.global_position = dust.shape.global_position


func _on_man_jumped(late_frames: int) -> void:
	if late_frames > 0:
		return
	var roll: Roll = _jumps[_next_jump]
	_next_jump = (_next_jump + 1) % _jumps.size()
	_roll(roll, _feet(_man_shape), stats.jump_speed)


func _on_man_wall_jumped() -> void:
	var away: float = signf(_player.velocity.x)
	if is_zero_approx(away):
		away = _player.get_wall_normal().x
	var at: Vector2 = _side(_man_shape, -away, WALL_JUMP_DOWN_SHARE)
	_burst(_wall_jump.sides[0], at, Vector2(away * WALL_JUMP_LEAN, -1.0).normalized(), WALL_JUMP_SPREAD,
			stats.wall_jump_speed)
	_burst(_wall_jump.sides[1], at, Vector2(away * WALL_JUMP_LEAN, 1.0).normalized(), WALL_JUMP_SPREAD,
			stats.wall_jump_speed)


func _on_man_landed() -> void:
	var share: float = _sounds.get_last_landing_share() if _sounds != null else 1.0
	var roll: Roll = _lands[_next_land]
	_next_land = (_next_land + 1) % _lands.size()
	var size: float = lerpf(stats.soft_land_size, 1.0, share) / float(QUAD_SIZE)
	for side: CPUParticles2D in roll.sides:
		side.scale_amount_min = stats.land_size.x * size
		side.scale_amount_max = stats.land_size.y * size
	var speed: float = lerpf(stats.land_speed.x, stats.land_speed.y, share)
	_roll(roll, _feet(_man_shape), Vector2(speed * LAND_MIN_SPEED_SHARE, speed))
	if share >= stats.debris_from:
		_burst(_debris, _feet(_man_shape), Vector2.UP, DEBRIS_SPREAD, stats.debris_speed)


func _on_dog_warned(dog: Demon) -> void:
	if not is_instance_valid(_player):
		return
	var back: float = signf(dog.global_position.x - _player.global_position.x)
	if is_zero_approx(back):
		back = 1.0
	var dust: DogDust = _dust_for(dog)
	_burst(dust.warn, _feet(dust.shape), Vector2(back, -WARN_LIFT).normalized(), WARN_SPREAD,
			stats.warn_speed)


func _on_dog_landed(dog: Demon) -> void:
	var dust: DogDust = _dust_for(dog)
	_roll(dust.land, _feet(dust.shape), stats.jump_speed)


func _on_dog_state_changed(_previous: Demon.State, current: Demon.State, dog: Demon) -> void:
	var repelled: bool = current == Demon.State.REPELLED
	if not repelled and not _dog_dust.has(dog.get_instance_id()):
		return
	var dust: DogDust = _dust_for(dog)
	if repelled:
		dust.smoke.global_position = dust.shape.global_position
	dust.smoke.emitting = repelled


func _dust_for(dog: Demon) -> DogDust:
	var id: int = dog.get_instance_id()
	if _dog_dust.has(id):
		return _dog_dust[id]
	var dust := DogDust.new()
	dust.dog = dog
	dust.shape = dog.get_node(SHAPE_PATH) as CollisionShape2D
	dust.holder = Node2D.new()
	dust.holder.name = dog.name
	add_child(dust.holder, true)
	dust.warn = _make_puff(dust.holder, "Warn", stats.warn_amount, stats.jump_size, stats.warn_alpha, _glow)
	dust.land = _make_roll(dust.holder, _sided("Land"), stats.dog_land_amount, stats.jump_size,
			stats.puff_alpha, _lit)
	dust.smoke = _make_smoke(dust.holder, dust.shape)
	for emitter: Node in dust.holder.get_children():
		(emitter as CPUParticles2D).fixed_fps = INK_FPS if ink_style else 0
	_dog_dust[id] = dust
	dog.tree_exiting.connect(_forget_dog.bind(id), CONNECT_ONE_SHOT)
	return dust


func _forget_dog(id: int) -> void:
	var dust: DogDust = _dog_dust.get(id)
	if dust == null:
		return
	dust.holder.queue_free()
	_dog_dust.erase(id)


func _burst(puff: CPUParticles2D, at: Vector2, direction: Vector2, spread: float, speed: Vector2) -> void:
	puff.global_position = at
	puff.direction = direction
	puff.spread = spread
	puff.initial_velocity_min = speed.x
	puff.initial_velocity_max = speed.y
	puff.restart()


func _roll(roll: Roll, at: Vector2, speed: Vector2) -> void:
	for k: int in roll.sides.size():
		var side: float = -1.0 if k == 0 else 1.0
		_burst(roll.sides[k], at + Vector2(side * ROLL_OFFSET, 0.0), Vector2(side, -ROLL_LIFT).normalized(),
				ROLL_SPREAD, speed)


func _sided(prefix: String) -> PackedStringArray:
	var names: PackedStringArray = []
	for side_name: String in SIDE_NAMES:
		names.append(prefix + side_name)
	return names


func _make_roll(parent: Node, names: PackedStringArray, amount: int, size_px: Vector2, alpha: float,
		look: Material) -> Roll:
	var roll := Roll.new()
	for side_name: String in names:
		roll.sides.append(_make_puff(parent, side_name, amount, size_px, alpha, look))
	return roll


func _make_puff(parent: Node, puff_name: String, amount: int, size_px: Vector2, alpha: float,
		look: Material) -> CPUParticles2D:
	var puff := CPUParticles2D.new()
	puff.name = puff_name
	puff.texture = _quad
	puff.material = look
	puff.emitting = false
	puff.one_shot = true
	puff.explosiveness = PUFF_EXPLOSIVENESS
	_give_amount(puff, amount)
	puff.lifetime = stats.puff_lifetime
	puff.lifetime_randomness = PUFF_LIFETIME_RANDOMNESS
	puff.local_coords = false
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	puff.emission_rect_extents = PUFF_STRIP
	puff.gravity = Vector2(0.0, -stats.puff_rise)
	puff.damping_min = PUFF_DAMPING.x
	puff.damping_max = PUFF_DAMPING.y
	puff.angle_min = -PUFF_TILT
	puff.angle_max = PUFF_TILT
	puff.anim_offset_max = 1.0
	puff.scale_amount_min = size_px.x / float(QUAD_SIZE)
	puff.scale_amount_max = size_px.y / float(QUAD_SIZE)
	puff.scale_amount_curve = _grow_curve()
	puff.color_ramp = _fade_ramp(LevelPalette.of(self).pick(stats.puff_color), alpha)
	parent.add_child(puff)
	return puff


func _make_debris() -> CPUParticles2D:
	var debris := CPUParticles2D.new()
	debris.name = "Debris"
	debris.texture = _speck
	debris.emitting = false
	debris.one_shot = true
	debris.explosiveness = DEBRIS_EXPLOSIVENESS
	_give_amount(debris, stats.debris_amount)
	debris.lifetime = stats.debris_lifetime
	debris.lifetime_randomness = DEBRIS_LIFETIME_RANDOMNESS
	debris.local_coords = false
	debris.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	debris.emission_rect_extents = DEBRIS_STRIP
	debris.gravity = Vector2(0.0, stats.debris_fall)
	debris.scale_amount_min = stats.debris_size.x / float(SPECK_SIZE)
	debris.scale_amount_max = stats.debris_size.y / float(SPECK_SIZE)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, DEBRIS_FADE_FROM, 1.0])
	var debris_color: Color = LevelPalette.of(self).pick(stats.debris_color)
	ramp.colors = PackedColorArray([Color(debris_color, DEBRIS_ALPHA), Color(debris_color, DEBRIS_ALPHA),
			Color(debris_color, 0.0)])
	debris.color_ramp = ramp
	add_child(debris)
	return debris


func _make_smoke(parent: Node, shape: CollisionShape2D) -> CPUParticles2D:
	var smoke := CPUParticles2D.new()
	smoke.name = "Smoke"
	smoke.texture = _quad
	smoke.material = _smoke_material
	smoke.angle_min = -SMOKE_TILT
	smoke.angle_max = SMOKE_TILT
	smoke.anim_offset_max = 1.0
	smoke.emitting = false
	_give_amount(smoke, stats.smoke_amount)
	smoke.lifetime = stats.smoke_lifetime
	smoke.lifetime_randomness = SMOKE_LIFETIME_RANDOMNESS
	smoke.local_coords = false
	smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	smoke.emission_rect_extents = _half_size(shape) * SMOKE_BODY_SHARE
	smoke.direction = Vector2.UP
	smoke.spread = SMOKE_SPREAD
	smoke.gravity = Vector2(0.0, -stats.smoke_rise)
	smoke.initial_velocity_min = stats.smoke_speed.x
	smoke.initial_velocity_max = stats.smoke_speed.y
	smoke.damping_min = SMOKE_DAMPING.x
	smoke.damping_max = SMOKE_DAMPING.y
	smoke.scale_amount_min = stats.smoke_size.x / float(QUAD_SIZE)
	smoke.scale_amount_max = stats.smoke_size.y / float(QUAD_SIZE)
	smoke.scale_amount_curve = _grow_curve()
	smoke.color_ramp = _fade_ramp(LevelPalette.of(self).pick(stats.smoke_color), stats.smoke_alpha)
	parent.add_child(smoke)
	return smoke


func _give_amount(emitter: CPUParticles2D, full: int) -> void:
	emitter.set_meta(FULL_AMOUNT_META, full)
	emitter.amount = _settings.particle_amount(full) if _settings != null else full


func _fit_the_amounts() -> void:
	if _settings == null or _settings.is_reduced_particles_on() == _fewer:
		return
	_fewer = not _fewer
	for emitter: CPUParticles2D in _emitters():
		_give_amount(emitter, int(emitter.get_meta(FULL_AMOUNT_META, emitter.amount)))


func _emitters() -> Array[CPUParticles2D]:
	var emitters: Array[CPUParticles2D] = []
	emitters.assign(find_children("*", "CPUParticles2D", true, false))
	return emitters


func _make_quad() -> Texture2D:
	var image := Image.create_empty(QUAD_SIZE, QUAD_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	return ImageTexture.create_from_image(image)


func _make_speck() -> Texture2D:
	var colors := PackedColorArray()
	for alpha: float in SPECK_ALPHAS:
		colors.append(Color(1.0, 1.0, 1.0, alpha))
	var gradient := Gradient.new()
	gradient.offsets = SPECK_OFFSETS
	gradient.colors = colors
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = SPECK_SIZE
	texture.height = SPECK_SIZE
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	return texture


func _make_noise() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = NOISE_FREQUENCY
	noise.fractal_octaves = NOISE_OCTAVES
	var texture := NoiseTexture2D.new()
	texture.width = NOISE_SIZE
	texture.height = NOISE_SIZE
	texture.seamless = true
	texture.noise = noise
	return texture


func _make_material(shader: Shader, noise: Texture2D, erosion: float) -> ShaderMaterial:
	var shader_material := ShaderMaterial.new()
	shader_material.shader = shader
	shader_material.set_shader_parameter(&"noise_texture", noise)
	shader_material.set_shader_parameter(&"erosion", erosion)
	return shader_material


func _grow_curve() -> Curve:
	var curve := Curve.new()
	curve.max_value = GROW_MAX
	for point: Vector2 in GROW_POINTS:
		curve.add_point(point)
	return curve


func _fade_ramp(color: Color, alpha: float) -> Gradient:
	var colors := PackedColorArray()
	for share: float in FADE_SHARES:
		colors.append(Color(color, alpha * share))
	var ramp := Gradient.new()
	ramp.offsets = FADE_OFFSETS
	ramp.colors = colors
	return ramp


func _half_size(shape: CollisionShape2D) -> Vector2:
	if shape.shape is RectangleShape2D:
		return (shape.shape as RectangleShape2D).size * 0.5
	return Vector2.ZERO


func _feet(shape: CollisionShape2D) -> Vector2:
	return shape.global_position + Vector2(0.0, _half_size(shape).y - stats.feet_lift)


func _side(shape: CollisionShape2D, side: float, down_share: float) -> Vector2:
	var half: Vector2 = _half_size(shape)
	return shape.global_position + Vector2(side * half.x, half.y * down_share)
