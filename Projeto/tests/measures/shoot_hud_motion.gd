extends "res://tests/support/player_test.gd"

const HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const WINDOW_SIZE: Vector2i = Vector2i(1920, 1080)
const BACKDROP: Color = Color("1b1517")
const REST_SECONDS: float = 5.0
const AFTER_RAISE_SECONDS: float = 1.6
const RAISE_FRAMES: int = 30


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	await process_frame
	var layer := CanvasLayer.new()
	layer.layer = -1
	var backdrop := ColorRect.new()
	backdrop.color = BACKDROP
	backdrop.size = Vector2(WINDOW_SIZE)
	layer.add_child(backdrop)
	root.add_child(layer)
	make_platform(-2000.0, 2000.0)
	var player: Player = await spawn_on_floor(Vector2.ZERO)
	if player == null:
		printerr("The player never landed")
		quit(1)
		return
	var stand_in: StandInInput = put_a_stand_in(player)
	player.hide()
	(root.get_node(^"GameState") as GameProgress).reset()
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	settings.set_reduce_motion(false)
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	var hud: SoulHud = HUD_SCENE.instantiate() as SoulHud
	hud.player = player
	hud.crucifix = crucifix
	root.add_child(hud)
	await wait_frames(roundi(REST_SECONDS * Engine.physics_ticks_per_second))
	stand_in.crucifix_held = true
	var raised: bool = await wait_until(crucifix.is_raised, RAISE_FRAMES)
	stand_in.crucifix_held = false
	await wait_frames(roundi(AFTER_RAISE_SECONDS * Engine.physics_ticks_per_second))
	print("Recorded %.1f s at rest, then his first raise %s and %.1f s of the cross's light" % [REST_SECONDS,
			raised, AFTER_RAISE_SECONDS])
	quit(0 if raised else 1)
