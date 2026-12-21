# Checks the paid gates of level 3: the phase toll and the cheap gate, on E and Mammon's count.
extends "res://tests/support/player_test.gd"

const TOLL_SCENE: PackedScene = preload("res://scenes/objects/gates/toll_gate.tscn")
const CHEAP_SCENE: PackedScene = preload("res://scenes/objects/gates/cheap_gate.tscn")
const GATE_SCENE: PackedScene = preload("res://scenes/objects/gates/gate.tscn")
const SAVE_POINT_SCRIPT: Script = preload("res://scenes/levels/save_point.gd")
const FLOOR_Y: float = 500.0
## Frames past the count, for the gate to answer.
const SPARE_FRAMES: int = 5

var _state: GameProgress
var _ledger: CoinLedger


func _initialize() -> void:
	_state = root.get_node(^"GameState") as GameProgress
	_ledger = _state.ledger
	make_platform(-3000.0, 3000.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _with_the_price_the_count_opens_it())
	results.append(await _short_of_the_price_it_shows_what_he_has())
	results.append(await _with_the_crucifix_up_nobody_counts())
	results.append(await _in_a_talk_the_key_counts_nothing())
	results.append(await _the_phase_toll_stays_open_past_him())
	results.append(await _the_cheap_gate_takes_the_price_and_gives_the_change())
	results.append(await _a_paid_toll_comes_back_open())
	finish(results)


func _with_the_price_the_count_opens_it() -> bool:
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [5000, 5000])
	var toll: TollGate = parts[1]
	toll.activate()
	var counting: bool = toll.is_counting()
	await wait_frames(roundi(toll.pay_time * Engine.physics_ticks_per_second) + SPARE_FRAMES)
	var passed: bool = counting and parts[2].is_unlocked() and _ledger.man_total() == 0 \
			and _state.has_event(&"test_toll_paid")
	await _tear_down(parts)
	return report(passed, "10 000 toll, he holds 10 000: counted, open, every coin taken, event marked")


func _short_of_the_price_it_shows_what_he_has() -> bool:
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [5000])
	var toll: TollGate = parts[1]
	var said: Array[int] = []
	toll.short_of.connect(func(total: int, _price: int) -> void: said.append(total))
	toll.activate()
	await wait_frames(SPARE_FRAMES)
	var text: String = (toll.get_node(^"UseKey/UseText") as Label).text
	var passed: bool = not toll.is_counting() and not parts[2].is_unlocked() and said == [5000] \
			and text == "5 000 / 10 000" and _ledger.man_total() == 5000
	await _tear_down(parts)
	return report(passed, "10 000 toll, he holds 5 000: shows '%s', gate shut, coins kept" % text)


func _with_the_crucifix_up_nobody_counts() -> bool:
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [10000])
	var player: Player = parts[0]
	var stand_in: StandInInput = put_a_stand_in(player)
	stand_in.crucifix_held = true
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	await wait_until(crucifix.is_raised)
	(parts[1] as TollGate).activate()
	await wait_frames(SPARE_FRAMES)
	var passed: bool = crucifix.is_raised() and not (parts[1] as TollGate).is_counting() \
			and not parts[2].is_unlocked()
	await _tear_down(parts)
	return report(passed, "Crucifix up by the toll: no count, gate shut")


## Held in a talk, his E does not count the toll; let go, it does.
func _in_a_talk_the_key_counts_nothing() -> bool:
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [10000])
	var player: Player = parts[0]
	var toll: TollGate = parts[1]
	player.hold_still()
	Input.action_press(&"interact")
	await wait_frames(SPARE_FRAMES)
	Input.action_release(&"interact")
	await wait_frames(SPARE_FRAMES)
	var held_counts: bool = toll.is_counting() or toll.is_asking() or parts[2].is_unlocked()
	player.let_go()
	Input.action_press(&"interact")
	await wait_frames(SPARE_FRAMES)
	Input.action_release(&"interact")
	var free_counts: bool = toll.is_counting()
	await _tear_down(parts)
	return report(not held_counts and free_counts,
			"Held in a talk, E counts nothing (%s); let go it counts (%s)" % [held_counts, free_counts])


func _the_phase_toll_stays_open_past_him() -> bool:
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [10000])
	var player: Player = parts[0]
	var toll: TollGate = parts[1]
	toll.activate()
	await wait_frames(roundi(toll.pay_time * Engine.physics_ticks_per_second) + SPARE_FRAMES)
	var opened: bool = parts[2].is_unlocked()
	player.global_position = (parts[3] as SavePoint).global_position
	await wait_frames(SPARE_FRAMES)
	var still_open: bool = parts[2].is_unlocked()
	await _tear_down(parts)
	return report(opened and still_open, "Paid, then at the save point past it: opened %s, still open %s"
			% [opened, still_open])


func _the_cheap_gate_takes_the_price_and_gives_the_change() -> bool:
	var parts: Array = await _set_up(CHEAP_SCENE, 2000, [1000, 1000, 1000])
	var player: Player = parts[0]
	var toll: TollGate = parts[1]
	toll.activate()
	await wait_frames(roundi(toll.pay_time * Engine.physics_ticks_per_second) + SPARE_FRAMES)
	player.global_position = (parts[3] as SavePoint).global_position
	await wait_frames(SPARE_FRAMES)
	var passed: bool = parts[2].is_unlocked() and _ledger.man_total() == 1000
	await _tear_down(parts)
	return report(passed, "2 000 cheap gate, he holds 3 000: open after the save point, he keeps %d"
			% _ledger.man_total())


func _a_paid_toll_comes_back_open() -> bool:
	_state.mark_event(&"test_toll_paid")
	var parts: Array = await _set_up(TOLL_SCENE, 10000, [], false)
	var open: bool = parts[2].is_unlocked()
	var passed: bool = open and not (parts[1] as TollGate).is_counting()
	await _tear_down(parts)
	return report(passed, "Phase toll already paid, level loaded again: gate open %s" % open)


## The man on the floor with coins worth values, by a paid gate of scene, a save point past it:
## [player, toll, gate, save point].
func _set_up(scene: PackedScene, price: int, values: Array, unpaid: bool = true) -> Array:
	_ledger.reset()
	if unpaid:
		_state.forget_event(&"test_toll_paid")
	_state.forget_event(&"test_past_toll")
	for index: int in values.size():
		_ledger.receive(values[index], false)
	var player: Player = await spawn_on_floor(Vector2(0.0, FLOOR_Y))
	var gate: Gate = GATE_SCENE.instantiate() as Gate
	gate.position = Vector2(300.0, FLOOR_Y)
	root.add_child(gate)
	var point: SavePoint = _save_point(player)
	var toll: TollGate = scene.instantiate() as TollGate
	var opens: Array[Gate] = [gate]
	toll.gates = opens
	toll.price = price
	toll.paid_event = &"test_toll_paid"
	toll.position = Vector2(0.0, FLOOR_Y)
	root.add_child(toll)
	await wait_frames(2)
	return [player, toll, gate, point]


func _save_point(player: Player) -> SavePoint:
	var point: Area2D = Area2D.new()
	point.set_script(SAVE_POINT_SCRIPT)
	point.collision_layer = 0
	point.collision_mask = 2
	point.position = Vector2(800.0, FLOOR_Y - 100.0)
	point.set("event", &"test_past_toll")
	point.set("player", player)
	var respawn: Marker2D = Marker2D.new()
	point.add_child(respawn)
	point.set("respawn", respawn)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = Vector2(200.0, 200.0)
	shape.shape = rectangle
	point.add_child(shape)
	root.add_child(point)
	return point as SavePoint


func _tear_down(parts: Array) -> void:
	for part: Node in parts:
		part.queue_free()
	await physics_frame
