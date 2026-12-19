# Checks the coin of level 3: taken by walking over it, once, and gone while someone holds it.
extends "res://tests/support/player_test.gd"

const COIN_SCENE: PackedScene = preload("res://scenes/objects/coins/coin.tscn")
const FLOOR_Y: float = 500.0
## Where the coin floats: half a tile over the floor, where his body passes.
const COIN_HEIGHT: float = 24.0
const PICKUP_SOUND: AudioStream = preload("res://assets/audio/sfx/coins/coin_pickup.wav")

var _ledger: CoinLedger


func _initialize() -> void:
	_ledger = (root.get_node(^"GameState") as GameProgress).ledger
	make_platform(-2000.0, 2000.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _walking_over_a_coin_takes_it_once())
	results.append(await _a_coin_already_picked_is_not_there())
	results.append(await _a_dropped_coin_comes_in_stolen())
	results.append(await _taking_a_coin_plays_its_sound_to_the_end())
	finish(results)


func _walking_over_a_coin_takes_it_once() -> bool:
	_ledger.reset()
	var player: Player = await spawn_on_floor(Vector2(0.0, FLOOR_Y))
	var coin: Coin = _add_coin(&"floor_coin", Vector2(0.0, FLOOR_Y - COIN_HEIGHT), 2500, false)
	await wait_frames(5)
	var gone: bool = not is_instance_valid(coin)
	await remove_player(player)
	return report(gone and _ledger.man_total() == 2500 and _ledger.was_picked(&"floor_coin"),
			"Standing on a 2500 coin: gone %s, he holds %d" % [gone, _ledger.man_total()])


func _a_coin_already_picked_is_not_there() -> bool:
	_ledger.reset()
	_ledger.pick(&"picked_coin", 1000, false)
	var coin: Coin = _add_coin(&"picked_coin", Vector2(500.0, FLOOR_Y - COIN_HEIGHT), 1000, false)
	await wait_frames(2)
	return report(not is_instance_valid(coin) and _ledger.man_total() == 1000,
			"A coin he picked before, put in the level again: still there %s" % is_instance_valid(coin))


func _a_dropped_coin_comes_in_stolen() -> bool:
	_ledger.reset()
	var player: Player = await spawn_on_floor(Vector2(-500.0, FLOOR_Y))
	_add_coin(&"dropped_coin", Vector2(-500.0, FLOOR_Y - COIN_HEIGHT), 1000, true)
	await wait_frames(5)
	await remove_player(player)
	return report(_ledger.sources(1) == CoinLedger.STOLEN,
			"A coin an imp dropped, taken: sources %d" % _ledger.sources(1))


# Headless audio does not advance, so its end is sent by hand: what is checked is that it outlives the coin.
func _taking_a_coin_plays_its_sound_to_the_end() -> bool:
	_ledger.reset()
	for sound: AudioStreamPlayer2D in _pickup_sounds():
		sound.free()
	var player: Player = await spawn_on_floor(Vector2(1000.0, FLOOR_Y))
	var coin: Coin = _add_coin(&"sounding_coin", Vector2(1000.0, FLOOR_Y - COIN_HEIGHT), 1000, false)
	await wait_frames(5)
	var coin_gone: bool = not is_instance_valid(coin)
	var sounds: Array[AudioStreamPlayer2D] = _pickup_sounds()
	var playing: bool = sounds.size() == 1 and sounds[0].playing
	if playing:
		sounds[0].finished.emit()
	await wait_frames(2)
	var left: int = _pickup_sounds().size()
	await remove_player(player)
	return report(coin_gone and playing and left == 0,
			"Taking a coin: coin gone %s, its sound playing on %s, left after it ends %d" % [coin_gone, playing, left])


## The pickup sound players in the tree.
func _pickup_sounds() -> Array[AudioStreamPlayer2D]:
	var found: Array[AudioStreamPlayer2D] = []
	for node: Node in root.find_children("*", "AudioStreamPlayer2D", true, false):
		var sound: AudioStreamPlayer2D = node as AudioStreamPlayer2D
		if sound.stream == PICKUP_SOUND:
			found.append(sound)
	return found


func _add_coin(id: StringName, at: Vector2, value: int, stolen: bool) -> Coin:
	var coin: Coin = COIN_SCENE.instantiate() as Coin
	coin.id = id
	coin.value = value
	coin.stolen = stolen
	coin.position = at
	root.add_child(coin)
	return coin
