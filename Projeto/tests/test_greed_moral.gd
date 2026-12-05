# Checks Mammon's judgement at a phase toll: how he got his coins in its phase weighs on his record.
extends "res://tests/test_toll_gate.gd"

## What each coin is worth: two pay the toll.
const COIN_VALUE: int = 5000

var _moral: GameMoral


func _initialize() -> void:
	_state = root.get_node(^"GameState") as GameProgress
	_ledger = _state.ledger
	_moral = root.get_node(^"Moral") as GameMoral
	(root.get_node(^"Offers") as GameOffers).set_log_path("")
	make_platform(-3000.0, 3000.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _check("Only off the floor", [], false, false, 1))
	results.append(await _check("Only from imps", [true, true], true, false, 0, false))
	results.append(await _check("Both ways", [true], true, true, 0))
	results.append(await _check("Stole one and spent it at a cheap gate, paid with clean ones",
			[true], true, true, 0, true, true))
	results.append(await _dying_after_stealing_forgets_it())
	results.append(await _the_toll_moves_him_to_the_next_phase())
	finish(results)


## Takes the stolen coins (true each), maybe spends them at a cheap gate, then takes two clean ones
## unless told not to, and pays the 10 000 toll.
func _check(what: String, stolen: Array, toll_taken: bool, both_taken: bool, refusals: int,
		clean: bool = true, spend_stolen: bool = false) -> bool:
	_moral.reset()
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [])
	var toll: TollGate = parts[1]
	for index: int in stolen.size():
		_ledger.give_to_man(StringName("bag%d" % index), COIN_VALUE, true)
	if spend_stolen:
		_ledger.pay(stolen.size() * COIN_VALUE, true)
	if clean:
		_give_clean()
	toll.activate()
	await wait_frames(roundi(toll.pay_time * Engine.physics_ticks_per_second) + SPARE_FRAMES)
	var passed: bool = _judged(toll_taken, both_taken, refusals)
	await _tear_down(parts)
	return report(passed, "%s: %s" % [what, _record()])


## Dying sends him back to the save from before he stole: the theft is forgotten with it.
func _dying_after_stealing_forgets_it() -> bool:
	_moral.reset()
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [])
	var toll: TollGate = parts[1]
	var saved_state: Dictionary = _state.to_save()
	var saved_moral: Dictionary = _moral.to_save()
	_ledger.give_to_man(&"bag0", COIN_VALUE, true)
	_state.from_save(saved_state)
	_moral.from_save(saved_moral)
	_give_clean()
	toll.activate()
	await wait_frames(roundi(toll.pay_time * Engine.physics_ticks_per_second) + SPARE_FRAMES)
	var passed: bool = _judged(false, false, 1)
	await _tear_down(parts)
	return report(passed, "Stole, died, came back and took only clean coins: %s" % _record())


func _the_toll_moves_him_to_the_next_phase() -> bool:
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [])
	var toll: TollGate = parts[1]
	_give_clean()
	toll.activate()
	await wait_frames(roundi(toll.pay_time * Engine.physics_ticks_per_second) + SPARE_FRAMES)
	_ledger.give_to_man(&"bag0", COIN_VALUE, true)
	var passed: bool = _ledger.phase == 2 and _ledger.sources(1) == CoinLedger.CLEAN \
			and _ledger.sources(2) == CoinLedger.STOLEN
	await _tear_down(parts)
	return report(passed, "Toll 1 paid, then a theft: phase %d, phase 1 %d, phase 2 %d"
			% [_ledger.phase, _ledger.sources(1), _ledger.sources(2)])


func _give_clean() -> void:
	_ledger.give_to_man(&"floor0", COIN_VALUE, false)
	_ledger.give_to_man(&"floor1", COIN_VALUE, false)


func _judged(toll_taken: bool, both_taken: bool, refusals: int) -> bool:
	return _moral.has_taken(&"greed_toll_1") == toll_taken and _moral.has_taken(&"greed_both_1") == both_taken \
			and _moral.get_refusal_count(&"greed_toll_1") == refusals


func _record() -> String:
	return "toll taken %s, both taken %s, refused %d" % [_moral.has_taken(&"greed_toll_1"),
			_moral.has_taken(&"greed_both_1"), _moral.get_refusal_count(&"greed_toll_1")]
