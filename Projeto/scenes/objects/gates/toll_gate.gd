@tool
class_name TollGate
extends GateUnlocker

## A gate unlocker of level 3 that opens for coins: E by it, Mammon counts, then its gates open.

## He pressed E without the price; total is what he holds.
signal short_of(total: int, price: int)
## He paid, and its gates start to open.
signal paid

const CoinCounter := preload("res://scenes/screens/coin_counter/coin_counter.gd")

## The level's area it stands in, 1 to 3, for where his coins came from.
@export_range(1, 3) var area: int = 1
@export_range(0, 1000000, 500) var price: int = 10000
## Seconds Mammon counts while he stays by it, crucifix down.
@export_range(0.0, 3.0, 0.05, "suffix:s") var pay_time: float = 1.0
## The toll between two phases: takes every coin. A cheap gate takes the price and gives the change.
@export var phase_gate: bool = true
## Marked once paid, and its gates stay open; an empty one is not remembered.
@export var paid_event: StringName = &""

## Physics frames left of the count; below 0 while nobody pays.
var _count_frames: int = -1
var _ledger: CoinLedger
var _progress: GameProgress
var _crucifix: Crucifix

@onready var _use_text: Label = $UseKey/UseText


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	_ledger = (get_node(^"/root/GameState") as GameProgress).ledger
	_progress = get_node(^"/root/GameState") as GameProgress
	_use_area.body_entered.connect(_on_man_came)
	_use_area.body_exited.connect(_on_man_left)
	_show_price()
	if not paid_event.is_empty() and _progress.has_event(paid_event):
		_is_activated = true
		_show_state()
		for gate: Gate in gates:
			gate.open_now()


func _physics_process(delta: float) -> void:
	if _count_frames < 0:
		super._physics_process(delta)
		return
	if not _player_near or _ledger.man_total() < price or _crucifix_up():
		_count_frames = -1
		return
	_count_frames -= 1
	if _count_frames <= 0:
		_count_frames = -1
		_pay()


## His press of E: starts Mammon's count, if he has the price and his hands are free.
func activate() -> void:
	if _is_activated or _count_frames >= 0 or _crucifix_up():
		return
	var total: int = _ledger.man_total()
	if total < price:
		_use_text.text = "%s / %s" % [CoinCounter.grouped(total), CoinCounter.grouped(price)]
		short_of.emit(total, price)
		return
	_count_frames = roundi(pay_time * Engine.physics_ticks_per_second)


func is_counting() -> bool:
	return _count_frames >= 0


func _pay() -> void:
	if not _ledger.pay(price, area, not phase_gate):
		return
	if not paid_event.is_empty():
		_progress.mark_event(paid_event)
	paid.emit()
	super.activate()


func _crucifix_up() -> bool:
	return is_instance_valid(_crucifix) and _crucifix.is_raised()


func _show_price() -> void:
	_use_text.text = CoinCounter.grouped(price)


func _on_man_came(body: Node2D) -> void:
	if body is Player:
		_crucifix = body.get_node_or_null(^"Crucifix") as Crucifix


func _on_man_left(body: Node2D) -> void:
	if body is Player:
		_count_frames = -1
		_show_price()
