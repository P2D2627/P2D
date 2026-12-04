# Checks the coin of level 3: taken by walking over it, once, and gone while someone holds it.
extends "res://tests/support/player_test.gd"

const COIN_SCENE: PackedScene = preload("res://scenes/objects/coins/coin.tscn")
const FLOOR_Y: float = 500.0
## Where the coin floats: half a tile over the floor, where his body passes.
const COIN_HEIGHT: float = 24.0

var _ledger: CoinLedger


func _initialize() -> void:
	_ledger = (root.get_node(^"GameState") as GameProgress).ledger
	make_platform(-2000.0, 2000.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _walking_over_a_coin_takes_it_once())
	results.append(await _a_coin_someone_holds_is_not_there())
	results.append(await _a_dropped_coin_comes_in_stolen())
	finish(results)


func _walking_over_a_coin_takes_it_once() -> bool:
	_ledger.reset()
	var player: Player = await spawn_on_floor(Vector2(0.0, FLOOR_Y))
	var coin: Coin = _add_coin(&"floor_coin", Vector2(0.0, FLOOR_Y - COIN_HEIGHT), 2500, false)
	await wait_frames(5)
	var gone: bool = not is_instance_valid(coin)
	await remove_player(player)
	return report(gone and _ledger.man_total() == 2500 and _ledger.owner_of(&"floor_coin") == CoinLedger.MAN,
			"Standing on a 2500 coin: gone %s, he holds %d" % [gone, _ledger.man_total()])


func _a_coin_someone_holds_is_not_there() -> bool:
	_ledger.reset()
	_ledger.give_to_imp(&"held_coin", 1000, &"imp_a")
	var coin: Coin = _add_coin(&"held_coin", Vector2(500.0, FLOOR_Y - COIN_HEIGHT), 1000, false)
	await wait_frames(2)
	return report(not is_instance_valid(coin) and _ledger.man_total() == 0,
			"A coin the imp holds, put in the level: still there %s" % is_instance_valid(coin))


func _a_dropped_coin_comes_in_stolen() -> bool:
	_ledger.reset()
	var player: Player = await spawn_on_floor(Vector2(-500.0, FLOOR_Y))
	_add_coin(&"dropped_coin", Vector2(-500.0, FLOOR_Y - COIN_HEIGHT), 1000, true)
	await wait_frames(5)
	await remove_player(player)
	return report(_ledger.sources(1) == CoinLedger.STOLEN,
			"A coin an imp dropped, taken: sources %d" % _ledger.sources(1))


func _add_coin(id: StringName, at: Vector2, value: int, stolen: bool) -> Coin:
	var coin: Coin = COIN_SCENE.instantiate() as Coin
	coin.id = id
	coin.value = value
	coin.stolen = stolen
	coin.position = at
	root.add_child(coin)
	return coin
