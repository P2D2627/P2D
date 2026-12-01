class_name VomitPuddle
extends SpDrainArea

## What the glutton's spit leaves where it falls (S3.28): a puddle that takes Puddle SP Per Second
## from the man in it for Puddle Time, the last Puddle Fade Time of it fading out, and is then gone.
## On a floor it spreads both ways from where the spit fell, half its Width each way, but no further
## than the floor goes nor into a wall, so it never hangs in the air at a ledge's edge: what is left
## past the edge spills off it, as a thick drop that falls (VomitSpit's spill) and makes a puddle as
## wide as what was left where it lands, as water from a balloon burst by a corner. On a wall it
## clings to it, spreading up and down the same way, no further than the wall goes nor into a floor
## or a ceiling, and spills nothing. It finds how far the surface goes as it comes in, with a few rays
## on SURFACE_LAYERS, once. Its origin is where the spit hit, and Normal says which way the surface
## there faces. Its Stats, the glutton's, Normal and Width are set before it goes in the tree; only
## its own physics frames count, so the pause never shortens it.

## How far off its surface, in px, the puddle reaches: the man's feet, which stand a fraction of a
## px over a floor, are well inside.
const HEIGHT: float = 12.0
## How far apart, in px, the puddle looks for its surface as it spreads: a sixth of a tile.
const PROBE_STEP: float = 4.0
## How far off and into its surface, in px, each look for it goes.
const PROBE_DEPTH: float = 4.0
## The least width, in px, of what is left past an edge for it to spill: less is too little to see.
const MIN_SPILL: float = 8.0
## The physics layers a puddle spreads on and is stopped by, by their names in the README: the
## world and one-way platforms.
const SURFACE_LAYERS: Array[String] = ["world", "one_way_platform"]
## How many physics layers have a name to look through.
const PHYSICS_LAYERS: int = 32
## The spit's scene, whose spill falls off an edge; loaded when it spills, since the spit's scene
## preloads this one.
const SPIT_SCENE_PATH: String = "res://scenes/characters/demon/glutton/vomit_spit.tscn"

var stats: GluttonStats
## Which way the surface the spit hit faces: up for a floor, left or right for a wall.
var normal: Vector2 = Vector2.UP
## How wide, in px, the puddle would be on a surface long enough: Puddle Width for a spit's, what
## was left past an edge for a spill's. At 0 or under, Puddle Width.
var width: float = 0.0

## Physics frames the puddle has lasted.
var _frames: int = 0
## Where it lies, in its own space.
var _rect: Rect2 = Rect2()
## The bits of SURFACE_LAYERS, found as it comes in.
var _surfaces: int = 0

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _drawing: Polygon2D = $Drawing


func _ready() -> void:
	super()
	assert(stats != null, "VomitPuddle: set its Stats before it goes in the tree.")
	sp_per_second = stats.puddle_sp_per_second
	_surfaces = bits_of(SURFACE_LAYERS)
	if width <= 0.0:
		width = stats.puddle_width
	_rect = _floor_rect() if is_on_a_floor() else _wall_rect()
	(_shape.shape as RectangleShape2D).size = _rect.size
	_shape.position = _rect.get_center()
	_drawing.polygon = PackedVector2Array([_rect.position, Vector2(_rect.end.x, _rect.position.y),
			_rect.end, Vector2(_rect.position.x, _rect.end.y)])


## Takes the SP, then counts its life: it fades out over its last frames, and is gone after them.
func _physics_process(delta: float) -> void:
	super(delta)
	_frames += 1
	var total: int = stats.get_puddle_frames()
	if _frames >= total:
		set_physics_process(false)
		queue_free()
		return
	var fade: int = stats.get_puddle_fade_frames()
	var left: int = total - _frames
	modulate.a = 1.0 if fade == 0 or left >= fade else float(left) / fade


## True when it lies on a floor; false when it clings to a wall.
func is_on_a_floor() -> bool:
	return absf(normal.y) >= absf(normal.x)


## Where it lies in the world.
func get_world_rect() -> Rect2:
	return Rect2(global_position + _rect.position, _rect.size)


## On a floor: from as far left to as far right as the floor goes, half Width at most each way, and
## HEIGHT up from it. What is left past an edge of the floor spills off it.
func _floor_rect() -> Rect2:
	var half: float = width / 2.0
	var left: Array = _reach(Vector2.LEFT, half)
	var right: Array = _reach(Vector2.RIGHT, half)
	_spill_past(left, Vector2.LEFT, half)
	_spill_past(right, Vector2.RIGHT, half)
	return Rect2(-left[0], -HEIGHT, left[0] + right[0], HEIGHT)


## On a wall: from as far up to as far down as the wall goes, half Width at most each way, and
## HEIGHT out from it, on the side it faces.
func _wall_rect() -> Rect2:
	var half: float = width / 2.0
	var up: float = _reach(Vector2.UP, half)[0]
	var down: float = _reach(Vector2.DOWN, half)[0]
	var x: float = 0.0 if normal.x > 0.0 else -HEIGHT
	return Rect2(x, -up, HEIGHT, up + down)


## With reach, as _reach() gave it, ended at an edge of the floor along along, spills what is left
## of half past it, unless that is under MIN_SPILL: after this frame, since its parent is still
## taking it in.
func _spill_past(reach: Array, along: Vector2, half: float) -> void:
	var left_over: float = half - reach[0]
	if not reach[1] or left_over < MIN_SPILL:
		return
	_spill.call_deferred(global_position + along * reach[0], along, left_over)


## A thick drop that falls off the edge at edge, going along, and makes a puddle left_over px wide
## where it lands.
func _spill(edge: Vector2, along: Vector2, left_over: float) -> void:
	if not is_inside_tree():
		return
	var drop: VomitSpit = (load(SPIT_SCENE_PATH) as PackedScene).instantiate() as VomitSpit
	add_sibling(drop)
	drop.spill_from(stats, edge, along, left_over)


## How far, in px, from its origin along along, most px at most, the surface goes on without
## something in the way, and whether it stopped at an edge of the surface, as [reach, at an edge]:
## looked for every PROBE_STEP, at half HEIGHT off the surface for what is in the way, and just off
## and into it for the surface itself.
func _reach(along: Vector2, most: float) -> Array:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var off: Vector2 = Vector2.UP if is_on_a_floor() else Vector2(signf(normal.x), 0.0)
	var lane: Vector2 = global_position + off * HEIGHT / 2.0
	var reach: float = 0.0
	var distance: float = 0.0
	while reach < most:
		distance = minf(distance + PROBE_STEP, most)
		var spot: Vector2 = global_position + along * distance
		var in_the_way: Dictionary = _ray(space, lane, spot + off * HEIGHT / 2.0)
		if not in_the_way.is_empty():
			return [minf(reach, (in_the_way.position as Vector2).distance_to(lane)), false]
		if _ray(space, spot + off * PROBE_DEPTH, spot - off * PROBE_DEPTH).is_empty():
			return [reach, true]
		reach = distance
	return [reach, false]


func _ray(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, _surfaces))


## The bits of the physics layers named names, as Project Settings ▸ Layer Names has them. The spit
## and the pour find the crucifix's shield with it too.
static func bits_of(names: Array[String]) -> int:
	var bits: int = 0
	for layer: int in range(1, PHYSICS_LAYERS + 1):
		if ProjectSettings.get_setting("layer_names/2d_physics/layer_%d" % layer, "") in names:
			bits |= 1 << (layer - 1)
	return bits
