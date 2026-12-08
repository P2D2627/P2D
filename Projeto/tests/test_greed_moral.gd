# Checks Mammon's judgement at a phase toll: how he got his coins in its phase, and the change he keeps.
extends "res://tests/test_toll_gate.gd"

## What each coin is worth: two pay the toll.
const COIN_VALUE: int = 5000

var _moral: GameMoral


func _initialize() -> void:
	_state = root.get_node(^"GameState") as GameProgress
	_ledger = _state.ledger
	_moral = root.get_node(^"Moral") as GameMoral
	(root.get_node(^"Offers") as GameOffers).set_log_path("")
	await process_frame
	make_platform(-3000.0, 3000.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _check("Only off the floor", [], 2, false, false, 1))
	results.append(await _check("Only from imps", [true, true], 0, true, false, 0))
	results.append(await _check("Both ways", [true], 1, true, true, 0))
	results.append(await _check("Stole one and spent it at a cheap gate, paid with clean ones",
			[true], 2, true, true, 0, true))
	results.append(await _dying_after_stealing_forgets_it())
	results.append(await _the_toll_moves_him_to_the_next_phase())
	results.append(await _with_change_mammon_asks(true))
	results.append(await _with_change_mammon_asks(false))
	finish(results)


## Takes the stolen coins (true each), maybe spends them at a cheap gate, takes clean coins, and pays
## the 10 000 toll.
func _check(what: String, stolen: Array, clean: int, toll_taken: bool, both_taken: bool, refusals: int,
		spend_stolen: bool = false) -> bool:
	_moral.reset()
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [])
	for index: int in stolen.size():
		_ledger.receive(COIN_VALUE, true)
	if spend_stolen:
		_ledger.pay(stolen.size() * COIN_VALUE, true)
	_give_clean(clean)
	await _count(parts[1])
	var passed: bool = _judged(toll_taken, both_taken, refusals)
	await _tear_down(parts)
	return report(passed, "%s: %s" % [what, _record()])


## Dying sends him back to the save from before he stole: the theft is forgotten with it.
func _dying_after_stealing_forgets_it() -> bool:
	_moral.reset()
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [])
	var saved_state: Dictionary = _state.to_save()
	var saved_moral: Dictionary = _moral.to_save()
	_ledger.receive(COIN_VALUE, true)
	_state.from_save(saved_state)
	_moral.from_save(saved_moral)
	_give_clean(2)
	await _count(parts[1])
	var passed: bool = _judged(false, false, 1)
	await _tear_down(parts)
	return report(passed, "Stole, died, came back and took only clean coins: %s" % _record())


func _the_toll_moves_him_to_the_next_phase() -> bool:
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [])
	_give_clean(2)
	await _count(parts[1])
	_ledger.receive(COIN_VALUE, true)
	var passed: bool = _ledger.phase == 2 and _ledger.sources(1) == CoinLedger.CLEAN \
			and _ledger.sources(2) == CoinLedger.STOLEN
	await _tear_down(parts)
	return report(passed, "Toll 1 paid, then a theft: phase %d, phase 1 %d, phase 2 %d"
			% [_ledger.phase, _ledger.sources(1), _ledger.sources(2)])


## 15 000 for the 10 000 toll: Mammon holds him and asks, the gate opens only after the answer.
func _with_change_mammon_asks(keeps: bool) -> bool:
	_moral.reset()
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [])
	var toll: TollGate = parts[1]
	_give_clean(3)
	await _count(toll)
	var balloon: DialogueBalloon = _balloon_of(toll)
	var asked: bool = toll.is_asking() and balloon != null and not parts[2].is_unlocked()
	var said: String = ""
	if balloon != null:
		await wait_until(func() -> bool: return balloon.dialogue_line != null)
		said = balloon.dialogue_line.text
		if keeps:
			toll.keep_the_change()
		else:
			toll.give_the_change()
		balloon.queue_free()
	await wait_until(func() -> bool: return not toll.is_asking())
	await wait_frames(SPARE_FRAMES)
	var left: int = _ledger.man_total()
	var passed: bool = asked and said.contains("10 000") and said.contains("5 000") and parts[2].is_unlocked() \
			and left == (COIN_VALUE if keeps else 0) and _moral.has_taken(&"greed_change_1") == keeps \
			and _moral.get_refusal_count(&"greed_change_1") == (0 if keeps else 1)
	await _tear_down(parts)
	return report(passed, "Change, %s: asked %s, Mammon said '%s', he holds %d"
			% ["kept" if keeps else "given", asked, said, left])


## E by the toll, then its count.
func _count(toll: TollGate) -> void:
	toll.activate()
	await wait_frames(roundi(toll.pay_time * Engine.physics_ticks_per_second) + SPARE_FRAMES)


func _balloon_of(toll: TollGate) -> DialogueBalloon:
	for child: Node in toll.get_children():
		if child is DialogueBalloon:
			return child
	return null


func _give_clean(coins: int) -> void:
	for index: int in coins:
		_ledger.receive(COIN_VALUE, false)


func _judged(toll_taken: bool, both_taken: bool, refusals: int) -> bool:
	return _moral.has_taken(&"greed_toll_1") == toll_taken and _moral.has_taken(&"greed_both_1") == both_taken \
			and _moral.get_refusal_count(&"greed_toll_1") == refusals


func _record() -> String:
	return "toll taken %s, both taken %s, refused %d" % [_moral.has_taken(&"greed_toll_1"),
			_moral.has_taken(&"greed_both_1"), _moral.get_refusal_count(&"greed_toll_1")]
