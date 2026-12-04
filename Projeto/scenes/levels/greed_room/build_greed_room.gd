# Builds the greed room from its text map, greed_room.txt, with level 1's tiles.
extends "res://scenes/levels/lust/builders/build_lust_phase_2.gd"

const ROOM_SCRIPT: Script = preload("res://scenes/levels/greed_room/greed_room.gd")
const SOUL_HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const COIN_COUNTER_SCENE: PackedScene = preload("res://scenes/screens/coin_counter/coin_counter.tscn")
const COIN_SCENE: PackedScene = preload("res://scenes/objects/coins/coin.tscn")


func _init() -> void:
	_map_path = "res://scenes/levels/greed_room/greed_room.txt"
	_scene_path = "res://scenes/levels/greed_room/greed_room.tscn"
	_root_name = "GreedRoom"


## Only what the room has: the rock, the coins, the man, the camera, the HUDs and the debug overlay.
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

	var player: Player = PLAYER_SCENE.instantiate(EDIT_STATE) as Player
	player.name = "Player"
	player.position = _feet(starts[0])
	root.add_child(player)
	root.set("player", player)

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
