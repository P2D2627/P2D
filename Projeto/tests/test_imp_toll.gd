# Checks the key by a toll and an imp's back at once: the toll he can pay takes it; short of the price, he robs the imp.
extends "res://tests/test_toll_gate.gd"

const IMP_SCENE: PackedScene = preload("res://scenes/characters/demon/imp/imp.tscn")
## Where the imp counts, facing right: the man by the toll stands behind its back.
const IMP_X: float = 50.0


func _initialize() -> void:
	_state = root.get_node(^"GameState") as GameProgress
	_ledger = _state.ledger
	make_platform(-3000.0, 3000.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _with_the_price_the_toll_takes_the_key())
	results.append(await _short_of_the_price_he_robs_the_imp())
	finish(results)


func _with_the_price_the_toll_takes_the_key() -> bool:
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [5000, 5000])
	var imp: Imp = await _add_imp()
	await _press_use()
	var toll: TollGate = parts[1]
	var passed: bool = toll.is_counting() and imp.get_state() == Imp.State.COUNT \
			and _ledger.purse_of(_imp_id(imp)) == imp.stats.bag
	var report_text: String = "He holds the 10 000 price: the toll counts %s, the imp still counts %s with its bag %d" \
			% [toll.is_counting(), Imp.State.keys()[imp.get_state()], _ledger.purse_of(_imp_id(imp))]
	imp.queue_free()
	await _tear_down(parts)
	return report(passed, report_text)


func _short_of_the_price_he_robs_the_imp() -> bool:
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [5000])
	var imp: Imp = await _add_imp()
	await _press_use()
	var toll: TollGate = parts[1]
	var passed: bool = not toll.is_counting() and imp.get_state() == Imp.State.ROBBED \
			and _ledger.man_total() == 5000 + imp.stats.bag
	var report_text: String = "He holds 5 000 of 10 000: the toll counts %s, the imp %s, he holds %d" \
			% [toll.is_counting(), Imp.State.keys()[imp.get_state()], _ledger.man_total()]
	imp.queue_free()
	await _tear_down(parts)
	return report(passed, report_text)


## An imp counting a long while, facing right, its back to the man by the toll.
func _add_imp() -> Imp:
	var imp: Imp = IMP_SCENE.instantiate() as Imp
	# Headless nothing is drawn, so its on-screen switch would keep it stopped.
	imp.get_node(^"OnScreen").free()
	imp.stats = imp.stats.duplicate() as ImpStats
	imp.stats.count_time_min = 10.0
	imp.stats.count_time_max = 10.0
	imp.stats.patrol_width = 0.0
	imp.position = Vector2(IMP_X, FLOOR_Y)
	root.add_child(imp)
	await wait_frames(2)
	return imp


func _press_use() -> void:
	Input.action_press(&"interact")
	await wait_frames(2)
	Input.action_release(&"interact")
	await physics_frame


## The name of the imp's purse in the ledger, as the imp makes it.
func _imp_id(imp: Imp) -> StringName:
	return StringName(str(imp.get_path()))
