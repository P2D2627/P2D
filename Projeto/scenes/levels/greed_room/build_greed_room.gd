# Builds the greed room from its text map, greed_room.txt, with level 1's tiles.
extends "res://scenes/levels/lust/builders/build_lust_phase_2.gd"

const ROOM_SCRIPT: Script = preload("res://scenes/levels/greed_room/greed_room.gd")
const SOUL_HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const COIN_COUNTER_SCENE: PackedScene = preload("res://scenes/screens/coin_counter/coin_counter.tscn")
const COIN_SCENE: PackedScene = preload("res://scenes/objects/coins/coin.tscn")
const TOLL_GATE_SCENE: PackedScene = preload("res://scenes/objects/gates/toll_gate.tscn")
const CHEAP_GATE_SCENE: PackedScene = preload("res://scenes/objects/gates/cheap_gate.tscn")
const SAVE_POINT_SCRIPT: Script = preload("res://scenes/levels/save_point.gd")
const IMP_SCENE: PackedScene = preload("res://scenes/characters/demon/imp/imp.tscn")
## An imp's stats, by the phase it stands in.
const IMP_STATS_PATH: String = "res://scenes/characters/demon/imp/imp_stats_phase%d.tres"


func _init() -> void:
	_map_path = "res://scenes/levels/greed_room/greed_room.txt"
	_scene_path = "res://scenes/levels/greed_room/greed_room.tscn"
	_root_name = "GreedRoom"


## Only what the room has: the rock, the coins, the coin steps, the imps, the paid gates, the man, the camera, the HUDs and the overlay.
func _build() -> Error:
	var starts: Array[Vector2i] = _find(START)
	if starts.size() != 1:
		printerr("build_greed_room.gd: needs one %s, has %d" % [START, starts.size()])
		return ERR_INVALID_DATA

	var root: Node2D = Node2D.new()
	root.name = _root_name
	root.set_script(ROOM_SCRIPT)
	var size: Vector2 = Vector2(_width, _height) * TILE

	var background: Polygon2D = Polygon2D.new()
	background.name = "Background"
	background.color = BACKGROUND_COLOR
	background.polygon = PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)])
	root.add_child(background)

	# Before the tiles, so an open gate slides up behind the rock.
	var gates_node: Node2D = _group("Gates", root)
	var toll_values: PackedStringArray = _values_of("toll")
	for value: String in toll_values:
		var words: PackedStringArray = value.split(" ", false)
		gates_node.add_child(_gate_over(words[0], _cell_box(words[2].to_int(), words[3].to_int(),
				words[4].to_int(), words[5].to_int())))
	root.add_child(_tiles())

	# A "coin: column row value" line is a coin floating in that tile.
	var coins: Node2D = _group("Coins", root)
	for value: String in _values_of("coin"):
		var words: PackedStringArray = value.split(" ", false)
		var coin: Coin = COIN_SCENE.instantiate(EDIT_STATE) as Coin
		coin.name = "Coin%d" % (coins.get_child_count() + 1)
		coin.position = _feet(Vector2i(words[0].to_int(), words[1].to_int())) - Vector2(0.0, TILE / 2.0)
		coin.value = words[2].to_int()
		coins.add_child(coin)

	# A "step: column row width value" line is a collapsing platform with a coin over its middle.
	var steps: Node2D = _group("CoinSteps", root)
	for value: String in _values_of("step"):
		var words: PackedStringArray = value.split(" ", false)
		var cell: Vector2i = Vector2i(words[0].to_int(), words[1].to_int())
		var step: CollapsingPlatform = COLLAPSING_SCENE.instantiate(EDIT_STATE) as CollapsingPlatform
		step.name = "Step%d" % (steps.get_child_count() + 1)
		step.position = Vector2(cell) * TILE
		step.width_tiles = words[2].to_int()
		steps.add_child(step)
		var coin: Coin = COIN_SCENE.instantiate(EDIT_STATE) as Coin
		coin.name = "StepCoin%d" % steps.get_child_count()
		coin.position = step.position + Vector2(step.width_tiles * TILE / 2.0, -TILE / 2.0)
		coin.value = words[3].to_int()
		coins.add_child(coin)

	var player: Player = PLAYER_SCENE.instantiate(EDIT_STATE) as Player
	player.name = "Player"
	player.position = _feet(starts[0])
	root.add_child(player)
	root.set("player", player)

	# An "imp: column row phase left|right" line is an imp standing on that tile, facing that way.
	var imps: Node2D = _group("Imps", root)
	for value: String in _values_of("imp"):
		var words: PackedStringArray = value.split(" ", false)
		var imp: Imp = IMP_SCENE.instantiate(EDIT_STATE) as Imp
		imp.name = "Imp%d" % (imps.get_child_count() + 1)
		imp.position = _feet(Vector2i(words[0].to_int(), words[1].to_int()))
		imp.stats = load(IMP_STATS_PATH % words[2].to_int()) as ImpStats
		imp.faces_left = words[3] == "left"
		imps.add_child(imp)

	var saves_node: Node2D = _group("SavePoints", root)
	for value: String in _values_of("save"):
		saves_node.add_child(_save_point(value.split(" ", false), player))

	# A "toll: name kind first_column first_row last_column last_row statue_column price event" line.
	var tolls_node: Node2D = _group("Tolls", root)
	for value: String in toll_values:
		var words: PackedStringArray = value.split(" ", false)
		var scene: PackedScene = TOLL_GATE_SCENE if words[1] == "phase" else CHEAP_GATE_SCENE
		var toll: TollGate = scene.instantiate(EDIT_STATE) as TollGate
		toll.name = "%sToll" % words[0]
		toll.position = _feet(Vector2i(words[6].to_int(), words[5].to_int()))
		var opens: Array[Gate] = [gates_node.get_node(NodePath("Gate%s" % words[0])) as Gate]
		toll.gates = opens
		toll.price = words[7].to_int()
		toll.paid_event = StringName(words[8])
		tolls_node.add_child(toll)

	var camera: GameCamera = GAME_CAMERA_SCENE.instantiate(EDIT_STATE) as GameCamera
	camera.name = "GameCamera"
	camera.position = player.position
	camera.player = player
	camera.level_tiles = root.get_node(^"Tiles") as TileMapLayer
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(size.x)
	camera.limit_bottom = int(size.y)

	var hud: Node = SOUL_HUD_SCENE.instantiate(EDIT_STATE)
	hud.name = "SoulHud"
	hud.set("player", player)
	hud.set("crucifix", player.get_node(^"Crucifix"))
	root.add_child(hud)
	root.add_child(COIN_COUNTER_SCENE.instantiate(EDIT_STATE))

	var overlay: DebugOverlay = DEBUG_OVERLAY_SCENE.instantiate(EDIT_STATE) as DebugOverlay
	overlay.name = "DebugOverlay"
	overlay.player = player
	overlay.camera = camera
	root.add_child(overlay)
	root.add_child(camera)
	var imp_view: ImpDebugView = ImpDebugView.new()
	imp_view.name = "ImpDebugView"
	imp_view.overlay = overlay
	var shown: Array[Imp] = []
	shown.assign(imps.get_children())
	imp_view.imps = shown
	root.add_child(imp_view)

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


## The gate over box, standing on its bottom row, as _gate() does for a letter's cells.
func _gate_over(gate_name: String, box: Rect2i) -> Gate:
	var gate: Gate = GATE_SCENE.instantiate(EDIT_STATE) as Gate
	gate.name = "Gate%s" % gate_name
	gate.position = Vector2((box.position.x + box.size.x / 2.0) * TILE, box.end.y * TILE)
	gate.width_tiles = box.size.x
	gate.height_tiles = box.size.y
	return gate


## A save point from a "save: name event first_column first_row last_column last_row start_column" line.
func _save_point(words: PackedStringArray, player: Player) -> SavePoint:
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
	var respawn: Marker2D = Marker2D.new()
	respawn.name = "Respawn"
	respawn.top_level = true
	respawn.position = _feet(Vector2i(words[6].to_int(), box.end.y - 1))
	point.add_child(respawn)
	point.set("respawn", respawn)
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = Vector2(box.size) * TILE
	shape.shape = rectangle
	point.add_child(shape)
	return point as SavePoint
