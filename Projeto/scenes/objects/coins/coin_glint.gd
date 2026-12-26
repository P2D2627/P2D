class_name CoinGlint
extends Node2D

## A coin's glint: a small yellow star that flashes now and then, each coin on its own time. It sits in a canvas layer
## above the mazes' dark, so the gold calls from where he cannot see, but not from a path the cover hides.

const PathCover := preload("res://scenes/others/path_cover/path_cover.gd")
## The halo as rings, outside in: each one's share of Halo Radius and of Halo Alpha, so it fades out as light does.
const HALO_RINGS: Array[Vector2] = [Vector2(1.0, 0.25), Vector2(0.65, 0.55), Vector2(0.35, 1.0)]

## The coin it shines on: at each flash the glint takes its place, as it is in a layer of its own.
@export var coin: Node2D
## Where on the coin, from its centre.
@export var offset: Vector2 = Vector2(9.0, -9.0)
@export_group("Look")
## The star's points, from its centre, and its waist.
@export_range(2.0, 64.0, 1.0, "suffix:px") var star_radius: float = 16.0
@export_range(0.5, 16.0, 0.5, "suffix:px") var star_waist: float = 3.0
## The soft yellow round the star, and how strong at its middle.
@export_range(0.0, 64.0, 1.0, "suffix:px") var halo_radius: float = 12.0
@export_range(0.0, 1.0, 0.05) var halo_alpha: float = 0.9
@export_group("Timing")
## Seconds between flashes, at random between the two.
@export var gap: Vector2 = Vector2(2.0, 3.0)
## Seconds one flash lasts: the star grows and shrinks back.
@export_range(0.05, 2.0, 0.05, "suffix:s") var flash_time: float = 0.45

## The star's yellow and the halo's, the same, from the level's palette: a fire orange halo read pink on the dark red.
var star_color: Color
var halo_color: Color

var _star := PackedVector2Array()
var _until_flash: float = 0.0
var _age: float = 0.0
var _level: Level


func _ready() -> void:
	var palette: LevelPalette = LevelPalette.of(self)
	star_color = palette.pick(&"lightning")
	halo_color = palette.pick(&"lightning", halo_alpha)
	for k: int in 8:
		var reach: float = star_radius if k % 2 == 0 else star_waist
		_star.append(Vector2.UP.rotated(TAU * k / 8.0) * reach)
	# The first wait is from nothing up to a whole gap, so the coins do not flash together.
	_until_flash = randf_range(0.0, gap.y)
	visible = false
	_level = _find_its_level()


func _process(delta: float) -> void:
	if visible:
		_age += delta
		if _age >= flash_time:
			visible = false
			_until_flash = randf_range(gap.x, gap.y)
		else:
			scale = Vector2.ONE * sin(PI * _age / flash_time)
			modulate.a = _how_much_shows()
		return
	_until_flash -= delta
	if _until_flash <= 0.0:
		modulate.a = _how_much_shows()
		if modulate.a == 0.0:
			_until_flash = randf_range(gap.x, gap.y)
			return
		_age = 0.0
		scale = Vector2.ZERO
		if coin != null:
			global_position = coin.global_position + offset
		visible = true


func _draw() -> void:
	for ring: Vector2 in HALO_RINGS:
		draw_circle(Vector2.ZERO, halo_radius * ring.x, Color(halo_color, halo_color.a * ring.y))
	draw_colored_polygon(_star, star_color)


func _find_its_level() -> Level:
	var at: Node = get_parent()
	while at != null and not at is Level:
		at = at.get_parent()
	return at as Level


func _how_much_shows() -> float:
	var cover: PathCover = _level.get_path_cover() if _level != null else null
	return cover.amount_at(coin.global_position) if cover != null and coin != null else 1.0
