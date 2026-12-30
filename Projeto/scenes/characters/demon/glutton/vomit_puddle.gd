class_name VomitPuddle
extends SpDrainArea

## What the glutton's spit leaves where it falls (S3.28).

## How far off its surface, in px, the puddle reaches: the man's feet.
const HEIGHT: float = 12.0
## Size, in px, of a frame of the art.
const ART_SIZE: Vector2 = Vector2(200.0, 26.0)
## How tall, in px, the art is drawn: taller than the harm, to show over the floor stones.
const ART_HEIGHT: float = 30.0
## How far apart, in px, the puddle looks for its surface as it spreads: a sixth of a tile.
const PROBE_STEP: float = 4.0
## Of those looks, only one in this many is taken until one finds no surface: half a tile apart.
const LOOKS_A_STRIDE: int = 3
## How far off and into its surface, in px, each look for it goes.
const PROBE_DEPTH: float = 4.0
## The least width, in px, of what is left past an edge for it to spill: less is too little to see.
const MIN_SPILL: float = 8.0
## Physics frames between looks for its floor still being there: it is no hurry, and cheap.
const FLOOR_CHECK_FRAMES: int = 6
## The physics layers a puddle spreads on and is stopped by, by their names in the README.
const SURFACE_LAYERS: Array[String] = ["world", "one_way_platform"]
## How many physics layers have a name to look through.
const PHYSICS_LAYERS: int = 32
## The spit's scene, whose spill falls off an edge; loaded when it spills.
const SPIT_SCENE_PATH: String = "res://scenes/characters/demon/glutton/vomit_spit.tscn"

var stats: GluttonStats
## Which way the surface the spit hit faces: up for a floor, left or right for a wall.
var normal: Vector2 = Vector2.UP
## How wide, in px, the puddle would be on a surface long enough: Puddle Width for a spit's.
var width: float = 0.0
## While on, as under a pour that still runs, its Puddle Time does not run.
var held: bool = false

## Physics frames the puddle has lasted.
var _frames: int = 0
## Where it lies, in its own space.
var _rect: Rect2 = Rect2()
## The bits of SURFACE_LAYERS, the same for every puddle: found by the first.
static var _surfaces: int = 0

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _art: AnimatedSprite2D = $Art


func _ready() -> void:
	super()
	assert(stats != null, "VomitPuddle: set its Stats before it goes in the tree.")
	sp_per_second = stats.puddle_sp_per_second
	if _surfaces == 0:
		_surfaces = _bits_of(SURFACE_LAYERS)
	if width <= 0.0:
		width = stats.puddle_width
	_rect = _floor_rect() if is_on_a_floor() else _wall_rect()
	(_shape.shape as RectangleShape2D).size = _rect.size
	_shape.position = _rect.get_center()
	_lay_art()


## The art along the harm rect, its foot on the surface, Art Height tall.
func _lay_art() -> void:
	var on_floor: bool = is_on_a_floor()
	var along: float = _rect.size.x if on_floor else _rect.size.y
	_art.rotation = normal.angle() + PI / 2.0
	_art.position = _rect.get_center() + normal * (ART_HEIGHT - HEIGHT) / 2.0
	_art.scale = Vector2(along, ART_HEIGHT) / ART_SIZE


## Takes the SP, then counts its life: it fades out over its last frames, and is gone after them.
func _physics_process(delta: float) -> void:
	super(delta)
	if _frames % FLOOR_CHECK_FRAMES == 0 and _floor_is_gone():
		_fall()
		return
	if held:
		return
	_frames += 1
	var total: int = stats.get_puddle_frames()
	if _frames >= total:
		set_physics_process(false)
		queue_free()
		return
	var fade: int = stats.get_puddle_fade_frames()
	var left: int = total - _frames
	modulate.a = 1.0 if fade == 0 or left >= fade else float(left) / fade


## True when what a floor puddle lay on, as a platform that broke, is no longer under its middle.
func _floor_is_gone() -> bool:
	if not is_on_a_floor():
		return false
	var middle: Vector2 = get_world_rect().get_center()
	var below: Vector2 = Vector2(middle.x, global_position.y)
	return _ray(get_world_2d().direct_space_state, below - Vector2(0.0, PROBE_DEPTH),
			below + Vector2(0.0, PROBE_DEPTH)).is_empty()


## Falls with the floor: it is gone here, and spills down from its middle as a drop of its width.
func _fall() -> void:
	set_physics_process(false)
	var middle: Vector2 = get_world_rect().get_center()
	_spill.call_deferred(Vector2(middle.x, global_position.y), Vector2.ZERO, _rect.size.x)
	queue_free()


## True when it lies on a floor; false when it clings to a wall.
func is_on_a_floor() -> bool:
	return absf(normal.y) >= absf(normal.x)


## Where it lies in the world.
func get_world_rect() -> Rect2:
	return Rect2(global_position + _rect.position, _rect.size)


## On a floor: from as far left to as far right as the floor goes, half Width at most each way.
func _floor_rect() -> Rect2:
	var half: float = width / 2.0
	var left: Array = _reach(Vector2.LEFT, half)
	var right: Array = _reach(Vector2.RIGHT, half)
	_spill_past(left, Vector2.LEFT, half)
	_spill_past(right, Vector2.RIGHT, half)
	return Rect2(-left[0], -HEIGHT, left[0] + right[0], HEIGHT)


## On a wall: from as far up to as far down as the wall goes, half Width at most each way.
func _wall_rect() -> Rect2:
	var half: float = width / 2.0
	var up: float = _reach(Vector2.UP, half)[0]
	var down: float = _reach(Vector2.DOWN, half)[0]
	var x: float = 0.0 if normal.x > 0.0 else -HEIGHT
	return Rect2(x, -up, HEIGHT, up + down)


## With reach, as _reach() gave it, ended at an edge of the floor along along.
func _spill_past(reach: Array, along: Vector2, half: float) -> void:
	var left_over: float = half - reach[0]
	if not reach[1] or left_over < MIN_SPILL:
		return
	_spill.call_deferred(global_position + along * reach[0], along, left_over)


## A thick drop that falls off the edge at edge, going along.
func _spill(edge: Vector2, along: Vector2, left_over: float) -> void:
	if not is_inside_tree():
		return
	var drop: VomitSpit = (load(SPIT_SCENE_PATH) as PackedScene).instantiate() as VomitSpit
	add_sibling(drop)
	drop.spill_from(stats, edge, along, left_over)


## How far, in px, from its origin along along, most px at most.
func _reach(along: Vector2, most: float) -> Array:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var off: Vector2 = Vector2.UP if is_on_a_floor() else Vector2(signf(normal.x), 0.0)
	var lane: Vector2 = global_position + off * HEIGHT / 2.0
	var in_the_way: Dictionary = _ray(space, lane, lane + along * most)
	var room: float = most if in_the_way.is_empty() \
			else (in_the_way.position as Vector2).distance_to(lane)
	# The looks before what is in the way, the last one at most if nothing is.
	var looks: int = ceili(most / PROBE_STEP) if in_the_way.is_empty() \
			else maxi(ceili(room / PROBE_STEP) - 1, 0)
	var found: int = 0
	while found < looks:
		var next: int = mini(found + LOOKS_A_STRIDE, looks)
		if not _has_surface(space, along * minf(next * PROBE_STEP, most), off):
			while _has_surface(space, along * minf((found + 1) * PROBE_STEP, most), off):
				found += 1
			return [found * PROBE_STEP, true]
		found = next
	return [minf(found * PROBE_STEP, room), false]


## True when its surface goes on at at, from its origin; off is the way the surface faces.
func _has_surface(space: PhysicsDirectSpaceState2D, at: Vector2, off: Vector2) -> bool:
	var spot: Vector2 = global_position + at
	return not _ray(space, spot + off * PROBE_DEPTH, spot - off * PROBE_DEPTH).is_empty()


func _ray(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, _surfaces))


## The bits of the physics layers named names, as Project Settings ▸ Layer Names has them.
func _bits_of(names: Array[String]) -> int:
	var bits: int = 0
	for layer: int in range(1, PHYSICS_LAYERS + 1):
		if ProjectSettings.get_setting("layer_names/2d_physics/layer_%d" % layer, "") in names:
			bits |= 1 << (layer - 1)
	return bits
