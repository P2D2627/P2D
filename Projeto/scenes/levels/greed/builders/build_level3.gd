# Builds level 3, greed, from its text map, level3.txt, which explains every line it reads.
# From the repository root, with the editor closed:
# godot --headless --path Projeto --script res://scenes/levels/greed/builders/build_level3.gd
# It writes the whole scene again, so what was changed in it by hand is lost: without --force after
# a -- it stops if level3.tscn is already this level.
extends "res://scenes/levels/lust/builders/build_lust_phase_2.gd"

const GREED_LEVEL_SCRIPT: Script = preload("res://scenes/levels/greed/greed_level.gd")
const ROTATION_LIMIT_SCRIPT: Script = preload("res://scenes/levels/greed/rotation_limit.gd")
const ROUTE_ROTATION_SCRIPT: Script = preload("res://scenes/objects/gates/route_rotation.gd")
const ROUTE_GATE_SCENE: PackedScene = preload("res://scenes/objects/gates/route_gate.tscn")
const TOLL_GATE_SCENE: PackedScene = preload("res://scenes/objects/gates/toll_gate.tscn")
const COIN_SCENE: PackedScene = preload("res://scenes/objects/coins/coin.tscn")
const IMP_SCENE: PackedScene = preload("res://scenes/characters/demon/imp/imp.tscn")
const VENT_SCENE: PackedScene = preload("res://scenes/objects/wind/wind_vent.tscn")
const SAVE_POINT_SCRIPT: Script = preload("res://scenes/levels/save_point.gd")
const SOUL_HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const COIN_COUNTER_SCENE: PackedScene = preload("res://scenes/screens/coin_counter/coin_counter.tscn")
const ROTATION_HUD_SCENE: PackedScene = preload("res://scenes/screens/rotation_hud/rotation_hud.tscn")
## An imp's stats, by the phase it stands in.
const IMP_STATS_PATH: String = "res://scenes/characters/demon/imp/imp_stats_phase%d.tres"
## The save points the parts look for, by their names in the map.
const FIRST_CHECKPOINT: NodePath = ^"SavePoints/Checkpoint1"
const PHASE_2_MAZE: NodePath = ^"SavePoints/Phase2Maze"
const PHASE_2_END: NodePath = ^"SavePoints/Checkpoint2"
const MAZE_START: NodePath = ^"SavePoints/Phase3Maze"
## How far above the floor he comes back, in px: level with a thin platform, he falls through it.
const RESPAWN_LIFT: float = 8.0
const WAYS: Dictionary[String, Vector2] = {
	"up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT,
}
const ROUTE_COLORS: Dictionary[String, RouteGate.RouteColor] = {
	"green": RouteGate.RouteColor.GREEN,
	"blue": RouteGate.RouteColor.BLUE,
	"yellow": RouteGate.RouteColor.YELLOW,
}
const FORCE_ARGUMENT: String = "--force"
## Seconds between one vent's loop and the next's, so they do not blow together.
const VENT_STAGGER: float = 0.9
## A vent that blows up takes him from its floor to the top of its column in one gust (tests/test_level3_vents.gd):
## 1200 px/s at 288 px wide, against his 400 px/s of weight, for long enough to climb the tallest column, 78 tiles.
const UP_VENT_PRESSURE: float = 2700.0
const UP_VENT_BLOW_TIME: float = 5.5
## Its wind goes through the one-way platforms, as he does: only the walls and the demons stop it.
const UP_VENT_BLOCKING: int = 1 | 4
## The camera frames him as in level 1: the fixed framing, game_camera.tscn's Fixed.
const FIXED_FRAMING: String = "Fixed"


func _init() -> void:
	_map_path = "res://scenes/levels/greed/builders/level3.txt"
	_scene_path = "res://scenes/levels/greed/level3.tscn"
	_root_name = "Level3"


func _build() -> Error:
	var starts: Array[Vector2i] = _find(START)
	var finishes: Array[Vector2i] = _find(FINISH)
	if starts.size() != 1 or finishes.size() != 1:
		printerr("build_level3.gd: needs one %s and one %s" % [START, FINISH])
		return ERR_INVALID_DATA
	if (FileAccess.get_file_as_string(_scene_path).contains("greed_level.gd")
			and not OS.get_cmdline_user_args().has(FORCE_ARGUMENT)):
		printerr("build_level3.gd: level3.tscn is already built; add -- --force to write it again")
		return ERR_ALREADY_EXISTS

	var root: Node2D = Node2D.new()
	root.name = _root_name
	root.set_script(GREED_LEVEL_SCRIPT)
	var size: Vector2 = Vector2(_width, _height) * TILE
	var player: Player = PLAYER_SCENE.instantiate(EDIT_STATE) as Player
	player.name = "Player"
	player.position = _feet(starts[0])

	var background: Polygon2D = Polygon2D.new()
	background.name = "Background"
	background.color = BACKGROUND_COLOR
	background.polygon = PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)])
	root.add_child(background)

	# Before the tiles, so what slides or is buried goes behind the rock.
	_add_toll_gates(_group("Gates", root))
	_add_route_gates(_group("RouteGates", root))
	_add_vents(_group("Vents", root), player)
	var spikes: Node2D = _group("Spikes", root)
	_add_floor_spikes(spikes)
	_add_wall_spikes(spikes)
	root.add_child(_tiles())
	_add_collapsing(_group("CollapsingPlatforms", root))
	_add_coins(_group("Coins", root))
	var imps: Array[Imp] = _add_imps(_group("Imps", root))
	root.add_child(_exit(finishes[0]))
	root.add_child(player)
	root.set("player", player)
	_add_save_points(_group("SavePoints", root), player)
	root.set("phase_2_maze", root.get_node(PHASE_2_MAZE))
	root.set("phase_2_end", root.get_node(PHASE_2_END))
	var tolls: Array[TollGate] = _add_tolls(_group("Tolls", root), root.get_node(^"Gates"))
	root.set("tolls", tolls)
	var zones: Node2D = _group("CameraZones", root)
	for value: String in _values_of("zone"):
		zones.add_child(_zone(value))
	var rotation: RouteRotation = _add_rotation(root, tolls.back(), player)

	var camera: GameCamera = GAME_CAMERA_SCENE.instantiate(EDIT_STATE) as GameCamera
	camera.name = "GameCamera"
	camera.position = player.position
	camera.player = player
	camera.level_tiles = root.get_node(^"Tiles") as TileMapLayer
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(size.x)
	camera.limit_bottom = int(size.y)
	camera.start_framing = FIXED_FRAMING
	_add_screens(root, player, camera, imps, rotation)
	root.add_child(camera)

	for child: Node in root.get_children():
		_own(child, root)
	var scene_out: PackedScene = PackedScene.new()
	var packed: Error = scene_out.pack(root)
	if packed != OK:
		root.free()
		return packed
	var saved: Error = ResourceSaver.save(scene_out, _scene_path)
	root.free()
	return saved


## The words of each line of key.
func _lines_of(key: String) -> Array[PackedStringArray]:
	var lines: Array[PackedStringArray] = []
	for value: String in _values_of(key):
		lines.append(value.split(" ", false))
	return lines


func _cell(words: PackedStringArray, first: int = 0) -> Vector2i:
	return Vector2i(words[first].to_int(), words[first + 1].to_int())


func _add_toll_gates(to: Node2D) -> void:
	for words: PackedStringArray in _lines_of("toll"):
		var box: Rect2i = _cell_box(words[1].to_int(), words[2].to_int(), words[3].to_int(), words[4].to_int())
		var gate: Gate = GATE_SCENE.instantiate(EDIT_STATE) as Gate
		gate.name = "Gate%s" % words[0]
		gate.position = Vector2((box.position.x + box.size.x / 2.0) * TILE, box.end.y * TILE)
		gate.width_tiles = box.size.x
		gate.height_tiles = box.size.y
		to.add_child(gate)


func _add_tolls(to: Node2D, gates: Node) -> Array[TollGate]:
	var tolls: Array[TollGate] = []
	for words: PackedStringArray in _lines_of("toll"):
		var toll: TollGate = TOLL_GATE_SCENE.instantiate(EDIT_STATE) as TollGate
		toll.name = "Toll%s" % words[0]
		toll.position = _feet(Vector2i(words[5].to_int(), words[4].to_int()))
		var opens: Array[Gate] = [gates.get_node(NodePath("Gate%s" % words[0])) as Gate]
		toll.gates = opens
		toll.phase = words[0].to_int()
		toll.price = words[6].to_int()
		toll.paid_event = StringName(words[7])
		to.add_child(toll)
		tolls.append(toll)
	return tolls


func _add_route_gates(to: Node2D) -> void:
	var counts: Dictionary[String, int] = {}
	for words: PackedStringArray in _lines_of("route"):
		var length: int = words[2].to_int()
		var flat: bool = words[4] == "flat"
		var cells: Vector2 = Vector2(length, 1) if flat else Vector2(1, length)
		counts[words[3]] = counts.get(words[3], 0) + 1
		var gate: RouteGate = ROUTE_GATE_SCENE.instantiate(EDIT_STATE) as RouteGate
		gate.name = "%s%d" % [words[3].capitalize(), counts[words[3]]]
		gate.position = (Vector2(_cell(words)) + cells / 2.0) * TILE
		gate.route_color = ROUTE_COLORS[words[3]]
		gate.length_tiles = length
		gate.lies_flat = flat
		to.add_child(gate)


func _add_vents(to: Node2D, player: Player) -> void:
	for words: PackedStringArray in _lines_of("vent"):
		var way: Vector2 = WAYS[words[3]]
		var length: float = words[2].to_int() * TILE
		var along: Vector2 = Vector2(0.5, 0.0) if way.x == 0.0 else Vector2(0.0, 0.5)
		var vent: WindVent = VENT_SCENE.instantiate(EDIT_STATE) as WindVent
		vent.name = "Vent%d" % (to.get_child_count() + 1)
		vent.position = Vector2(_cell(words)) * TILE + along * length
		vent.rotation = way.angle() + PI / 2.0
		vent.width = length
		vent.player = player
		if way == Vector2.UP:
			vent.base_pressure = UP_VENT_PRESSURE
			vent.blow_time = UP_VENT_BLOW_TIME
			vent.blocking_layers = UP_VENT_BLOCKING
		vent.start_offset = fmod(to.get_child_count() * VENT_STAGGER,
				vent.rest_time + vent.warn_time + vent.blow_time)
		to.add_child(vent)


func _add_floor_spikes(to: Node2D) -> void:
	for run: Rect2i in _runs(SPIKES):
		var spikes: LethalSpikes = SPIKES_SCENE.instantiate(EDIT_STATE) as LethalSpikes
		spikes.name = "Floor%d" % (to.get_child_count() + 1)
		spikes.position = Vector2((run.position.x + run.size.x / 2.0) * TILE, (run.position.y + 1) * TILE)
		spikes.width_tiles = run.size.x
		to.add_child(spikes)


func _add_wall_spikes(to: Node2D) -> void:
	for words: PackedStringArray in _lines_of("wall_spikes"):
		var height: int = words[2].to_int()
		var spikes: LethalSpikes = SPIKES_SCENE.instantiate(EDIT_STATE) as LethalSpikes
		spikes.name = "Wall%d" % (to.get_child_count() + 1)
		spikes.position = (Vector2(_cell(words)) + Vector2(0.0, height / 2.0)) * TILE
		spikes.rotation = WAYS[words[3]].angle() + PI / 2.0
		spikes.width_tiles = height
		to.add_child(spikes)


func _add_collapsing(to: Node2D) -> void:
	for run: Rect2i in _runs(COLLAPSING):
		var platform: CollapsingPlatform = COLLAPSING_SCENE.instantiate(EDIT_STATE) as CollapsingPlatform
		platform.name = "Collapsing%d" % (to.get_child_count() + 1)
		platform.position = Vector2(run.position) * TILE
		platform.width_tiles = run.size.x
		to.add_child(platform)


func _add_coins(to: Node2D) -> void:
	var counts: Dictionary[String, int] = {}
	for words: PackedStringArray in _lines_of("coin"):
		counts[words[2]] = counts.get(words[2], 0) + 1
		var coin: Coin = COIN_SCENE.instantiate(EDIT_STATE) as Coin
		coin.name = "Phase%sCoin%d" % [words[2], counts[words[2]]]
		coin.position = _feet(_cell(words)) - Vector2(0.0, TILE / 2.0)
		to.add_child(coin)


func _add_imps(to: Node2D) -> Array[Imp]:
	var imps: Array[Imp] = []
	for words: PackedStringArray in _lines_of("imp"):
		var imp: Imp = IMP_SCENE.instantiate(EDIT_STATE) as Imp
		imp.name = "Phase%sImp%d" % [words[2], to.get_child_count() + 1]
		imp.position = _feet(_cell(words))
		imp.stats = load(IMP_STATS_PATH % words[2].to_int()) as ImpStats
		imp.faces_left = words[3] == "left"
		to.add_child(imp)
		imps.append(imp)
	return imps


func _add_save_points(to: Node2D, player: Player) -> void:
	for words: PackedStringArray in _lines_of("save"):
		var box: Rect2i = _cell_box(words[2].to_int(), words[3].to_int(), words[4].to_int(), words[5].to_int())
		var point: Area2D = Area2D.new()
		point.name = words[0]
		point.set_script(SAVE_POINT_SCRIPT)
		point.collision_layer = 0
		point.collision_mask = PLAYER_LAYER
		point.monitorable = false
		point.position = (Vector2(box.position) + Vector2(box.size) / 2.0) * TILE
		point.set("event", StringName(words[1]))
		point.set("player", player)
		point.set("starts_phase", words[8].to_int())
		var respawn: Marker2D = Marker2D.new()
		respawn.name = "Respawn"
		respawn.top_level = true
		respawn.position = _feet(_cell(words, 6)) + Vector2.UP * RESPAWN_LIFT
		point.add_child(respawn)
		point.set("respawn", respawn)
		var shape: CollisionShape2D = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		var rectangle: RectangleShape2D = RectangleShape2D.new()
		rectangle.size = Vector2(box.size) * TILE
		shape.shape = rectangle
		point.add_child(shape)
		to.add_child(point)


## The rotating gates' clock and phase 3's count of its turns.
func _add_rotation(root: Node2D, last_toll: TollGate, player: Player) -> RouteRotation:
	var rotation: RouteRotation = ROUTE_ROTATION_SCRIPT.new() as RouteRotation
	rotation.name = "RouteRotation"
	rotation.tiles = root.get_node(^"Tiles") as TileMapLayer
	rotation.player = player
	root.add_child(rotation)
	var limit: RotationLimit = ROTATION_LIMIT_SCRIPT.new() as RotationLimit
	limit.name = "RotationLimit"
	limit.route_rotation = rotation
	limit.start = root.get_node(MAZE_START) as SavePoint
	limit.toll = last_toll
	limit.player = player
	root.add_child(limit)
	root.set("route_rotation", rotation)
	root.set("rotation_limit", limit)
	return rotation


func _add_screens(root: Node2D, player: Player, camera: GameCamera, imps: Array[Imp],
		rotation: RouteRotation) -> void:
	var hud: Node = SOUL_HUD_SCENE.instantiate(EDIT_STATE)
	hud.name = "SoulHud"
	hud.set("player", player)
	hud.set("crucifix", player.get_node(^"Crucifix"))
	root.add_child(hud)
	root.add_child(COIN_COUNTER_SCENE.instantiate(EDIT_STATE))
	var rotation_hud: RotationHud = ROTATION_HUD_SCENE.instantiate(EDIT_STATE) as RotationHud
	rotation_hud.route_rotation = rotation
	rotation_hud.limit = root.get_node(^"RotationLimit") as RotationLimit
	rotation_hud.shown_from = root.get_node(FIRST_CHECKPOINT) as SavePoint
	root.add_child(rotation_hud)
	var overlay: DebugOverlay = DEBUG_OVERLAY_SCENE.instantiate(EDIT_STATE) as DebugOverlay
	overlay.name = "DebugOverlay"
	overlay.player = player
	overlay.camera = camera
	root.add_child(overlay)
	var imp_view: ImpDebugView = ImpDebugView.new()
	imp_view.name = "ImpDebugView"
	imp_view.overlay = overlay
	imp_view.imps = imps
	root.add_child(imp_view)
