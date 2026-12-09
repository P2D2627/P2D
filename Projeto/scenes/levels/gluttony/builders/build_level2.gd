# Builds level 2, gluttony, from its text map, level2.txt: phases 1 and 2, stacked.
extends "res://scenes/levels/lust/builders/build_lust_phase_2.gd"

## Passed after -- to build over a scene that is already there.
const FORCE_ARGUMENT: String = "--force"
const GLUTTON_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/glutton.tscn")
const WIND_VENT_SCENE: PackedScene = preload("res://scenes/objects/wind/wind_vent.tscn")
const GLUTTON: String = "g"
## Wind cannons, by the way they blow (away from the rock they sit on): up, down, right, left.
const VENT_WAYS: Dictionary[String, Vector2i] = {"n": Vector2i.UP, "s": Vector2i.DOWN, "e": Vector2i.RIGHT,
		"w": Vector2i.LEFT}
## Bushes on a wall, by the way their teeth point: their rock is on the other side.
const WALL_BUSHES: Dictionary[String, Vector2i] = {">": Vector2i.RIGHT, "<": Vector2i.LEFT}
## Seconds between one cannon's gust and the next one's, so they do not all blow at once.
const VENT_STAGGER: float = 0.9


func _init() -> void:
	_map_path = "res://scenes/levels/gluttony/builders/level2.txt"
	_scene_path = "res://scenes/levels/gluttony/level2.tscn"
	_root_name = "Level2"
	_camera_path = "res://scenes/levels/gluttony/builders/level2_camera.txt"
	_legend = LEGEND + GLUTTON + "".join(VENT_WAYS.keys()) + "".join(WALL_BUSHES.keys())


func _initialize() -> void:
	if ResourceLoader.exists(_scene_path) and not OS.get_cmdline_user_args().has(FORCE_ARGUMENT):
		printerr("build_level2.gd: %s is already there and may be edited by hand, so it was not built. Build "
				% _scene_path + "over it, throwing the hand edits away, with -- %s." % FORCE_ARGUMENT)
		quit(1)
		return
	super._initialize()


## The gluttons, the wind cannons and the bushes on walls, right before the rock.
func _add_level_parts(root: Node2D, player: Player) -> void:
	var gluttons: Node2D = _group("Gluttons", root)
	for post: Vector2i in _find(GLUTTON):
		var glutton: Glutton = GLUTTON_SCENE.instantiate(EDIT_STATE) as Glutton
		glutton.name = "Glutton%d" % (gluttons.get_child_count() + 1)
		glutton.position = _feet(post)
		glutton.faces_left = post.x > _width / 2
		gluttons.add_child(glutton)

	var vents: Node2D = _group("WindVents", root)
	for cell: Vector2i in _find("".join(VENT_WAYS.keys())):
		var way: Vector2i = VENT_WAYS[_rows[cell.y][cell.x]]
		var vent: WindVent = WIND_VENT_SCENE.instantiate(EDIT_STATE) as WindVent
		vent.name = "WindVent%d" % (vents.get_child_count() + 1)
		# Its mouth on the rock face behind it; it blows along its -y.
		vent.position = (Vector2(cell) + Vector2(0.5, 0.5) - Vector2(way) * 0.5) * TILE
		vent.rotation = Vector2(way).angle() + PI / 2.0
		vent.player = player
		vent.start_offset = fmod(vents.get_child_count() * VENT_STAGGER, vent.rest_time + vent.warn_time
				+ vent.blow_time)
		vents.add_child(vent)

	var spikes: Node2D = root.get_node(^"Spikes")
	for character: String in WALL_BUSHES:
		var way: Vector2i = WALL_BUSHES[character]
		for run: Rect2i in _columns(character):
			var bush: LethalSpikes = SPIKES_SCENE.instantiate(EDIT_STATE) as LethalSpikes
			bush.name = "Spikes%d" % (spikes.get_child_count() + 1)
			# Its base on the wall's face, its teeth into the air.
			var face_x: float = run.position.x + (0.0 if way == Vector2i.RIGHT else 1.0)
			bush.position = Vector2(face_x, run.position.y + run.size.y / 2.0) * TILE
			bush.rotation = Vector2(way).angle() + PI / 2.0
			bush.width_tiles = run.size.y
			spikes.add_child(bush)

	var tiles: Node = root.get_node(^"Tiles")
	root.move_child(player, tiles.get_index())
	root.move_child(gluttons, player.get_index() + 1)
	root.move_child(spikes, tiles.get_index())
	root.move_child(vents, tiles.get_index())


## The runs of character down each column, one tile wide.
func _columns(character: String) -> Array[Rect2i]:
	var runs: Array[Rect2i] = []
	for column: int in _width:
		var row: int = 0
		while row < _height:
			if column >= _rows[row].length() or _rows[row][column] != character:
				row += 1
				continue
			var first: int = row
			while row < _height and column < _rows[row].length() and _rows[row][column] == character:
				row += 1
			runs.append(Rect2i(column, first, 1, row - first))
	return runs
