class_name RockScatter
extends RefCounted

## The backdrop's loose rocks, laid by the level tools on the floors and ceilings of the rock: Far, Mid and Near, each
## a ParallaxSprite that slides only along its own run. Never the same drawing next to its neighbour.

const TILE: float = 48.0
const TILE_SOURCE: int = 0
const ROCK_ALTERNATIVE: int = 0
## The drawings: 512 px squares, the rock in the middle.
const ROCK_DRAWINGS: PackedStringArray = [
	"res://assets/sprites/environment/rocha1.png", "res://assets/sprites/environment/rocha2.png",
	"res://assets/sprites/environment/rocha3.png", "res://assets/sprites/environment/rocha4.png",
	"res://assets/sprites/environment/rocha5.png", "res://assets/sprites/environment/rocha6.png",
	"res://assets/sprites/environment/rocha7.png", "res://assets/sprites/environment/rocha8.png",
]
## Each layer: its depth, its scale from and to, how many drawings it takes, the shortest run (x) and the run each
## rock has (y) on floors and ceilings, in tiles, how much of the air above a rock may fill and the least air.
const ROCK_LAYERS: Array[Dictionary] = [
	{"layer": ^"Backdrop/Far", "depth": 0.55, "scale": Vector2(0.7, 1.3), "drawings": 8,
			"floor": Vector2i(24, 18), "ceiling": Vector2i(16, 11), "fits": 1.2, "air": 7},
	{"layer": ^"Backdrop/Mid", "depth": 0.8, "scale": Vector2(0.35, 0.8), "drawings": 8,
			"floor": Vector2i(8, 8), "ceiling": Vector2i(8, 7), "fits": 0.6, "air": 0},
	{"layer": ^"Backdrop/Near", "depth": 1.0, "scale": Vector2(0.2, 0.4), "drawings": 6,
			"floor": Vector2i(4, 9), "ceiling": Vector2i(4, 9), "fits": 0.45, "air": 0},
]
## How far a rock sinks past its foot, the lowest drawn pixel, as a share of half its drawing.
const FLOOR_SINK: Vector2 = Vector2(0.11, 0.43)
const CEILING_SINK: Vector2 = Vector2(0.31, 0.8)
## How far a rock may be from the middle of its share of the run, as a share of that share.
const ROCK_JITTER: float = 0.3
## Two rocks this near, in px, in any layer, are neighbours: never the same drawing.
const NEIGHBOUR_REACH: float = 640.0
## Draws tried for a drawing no neighbour has, before taking the least used near.
const DRAWING_TRIES: int = 12
const TALLEST_AIR: int = 40

var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _drawings: Array[Texture2D] = []
## From each drawing's middle down to the rock's foot, and the rock's own height.
var _feet: PackedFloat32Array = PackedFloat32Array()
var _heights: PackedFloat32Array = PackedFloat32Array()
## Every rock laid or already there, as (x, y, drawing).
var _placed: Array[Vector3] = []


## The same rocks for the same seed.
func _init(seed_value: int) -> void:
	_random.seed = seed_value
	for path: String in ROCK_DRAWINGS:
		_drawings.append(load(path) as Texture2D)
		var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		var used: Rect2i = image.get_used_rect()
		_feet.append(used.end.y - image.get_height() / 2.0)
		_heights.append(used.size.y)


static func is_rock(tiles: TileMapLayer, cell: Vector2i) -> bool:
	return tiles.get_cell_source_id(cell) == TILE_SOURCE and tiles.get_cell_alternative_tile(cell) == ROCK_ALTERNATIVE


## Runs of rock in box with air above them (below them, hanging), as (row, first column, last column).
static func surface_runs(tiles: TileMapLayer, box: Rect2i, hanging: bool) -> Array[Vector3i]:
	var toward_air: Vector2i = Vector2i.DOWN if hanging else Vector2i.UP
	var runs: Array[Vector3i] = []
	for row: int in range(box.position.y, box.end.y):
		var first: int = -1
		for column: int in range(box.position.x, box.end.x + 1):
			var cell: Vector2i = Vector2i(column, row)
			var surface: bool = column < box.end.x and is_rock(tiles, cell) and not is_rock(tiles, cell + toward_air)
			if surface and first < 0:
				first = column
			elif not surface and first >= 0:
				runs.append(Vector3i(row, first, column - 1))
				first = -1
	return runs


## How many tiles of air there are from cell, rock, going away from it.
static func air_from(tiles: TileMapLayer, cell: Vector2i, away: Vector2i) -> int:
	var air: int = 0
	var next: Vector2i = cell + away
	while air < TALLEST_AIR and not is_rock(tiles, next):
		air += 1
		next += away
	return air


## Lays rocks on floors and on ceilings (runs as surface_runs() gives), named prefix and Rock or CeilingRock and a
## number, owned by level; the rocks already in its layers count as neighbours. How many it laid.
func lay(level: Node, floors: Array[Vector3i], ceilings: Array[Vector3i], prefix: String = "") -> int:
	var tiles: TileMapLayer = level.get_node(^"Tiles") as TileMapLayer
	_take_the_rocks_there(level)
	var laid: int = 0
	var numbers: Dictionary[String, int] = {}
	for hanging: bool in [false, true]:
		var away: Vector2i = Vector2i.DOWN if hanging else Vector2i.UP
		var sink: Vector2 = CEILING_SINK if hanging else FLOOR_SINK
		var kind: String = "CeilingRock" if hanging else "Rock"
		for run: Vector3i in ceilings if hanging else floors:
			var length: int = run.z - run.y + 1
			var surface: float = (run.x + 1) * TILE if hanging else run.x * TILE
			for layer: Dictionary in ROCK_LAYERS:
				var limits: Vector2i = layer["ceiling" if hanging else "floor"]
				if length < limits.x:
					continue
				var group: Node = level.get_node(layer["layer"] as NodePath)
				var size: Vector2 = layer["scale"]
				var count: int = maxi(1, roundi(float(length) / limits.y))
				var share: float = length * TILE / count
				# The rock before, on this run and layer: never the same drawing, even when none is free.
				var beside: int = -1
				for index: int in count:
					var x: float = run.y * TILE + share * (index + 0.5 + _random.randf_range(-ROCK_JITTER, ROCK_JITTER))
					var air: int = air_from(tiles, Vector2i(floori(x / TILE), run.x), away)
					if air < int(layer["air"]):
						continue
					var drawing: int = _drawing_near(Vector2(x, surface), int(layer["drawings"]), beside)
					beside = drawing
					var rock_scale: float = minf(_random.randf_range(size.x, size.y),
							float(layer["fits"]) * air * TILE / _heights[drawing])
					var foot: float = _feet[drawing] * rock_scale
					var sunk: float = _random.randf_range(sink.x, sink.y) * _drawings[drawing].get_height() / 2.0 \
							* rock_scale
					var rock: ParallaxSprite = ParallaxSprite.new()
					rock.texture = _drawings[drawing]
					rock.use_parent_material = true
					rock.flip_h = _random.randf() < 0.5
					# Hanging, the drawing is turned upside down, so its foot is at the top.
					rock.flip_v = hanging
					rock.scale = Vector2(rock_scale, rock_scale)
					rock.position = Vector2(x, surface + foot - sunk if hanging else surface - foot + sunk)
					rock.depth = layer["depth"]
					rock.min_x = run.y * TILE
					rock.max_x = (run.z + 1) * TILE
					var key: String = "%s %s" % [layer["layer"], kind]
					if not numbers.has(key):
						numbers[key] = _last_number(group, prefix + kind)
					numbers[key] += 1
					rock.name = "%s%s%d" % [prefix, kind, numbers[key]]
					group.add_child(rock)
					rock.owner = level
					_placed.append(Vector3(x, surface, drawing))
					laid += 1
	return laid


## A drawing, of the first count, that no rock within Neighbour Reach of at has; else the one fewest of them have.
## Never beside, the drawing of the rock right before it.
func _drawing_near(at: Vector2, count: int, beside: int = -1) -> int:
	var near: Dictionary[int, int] = {}
	for other: Vector3 in _placed:
		if Vector2(other.x, other.y).distance_to(at) <= NEIGHBOUR_REACH:
			near[int(other.z)] = near.get(int(other.z), 0) + 1
	for attempt: int in DRAWING_TRIES:
		var drawing: int = _random.randi_range(0, count - 1)
		if not near.has(drawing) and drawing != beside:
			return drawing
	var fewest: int = 0 if beside != 0 else 1
	for drawing: int in count:
		if drawing != beside and near.get(drawing, 0) < near.get(fewest, 0):
			fewest = drawing
	return fewest


## The rocks already in the level's layers count as neighbours.
func _take_the_rocks_there(level: Node) -> void:
	for layer: Dictionary in ROCK_LAYERS:
		var group: Node = level.get_node_or_null(layer["layer"] as NodePath)
		if group == null:
			continue
		for child: Node in group.get_children():
			var rock: Sprite2D = child as Sprite2D
			if rock != null:
				_placed.append(Vector3(rock.position.x, rock.position.y,
						maxi(ROCK_DRAWINGS.find(rock.texture.resource_path), 0)))


## The highest number after base in the names of parent's children, or 0.
static func _last_number(parent: Node, base: String) -> int:
	var highest: int = 0
	for child: Node in parent.get_children():
		var child_name: String = child.name
		if child_name.begins_with(base) and child_name.trim_prefix(base).is_valid_int():
			highest = maxi(highest, child_name.trim_prefix(base).to_int())
	return highest
