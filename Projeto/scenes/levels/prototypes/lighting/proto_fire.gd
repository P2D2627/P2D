@tool
extends Node2D
## One of the level's fires, a node of the lit scene (level_fire.tscn): the rig lights and plays it.

## The flames to choose from: sheet, frames, seconds a frame, full scale, and each frame's brightness.
const KINDS: Array[Dictionary] = [
	{"path": "res://assets/sprites/fire/fire_bonfire_sheet.png", "frames": 17, "frame_time": 0.11,
	"scale": 0.45, "curve": [0.985, 0.923, 1.003, 1.046, 1.060, 1.318, 1.127, 1.059, 0.922, 1.004,
	0.823, 0.777, 1.057, 1.038, 0.872, 0.993, 0.993]},
	{"path": "res://assets/sprites/fire/fire_low_sheet.png", "frames": 9, "frame_time": 0.13,
	"scale": 0.4, "curve": [0.939, 0.698, 0.580, 0.783, 1.027, 1.214, 1.170, 1.325, 1.264]},
	{"path": "res://assets/sprites/fire/fire_leaning_sheet.png", "frames": 12, "frame_time": 0.12,
	"scale": 0.5, "curve": [1.058, 1.109, 1.177, 1.384, 0.818, 0.853, 0.922, 1.008, 0.919, 1.047,
	0.830, 0.874]},
	{"path": "res://assets/sprites/fire/fire_creeping_sheet.png", "frames": 16, "frame_time": 0.09,
	"scale": 0.45, "curve": [0.595, 0.667, 0.660, 0.774, 1.090, 1.254, 1.087, 1.285, 1.172, 1.250,
	1.606, 1.295, 1.213, 0.770, 0.658, 0.624]},
]
const RAMP_SHADER: Shader = preload("res://scenes/levels/prototypes/lighting/proto_fire_ramp.gdshader")
## The fire's ramp, by brightness: a deep wine near the cave's darkest colour, a deep magenta.
const RAMP_OFFSETS: PackedFloat32Array = [0.0, 0.35, 0.65, 0.9, 1.0]
## The luminance that takes the ramp's light end, read as the shader reads it (Rec.
const RAMP_BRIGHTEST: float = 0.43
## Its colours, by name in the level's palette (LevelPalette).
const RAMP_NAMES: Array[StringName] = [&"wine", &"deep", &"fire", &"peach", &"white"]
## With its own look, each fire plays this share faster or slower, at random.
const SPEED_SPREAD: float = 0.1
## How much of each frame's brightness change reaches the halo and the lights.
const FLICKER_SHARE: float = 0.35
## The halo's height, in flame heights.
const HALO_SIZE: float = 4.5
const HALO_STRENGTH: float = 0.32
## The box the man's sight looks at: the flame's body, this share of the drawn cell's width and.
const LOOK_WIDTH_SHARE: float = 0.5
const LOOK_HEIGHT_SHARE: float = 0.8
## Off: played on 16/11, the sparks and embers looked wrong on these fires; the code is kept.
const PARTICLES_ON: bool = false
## Sparks: few, fast, short-lived streaks that point where they fly and curl at random.
const SPARK_AMOUNT: int = 8
const SPARK_LIFETIME: float = 0.7
## Embers: fewer, slow, round and soft; they sway and shrink until they go out.
const EMBER_AMOUNT: int = 4
const EMBER_LIFETIME: float = 2.0
## Colours over a particle's life, never white, by name in the palette: a peach core, the fire's, its deep one.
const SPARK_CORE: StringName = &"peach"
const SPARK_DEEP: StringName = &"deep"

## Shared by every fire: a soft streak for the sparks and a soft dot for the embers.
static var _streak: GradientTexture2D
static var _dot: GradientTexture2D

## Which flame it is.
@export_enum("Bonfire", "Low", "Leaning", "Creeping") var kind: int = 0:
	set(value):
		kind = value
		_show_flame()
## Its size, of the drawing's full one.
@export_range(0.05, 1.0, 0.001) var share: float = 0.3:
	set(value):
		share = value
		_show_flame()

## How bright the flame is now, 1 on average: the rig reads it.
var flicker: float = 1.0

var _curve: PackedFloat32Array
var _frames: int = 1
## Seconds each drawn frame shows: its GIF's own.
var _frame_time: float = 0.1
var _time: float = 0.0
var _speed: float = 1.0
var _rate: float = 1.0
var _plain: Material
var _flame: Sprite2D
var _halo: Sprite2D
## Its big light, a child of the fire; null for a small fire, which the fire field lights.
var _light: FireLight
var _halo_color: Color
var _flame_size := Vector2.ZERO
var _particles: Node2D


func _ready() -> void:
	_show_flame()
	set_process(false)


func setup(color: Color, unshaded: Material, additive: Material, halo_texture: Texture2D,
		particle_parent: Node2D) -> void:
	var look: Dictionary = KINDS[kind]
	_curve = PackedFloat32Array(look["curve"])
	_frames = int(look["frames"])
	_frame_time = float(look["frame_time"])
	var frames: int = _frames
	var frame_time: float = _frame_time
	var flame_scale: float = float(look["scale"]) * share
	_flame = %Flame
	var sheet: Texture2D = _flame.texture
	for child: Node in get_children():
		if child is FireLight:
			_light = child as FireLight
	_time = randf() * frame_time * float(frames)
	_speed = randf_range(1.0 - SPEED_SPREAD, 1.0 + SPEED_SPREAD)
	_plain = unshaded
	_halo_color = color
	var cell_height: float = float(sheet.get_height())
	var flame_height: float = cell_height * flame_scale
	_halo = Sprite2D.new()
	_halo.texture = halo_texture
	_halo.material = additive
	_halo.scale = Vector2.ONE * (flame_height * HALO_SIZE / float(halo_texture.get_height()))
	_halo.position = Vector2(0.0, -flame_height * 0.45)
	add_child(_halo)
	move_child(_halo, 0)
	_flame.material = unshaded
	_flame_size = Vector2(float(sheet.get_width()) / float(frames) * flame_scale, flame_height)
	set_process(true)
	if not PARTICLES_ON:
		return
	if _streak == null:
		_streak = _make_soft_texture(Vector2i(8, 32))
		_dot = _make_soft_texture(Vector2i(32, 32))
	_particles = Node2D.new()
	particle_parent.add_child(_particles)
	_particles.global_position = global_position
	_particles.add_child(_make_sparks(flame_height, _flame_size.x, color, additive))
	_particles.add_child(_make_embers(flame_height, _flame_size.x, color, additive))


## The flame Kind and Share give, in the editor too.
func _show_flame() -> void:
	if not is_node_ready() and not is_inside_tree():
		return
	var look: Dictionary = KINDS[kind]
	var flame: Sprite2D = %Flame
	flame.texture = load(String(look["path"])) as Texture2D
	flame.hframes = int(look["frames"])
	flame.scale = Vector2.ONE * float(look["scale"]) * share
	flame.offset = Vector2(0.0, -float(flame.texture.get_height()) * 0.5)


## Drawn only while the man sees it, as the dogs are (#253).
func hide_when_unseen() -> void:
	var size := Vector2(_flame_size.x * LOOK_WIDTH_SHARE, _flame_size.y * LOOK_HEIGHT_SHARE)
	var shape := RectangleShape2D.new()
	shape.size = size
	var look_box := CollisionShape2D.new()
	look_box.shape = shape
	look_box.position = Vector2(0.0, -size.y * 0.5)
	add_child(look_box)
	var reveal := SightReveal.new()
	reveal.target = self
	reveal.look_box = look_box
	add_child(reveal)


func is_lit() -> bool:
	return _light != null


func process_only_near_screen(margin: float, wakers: Node2D) -> void:
	var reach: float = margin
	if _light != null:
		reach += _light.get_radius()
	var enabler := VisibleOnScreenEnabler2D.new()
	enabler.rect = Rect2(-_flame_size.x * 0.5, -_flame_size.y, _flame_size.x, _flame_size.y).grow(reach)
	enabler.enable_node_path = NodePath("../" + String(wakers.get_path_to(self)))
	wakers.add_child(enabler)
	enabler.global_transform = global_transform


func set_lights_enabled(on: bool) -> void:
	if _light != null:
		_light.set_on(on)


## The material every fire shares for its own look: proto_fire_ramp.gdshader with the fire's ramp.
static func make_ramp_material(palette: LevelPalette) -> ShaderMaterial:
	var gradient := Gradient.new()
	gradient.offsets = RAMP_OFFSETS
	gradient.colors = ramp_colors(palette)
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	var ramp_material := ShaderMaterial.new()
	ramp_material.shader = RAMP_SHADER
	ramp_material.set_shader_parameter(&"ramp", texture)
	ramp_material.set_shader_parameter(&"brightest", RAMP_BRIGHTEST)
	return ramp_material


## The fire's ramp in palette's colours, dark to light.
static func ramp_colors(palette: LevelPalette) -> PackedColorArray:
	var colors := PackedColorArray()
	for name: StringName in RAMP_NAMES:
		colors.append(palette.pick(name))
	return colors


## On: the flame through Ramp, at this fire's own speed.
func set_look(ramp: Material, on: bool) -> void:
	_flame.material = ramp if on else _plain
	_rate = _speed if on else 1.0


## The drawn flame, in the world: for the measure of what feeds the glow.
func get_flame_rect() -> Rect2:
	return Rect2(global_position - Vector2(_flame_size.x * 0.5, _flame_size.y), _flame_size)


func _process(delta: float) -> void:
	_time += delta * _rate
	if _particles != null:
		_particles.modulate.a = modulate.a
	if modulate.a <= 0.0 and _light == null:
		return
	var step: float = fposmod(_time / _frame_time, float(_frames))
	var index: int = int(step)
	_flame.frame = index
	var brightness: float = lerpf(_curve[index], _curve[(index + 1) % _frames], step - float(index))
	flicker = 1.0 + FLICKER_SHARE * (brightness - 1.0)
	_halo.modulate = Color(_halo_color, HALO_STRENGTH * flicker)
	if _light != null:
		_light.set_flicker(flicker)


## The streak's long side follows the velocity (Align Y), so each spark points where it flies.
func _make_sparks(flame_height: float, flame_width: float, color: Color, additive: Material) -> CPUParticles2D:
	var sparks := _make_emitter(_streak, SPARK_AMOUNT, SPARK_LIFETIME, additive)
	sparks.randomness = 0.7
	sparks.position = Vector2(0.0, -flame_height * 0.6)
	sparks.emission_rect_extents = Vector2(flame_width * 0.15, 6.0)
	sparks.spread = 25.0
	sparks.gravity = Vector2(0.0, -40.0)
	sparks.initial_velocity_min = 110.0
	sparks.initial_velocity_max = 220.0
	sparks.damping_min = 60.0
	sparks.damping_max = 120.0
	sparks.tangential_accel_min = -90.0
	sparks.tangential_accel_max = 90.0
	sparks.particle_flag_align_y = true
	sparks.scale_amount_min = 0.22
	sparks.scale_amount_max = 0.38
	sparks.scale_amount_curve = _life_curve(0.1, 0.1)
	sparks.color_ramp = _fire_ramp(color, PackedFloat32Array([1.0, 1.0, 0.7, 0.0]))
	return sparks


func _make_embers(flame_height: float, flame_width: float, color: Color, additive: Material) -> CPUParticles2D:
	var embers := _make_emitter(_dot, EMBER_AMOUNT, EMBER_LIFETIME, additive)
	embers.randomness = 0.8
	embers.position = Vector2(0.0, -flame_height * 0.5)
	embers.emission_rect_extents = Vector2(flame_width * 0.25, 8.0)
	embers.spread = 35.0
	embers.gravity = Vector2(0.0, -14.0)
	embers.initial_velocity_min = 18.0
	embers.initial_velocity_max = 45.0
	embers.damping_min = 4.0
	embers.damping_max = 10.0
	embers.tangential_accel_min = -30.0
	embers.tangential_accel_max = 30.0
	embers.scale_amount_min = 0.12
	embers.scale_amount_max = 0.22
	embers.scale_amount_curve = _life_curve(0.15, 0.6)
	embers.color_ramp = _fire_ramp(color, PackedFloat32Array([0.9, 0.85, 0.6, 0.0]))
	return embers


func _make_emitter(texture: Texture2D, amount: int, lifetime: float, additive: Material) -> CPUParticles2D:
	var emitter := CPUParticles2D.new()
	emitter.texture = texture
	emitter.material = additive
	emitter.amount = amount
	emitter.lifetime = lifetime
	emitter.lifetime_randomness = 0.5
	emitter.local_coords = false
	emitter.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emitter.direction = Vector2.UP
	return emitter


## Size over life: from 40 % it grows to full by Full At, holds until Hold Until.
func _life_curve(full_at: float, hold_until: float) -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.4))
	curve.add_point(Vector2(full_at, 1.0))
	if hold_until > full_at:
		curve.add_point(Vector2(hold_until, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	return curve


func _fire_ramp(color: Color, alphas: PackedFloat32Array) -> Gradient:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.65, 1.0])
	var palette: LevelPalette = LevelPalette.of(self)
	ramp.colors = PackedColorArray([palette.pick(SPARK_CORE, alphas[0]), Color(color, alphas[1]),
			palette.pick(SPARK_DEEP, alphas[2]), palette.pick(SPARK_DEEP, alphas[3])])
	return ramp


## A white radial falloff; on a texture that is not square it is an ellipse, which makes the streak.
static func _make_soft_texture(size: Vector2i) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	gradient.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.5),
			Color(1.0, 1.0, 1.0, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = size.x
	texture.height = size.y
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	return texture
