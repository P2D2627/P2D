class_name LevelPalette
extends Resource

## A level's colours, all read from its colour ramp: each one a point on the ramp, mixed toward a grey.
## The points are level 1's, measured on lust_ramp.jpg; another level changes only the ramp, and so every colour.

## Without a Level that names one: level 1's.
const DEFAULT_PATH: String = "res://scenes/levels/palette/lust_palette.tres"

## The ramp, light on the left and black on the right, as color_ramp.gdshader reads it.
@export var ramp: Texture2D
## On for a ramp painted the other way, black on the left.
@export var reverse: bool = false

## Each colour: x where on the ramp (0 its light end, 1 its dark one), y the grey it is mixed toward (0 black,
## 1 white) and z how much.
@export_group("Backdrop")
## The one colour behind the cave, and the air the far rocks fade into.
@export var background_at: Vector3 = Vector3(0.966, 0.5, 0.07)
@export var background_override: Color = Color.TRANSPARENT
## The scenery's dark ink lines.
@export var outline_at: Vector3 = Vector3(0.966, 1.0, 0.02)
## The near rocks' haze (proto_foreground.gd).
@export var haze_at: Vector3 = Vector3(0.944, 0.5, 0.25)
## The tint of the backdrop's depth (proto_depth.gd).
@export var depth_at: Vector3 = Vector3(0.894, 1.0, 0.44)
@export_group("Fire")
## The fire's ramp, dark to light: its wine, its deep colour and the flame's own; peach and white stay warm.
@export var wine_at: Vector3 = Vector3(0.822, 0.0, 0.38)
@export var deep_at: Vector3 = Vector3(0.738, 0.5, 0.14)
@export var fire_at: Vector3 = Vector3(0.306, 1.0, 0.34)
## The fire's hottest colours, warm in every level: not from the ramp.
@export var peach: Color = Color(1.0, 0.84, 0.76)
@export var white: Color = Color(1.0, 0.97, 0.92)
## The fires in the backdrop, drawn under this tint.
@export var background_fire_at: Vector3 = Vector3(0.814, 1.0, 0.75)
@export var lightning_at: Vector3 = Vector3(0.306, 1.0, 0.44)
## The fill light round the man, on the scenery near him.
@export var fill_at: Vector3 = Vector3(0.522, 1.0, 0.65)
@export_group("Air and dust")
## The motes in the air round the man.
@export var dust_at: Vector3 = Vector3(0.206, 1.0, 0.85)
## The dust a landing or a step raises (contact_dust.gd): the puff, its bits and the smoke.
@export var puff_at: Vector3 = Vector3(0.904, 1.0, 0.57)
@export var debris_at: Vector3 = Vector3(0.814, 0.5, 0.76)
@export var smoke_at: Vector3 = Vector3(0.842, 0.5, 0.31)

static var _default: LevelPalette

## The ramp's pixels, read once.
var _image: Image


## The palette of the level node is in: its Level's, or level 1's.
static func of(node: Node) -> LevelPalette:
	var at: Node = node
	while at != null:
		if at is Level and (at as Level).palette != null:
			return (at as Level).palette
		at = at.get_parent()
	return lust()


## Level 1's palette.
static func lust() -> LevelPalette:
	if _default == null:
		_default = load(DEFAULT_PATH) as LevelPalette
	return _default


## The colour called name (background, fire...), with alpha.
func pick(name: StringName, alpha: float = 1.0) -> Color:
	var fixed: Variant = get(name)
	if fixed is Color:
		return Color(fixed as Color, alpha)
	var override: Variant = get(StringName(String(name) + "_override"))
	if override is Color and (override as Color).a > 0.0:
		return Color(override as Color, alpha)
	var point: Variant = get(StringName(String(name) + "_at"))
	assert(point is Vector3, "LevelPalette: no colour called %s." % name)
	var at: Vector3 = point as Vector3
	return Color(color_at(at.x).lerp(Color(at.y, at.y, at.y), at.z), alpha)


## The ramp's colour at along, 0 its light end and 1 its dark one.
func color_at(along: float) -> Color:
	if _image == null:
		_image = ramp.get_image()
		if _image.is_compressed():
			_image.decompress()
	var t: float = clampf(1.0 - along if reverse else along, 0.0, 1.0)
	return _image.get_pixel(roundi(t * (_image.get_width() - 1)), _image.get_height() >> 1)


## A gradient of the colours called names, at offsets, each with its alpha.
func gradient(names: Array[StringName], offsets: PackedFloat32Array, alphas: PackedFloat32Array) -> Gradient:
	assert(names.size() == offsets.size() and names.size() == alphas.size(),
			"LevelPalette: one offset and one alpha for each colour.")
	var colors := PackedColorArray()
	for k: int in names.size():
		colors.append(pick(names[k], alphas[k]))
	var made := Gradient.new()
	made.offsets = offsets
	made.colors = colors
	return made
