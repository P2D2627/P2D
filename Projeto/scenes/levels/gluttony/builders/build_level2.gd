# Builds level 2, gluttony, from its text map, level2.txt, and its camera file, level2_camera.txt.
extends "res://scenes/levels/lust/builders/build_lust_phase_2.gd"

## Passed after -- to build over a scene that is already there.
const FORCE_ARGUMENT: String = "--force"
const GLUTTON_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/glutton.tscn")
const WIND_VENT_SCENE: PackedScene = preload("res://scenes/objects/wind/wind_vent.tscn")
const GLUTTON: String = "g"
## A checkpoint's event in GameState, by the phase it starts.
const SAVE_EVENT: String = "gluttony_phase_%d_reached"
## Where phase 2 starts, the camera shows this gate locking; a lever shows its own gate opening.
const INTRO_GATE: String = "A"
const INTRO_PHASE: int = 2
const INTRO_EVENT: StringName = &"gluttony_phase_2_intro_seen"
const INTRO_REPLAY_EVENT: StringName = &"gluttony_phase_2_intro_replayed"
## The looks at a gate are level 1's: seconds there, on it and back, and the streak of the move.
const LOOK_TRAVEL: float = 0.9
const LOOK_HOLD: float = 1.2
const LOOK_BLUR: float = 0.2
const LOOK_MAX_BLUR: float = 24.0
const LOOK_VIEW: Vector2 = Vector2(1536.0, 864.0)
const LOOK_VIEW_LINE: float = 24.0
## Wind cannons, by the way they blow (away from the rock they sit on): up, down, right, left.
const VENT_WAYS: Dictionary[String, Vector2i] = {"n": Vector2i.UP, "s": Vector2i.DOWN, "e": Vector2i.RIGHT,
		"w": Vector2i.LEFT}
## Bushes on a wall, by the way their teeth point: their rock is on the other side.
const WALL_BUSHES: Dictionary[String, Vector2i] = {">": Vector2i.RIGHT, "<": Vector2i.LEFT}
## Seconds between one cannon's gust and the next one's, so they do not all blow at once.
const VENT_STAGGER: float = 0.9
## In a camera zone's line, what starts one more rectangle: also=first_column,first_row,last_column,last_row.
const ALSO: String = "also="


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

	var saves: Node2D = _group("SavePoints", root)
	for value: String in _values_of("save"):
		saves.add_child(_save_point(value, player))
	_add_the_looks(root, player)


## The camera's looks at the gates: the first locking where phase 2 starts, and each opening when its lever is used.
func _add_the_looks(root: Node2D, player: Player) -> void:
	var cutscenes: Node = Node.new()
	cutscenes.name = "Cutscenes"
	root.add_child(cutscenes)
	var camera: GameCamera = (root.get_node(^"DebugOverlay") as DebugOverlay).camera
	var intro_gate: Gate = root.get_node("Gates/Gate%s" % INTRO_GATE) as Gate
	var intro: CameraCutscene = _look(intro_gate, player, camera)
	intro.name = "Phase%dIntro" % INTRO_PHASE
	intro.trigger_area = root.get_node("SavePoints/Phase%dSave" % INTRO_PHASE) as Area2D
	intro.event = INTRO_EVENT
	intro.replay_phase = INTRO_PHASE
	intro.replay_event = INTRO_REPLAY_EVENT
	intro.started.connect(intro_gate.open_now, CONNECT_PERSIST)
	(intro.get_child(0) as CameraShot).arrived.connect(
			intro_gate.lock.bind(GateUnlocker.SHOWN_SLIDE_TIME), CONNECT_PERSIST)
	cutscenes.add_child(intro)
	for letter: String in _gate_letters():
		var gate: Gate = root.get_node("Gates/Gate%s" % letter) as Gate
		var opening: CameraCutscene = _look(gate, player, camera)
		opening.name = "Gate%sOpening" % letter
		cutscenes.add_child(opening)
		(root.get_node("GateUnlockers/Unlocker%s" % letter) as GateUnlocker).cutscene = opening


## A quick look at gate and back, straight and with no zoom.
func _look(gate: Gate, player: Player, camera: GameCamera) -> CameraCutscene:
	var look: CameraCutscene = CameraCutscene.new()
	look.camera = camera
	look.player = player
	look.return_time = LOOK_TRAVEL
	look.zoom_out_to_travel = false
	look.motion_blur = LOOK_BLUR
	look.max_blur = LOOK_MAX_BLUR
	var shot: CameraShot = CameraShot.new()
	shot.name = gate.name
	shot.travel_time = LOOK_TRAVEL
	shot.hold_time = LOOK_HOLD
	shot.keep_zoom = true
	look.add_child(shot)
	var view: ReferenceRect = ReferenceRect.new()
	view.name = "View"
	view.size = LOOK_VIEW
	view.position = gate.position + Vector2.UP * gate.height_tiles * TILE / 2.0 - LOOK_VIEW / 2.0
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.border_color = LOOKOUT_VIEW_COLOR
	view.border_width = LOOK_VIEW_LINE
	shot.add_child(view)
	return look


## A checkpoint from a line "phase first_column first_row last_column last_row respawn_column respawn_row".
func _save_point(value: String, player: Player) -> SavePoint:
	var words: PackedStringArray = value.split(" ", false)
	var cells: Rect2i = _cell_box(words[1].to_int(), words[2].to_int(), words[3].to_int(), words[4].to_int())
	var point: SavePoint = SavePoint.new()
	point.name = "Phase%sSave" % words[0]
	point.position = (Vector2(cells.position) + Vector2(cells.size) / 2.0) * TILE
	point.collision_layer = 0
	point.collision_mask = PLAYER_LAYER
	point.monitorable = false
	point.event = StringName(SAVE_EVENT % words[0].to_int())
	point.starts_phase = words[0].to_int()
	point.player = player
	var respawn := Marker2D.new()
	respawn.name = "Respawn"
	respawn.position = _feet(Vector2i(words[5].to_int(), words[6].to_int())) - point.position
	point.add_child(respawn)
	point.respawn = respawn
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(cells.size) * TILE
	shape.shape = rectangle
	point.add_child(shape)
	return point


## A camera zone, with one more rectangle for each also= in its line.
func _zone(value: String) -> Area2D:
	var words: PackedStringArray = PackedStringArray()
	var more: Array[Rect2i] = []
	for word: String in value.split(" ", false):
		if not word.begins_with(ALSO):
			words.append(word)
			continue
		var sides: PackedStringArray = word.trim_prefix(ALSO).split(",")
		var first: Vector2i = Vector2i(sides[0].to_int(), sides[1].to_int())
		more.append(Rect2i(first, Vector2i(sides[2].to_int(), sides[3].to_int()) - first + Vector2i.ONE))
	var zone: Area2D = super._zone(" ".join(words))
	for cells: Rect2i in more:
		var shape: CollisionShape2D = CollisionShape2D.new()
		shape.name = "CollisionShape2D%d" % (zone.get_child_count() + 1)
		var rectangle: RectangleShape2D = RectangleShape2D.new()
		rectangle.size = Vector2(cells.size) * TILE
		shape.shape = rectangle
		shape.position = (Vector2(cells.position) + Vector2(cells.size) / 2.0) * TILE
		zone.add_child(shape)
	return zone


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
