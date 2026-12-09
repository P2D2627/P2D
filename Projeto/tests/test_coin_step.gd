# Checks the coin steps of the greed room: landing takes the coin, the step falls, and comes back bare.
extends "res://tests/support/player_test.gd"

const ROOM_SCENE: PackedScene = preload("res://scenes/levels/greed_room/greed_room.tscn")
## How high over the step he is dropped from, in px.
const DROP_HEIGHT: float = 150.0
## Frames past a time, for the step to answer.
const SPARE_FRAMES: int = 5


func _initialize() -> void:
	var ledger: CoinLedger = (root.get_node(^"GameState") as GameProgress).ledger
	ledger.reset()
	var room: Node = ROOM_SCENE.instantiate()
	root.add_child(room)
	await wait_frames(2)
	var player: Player = room.get_node(^"Player") as Player
	var step: CollapsingPlatform = room.get_node(^"CoinSteps/Step1") as CollapsingPlatform
	var coin: Coin = room.get_node(^"Coins/StepCoin1") as Coin
	var value: int = coin.value
	player.global_position = coin.global_position - Vector2(0.0, DROP_HEIGHT)
	player.velocity = Vector2.ZERO
	var landed: bool = await wait_until(func() -> bool: return step.get_phase() != CollapsingPlatform.Phase.STILL)

	var results: Array[bool] = []
	results.append(report(landed and not is_instance_valid(coin) and ledger.man_total() == value,
			"Landed on the step: blinking %s, coin taken, he holds %d" % [landed, ledger.man_total()]))
	await wait_frames(roundi(step.collapse_time * Engine.physics_ticks_per_second) + SPARE_FRAMES)
	results.append(report(step.get_phase() == CollapsingPlatform.Phase.GONE,
			"%.1f s after landing the step is gone" % step.collapse_time))
	await wait_frames(roundi(step.come_back_time * Engine.physics_ticks_per_second) + SPARE_FRAMES)
	results.append(report(step.get_phase() != CollapsingPlatform.Phase.GONE
			and room.get_node_or_null(^"Coins/StepCoin1") == null and ledger.man_total() == value,
			"%.1f s later it is back, with no coin, and he still holds %d" % [step.come_back_time, ledger.man_total()]))
	room.queue_free()
	await physics_frame
	finish(results)
