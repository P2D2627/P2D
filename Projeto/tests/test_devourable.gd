# Checks which demons the stomach can eat, what eating takes away, and the coins an eaten imp drops.
extends "res://tests/support/player_test.gd"

const DOG_SCENE: PackedScene = preload("res://scenes/characters/demon/demon.tscn")
const BIG_DOG_SCENE: PackedScene = preload("res://scenes/characters/demon/big_demon.tscn")
const BIGGEST_DOG_SCENE: PackedScene = preload("res://scenes/characters/demon/biggest_demon.tscn")
const GLUTTON_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/glutton.tscn")
const IMP_SCENE: PackedScene = preload("res://scenes/characters/demon/imp/imp.tscn")
## The devourable layer, 12.
const DEVOURABLE_LAYER: int = 1 << 11
const FLOOR_Y: float = 600.0
const DEMON_X: float = 800.0
## A purse half robbed by another imp.
const HALF_BAG: int = 2500

var _ledger: CoinLedger


func _initialize() -> void:
	make_platform(0.0, 1900.0, FLOOR_Y)
	_ledger = (root.get_node(^"GameState") as GameProgress).ledger
	var results: Array[bool] = []
	results.append(await _only_the_imp_is_edible())
	results.append(await _eating_an_imp_takes_it_away_once())
	results.append(await _an_eaten_imp_drops_its_bag_and_belly_as_stolen_coins())
	results.append(await _a_robbed_imp_drops_what_is_left_and_a_smaller_last_coin())
	results.append(await _the_man_picks_up_a_dropped_coin_as_stolen())
	finish(results)


## The stomach comes at the end of level 2, so for now only level 3's imps can be eaten.
func _only_the_imp_is_edible() -> bool:
	var found: PackedStringArray = []
	var passed: bool = true
	for scene: PackedScene in [IMP_SCENE, DOG_SCENE, BIG_DOG_SCENE, BIGGEST_DOG_SCENE, GLUTTON_SCENE]:
		var demon: Node2D = await _add(scene)
		var devourable: Devourable = demon.get_node_or_null(^"%Devourable") as Devourable
		var edible: bool = devourable != null and devourable.collision_layer == DEVOURABLE_LAYER \
				and devourable.target == demon and not devourable.monitoring \
				and devourable.get_child_count() == 1
		passed = passed and edible == (scene == IMP_SCENE)
		found.append("%s %s" % [demon.name, "edible" if edible else "not edible"])
		demon.queue_free()
	await wait_frames(1)
	return report(passed, "Devourables: %s" % ", ".join(found))


func _eating_an_imp_takes_it_away_once() -> bool:
	_ledger.reset()
	var imp: Node2D = await _add(IMP_SCENE)
	var devourable: Devourable = imp.get_node(^"%Devourable") as Devourable
	var heard: Array[int] = [0]
	devourable.devoured.connect(func() -> void: heard[0] += 1)
	devourable.devour()
	devourable.devour()
	await wait_frames(1)
	var gone: bool = not is_instance_valid(imp)
	_free_coins(_coins())
	return report(heard[0] == 1 and gone, "Imp eaten twice: devoured %d time(s), gone %s" % [heard[0], gone])


## Phase 1: a 5000 bag and 3 belly coins of 1000 give 8 coins of 1000, 40 px apart round its feet.
func _an_eaten_imp_drops_its_bag_and_belly_as_stolen_coins() -> bool:
	_ledger.reset()
	var imp: Imp = await _add(IMP_SCENE) as Imp
	var id: StringName = imp.get_purse_id()
	(imp.get_node(^"%Devourable") as Devourable).devour()
	await wait_frames(1)
	var coins: Array[Coin] = _coins()
	var values: Array[int] = []
	var all_stolen: bool = true
	var middle: float = 0.0
	for coin: Coin in coins:
		values.append(coin.value)
		all_stolen = all_stolen and coin.stolen
		middle += coin.position.x / coins.size()
	var passed: bool = values == [1000, 1000, 1000, 1000, 1000, 1000, 1000, 1000] and all_stolen \
			and absf(middle - DEMON_X) < 0.5 and _ledger.purse_of(id) == 0 and not is_instance_valid(imp)
	_free_coins(coins)
	return report(passed, "Imp eaten: coins %s, all stolen %s, around x %.1f, purse left %d"
			% [values, all_stolen, middle, _ledger.purse_of(id)])


## 2500 left and 3000 in the belly: five coins of 1000 and a last one of 500.
func _a_robbed_imp_drops_what_is_left_and_a_smaller_last_coin() -> bool:
	_ledger.reset()
	var imp: Imp = await _add(IMP_SCENE) as Imp
	_ledger.pass_purse(imp.get_purse_id(), &"thief", imp.stats.bag - HALF_BAG)
	(imp.get_node(^"%Devourable") as Devourable).devour()
	await wait_frames(1)
	var coins: Array[Coin] = _coins()
	var values: Array[int] = []
	for coin: Coin in coins:
		values.append(coin.value)
	_free_coins(coins)
	return report(values == [1000, 1000, 1000, 1000, 1000, 500],
			"Imp with %d left eaten: coins %s" % [HALF_BAG, values])


func _the_man_picks_up_a_dropped_coin_as_stolen() -> bool:
	_ledger.reset()
	var imp: Imp = await _add(IMP_SCENE) as Imp
	(imp.get_node(^"%Devourable") as Devourable).devour()
	await wait_frames(1)
	var coins: Array[Coin] = _coins()
	var first_x: float = coins[0].position.x
	var player: Player = await spawn_on_floor(Vector2(first_x, FLOOR_Y))
	await wait_frames(5)
	var held: int = _ledger.man_total()
	var sources: int = _ledger.sources(_ledger.phase)
	await remove_player(player)
	_free_coins(_coins())
	return report(held >= 1000 and sources == CoinLedger.STOLEN,
			"Man on a dropped coin: holds %d, sources %d (stolen is %d)" % [held, sources, CoinLedger.STOLEN])


func _add(scene: PackedScene) -> Node2D:
	var demon: Node2D = scene.instantiate() as Node2D
	# Headless nothing is drawn, so an on-screen switch would keep it stopped.
	var on_screen: Node = demon.get_node_or_null(^"OnScreen")
	if on_screen != null:
		on_screen.free()
	demon.position = Vector2(DEMON_X, FLOOR_Y)
	root.add_child(demon)
	await wait_frames(2)
	return demon


## The coins in the room, left to right.
func _coins() -> Array[Coin]:
	var coins: Array[Coin] = []
	for child: Node in root.get_children():
		if child is Coin and not child.is_queued_for_deletion():
			coins.append(child as Coin)
	coins.sort_custom(func(a: Coin, b: Coin) -> bool: return a.position.x < b.position.x)
	return coins


func _free_coins(coins: Array[Coin]) -> void:
	for coin: Coin in coins:
		if is_instance_valid(coin):
			coin.queue_free()
