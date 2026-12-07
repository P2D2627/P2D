@tool
class_name TollGate
extends GateUnlocker

## A gate unlocker of level 3 that opens for coins: E by it, Mammon counts, then its gates open.

## He pressed E without the price; total is what he holds.
signal short_of(total: int, price: int)
## He paid, and its gates start to open.
signal paid

const CoinCounter := preload("res://scenes/screens/coin_counter/coin_counter.gd")
## The offers a phase toll N weighs on his record: stolen coins, and stolen with clean ones.
const TOLL_OFFER: String = "greed_toll_%d"
const BOTH_OFFER: String = "greed_both_%d"
## Keeping the change of phase toll N.
const CHANGE_OFFER: String = "greed_change_%d"
## Name of its hold on him while Mammon asks about the change.
const CHANGE_SOURCE: StringName = &"toll_change"
## Every toll of the level, for an imp to ask whether a press of the key pays one.
const GROUP: StringName = &"toll_gates"

## The phase of the level it closes, 1 to 3: how he got his coins there and its offers.
@export_range(1, 3) var phase: int = 1
@export_range(0, 1000000, 500) var price: int = 10000
## Seconds Mammon counts while he stays by it, crucifix down.
@export_range(0.0, 3.0, 0.05, "suffix:s") var pay_time: float = 1.0
## The toll between two phases: takes every coin. A cheap gate takes the price and gives the change.
@export var phase_gate: bool = true
## Marked once paid, and its gates stay open; an empty one is not remembered.
@export var paid_event: StringName = &""

@export_group("Change")
## Mammon's lines; with none, a phase toll takes every coin without asking.
@export var dialogue_resource: DialogueResource
@export var balloon_scene: PackedScene
## Where Mammon asks whether he keeps the change, when he holds more than the price.
@export var change_cue: String = "toll_change"
## Advances the lines, and skips the typing of one.
@export var next_action: StringName = &"jump"

## Physics frames left of the count; below 0 while nobody pays.
var _count_frames: int = -1
var _ledger: CoinLedger
var _progress: GameProgress
var _offers: GameOffers
var _crucifix: Crucifix
var _player: Player
## True while Mammon asks about the change.
var _asking: bool = false
## His answer: true when he keeps the change.
var _keeps_change: bool = false

@onready var _use_text: Label = $UseKey/UseText


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)
	_progress = get_node(^"/root/GameState") as GameProgress
	_ledger = _progress.ledger
	_offers = get_node(^"/root/Offers") as GameOffers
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
	if _is_activated or _asking or _count_frames >= 0 or _crucifix_up():
		return
	var total: int = _ledger.man_total()
	if total < price:
		_use_text.text = "%s / %s" % [CoinCounter.grouped(total), CoinCounter.grouped(price)]
		short_of.emit(total, price)
		return
	_count_frames = roundi(pay_time * Engine.physics_ticks_per_second)


func is_counting() -> bool:
	return _count_frames >= 0


## True while a press of the key by it pays it, or it is already being paid: before an imp's bag, the toll he can pay comes first.
func takes_the_press() -> bool:
	return _player_near and not _is_activated \
			and (_asking or is_counting() or (_ledger.man_total() >= price and not _crucifix_up()))


func is_asking() -> bool:
	return _asking


## For the lines: the price and what he holds over it, written as the tolls are.
func price_text() -> String:
	return CoinCounter.grouped(price)


func change_text() -> String:
	return CoinCounter.grouped(_ledger.man_total() - price)


## For the lines: Mammon offers the change, then he keeps it or gives it.
func offer_change() -> void:
	_offers.present(_change_offer())


func keep_the_change() -> void:
	_keeps_change = true
	_offers.accept(_change_offer())


func give_the_change() -> void:
	_keeps_change = false
	_offers.refuse(_change_offer())


func _pay() -> void:
	_keeps_change = not phase_gate
	if phase_gate and _ledger.man_total() > price and dialogue_resource != null:
		if not await _ask_about_change():
			return
	if not _ledger.pay(price, _keeps_change):
		return
	if phase_gate:
		_judge()
		_ledger.phase = phase + 1
	if not paid_event.is_empty():
		_progress.mark_event(paid_event)
	paid.emit()
	super.activate()


## Mammon's judgement on how he got his coins in its phase: only off the floor refuses the toll's offer,
## from imps takes it, both ways take one more.
func _judge() -> void:
	var sources: int = _ledger.sources(phase)
	var toll: StringName = StringName(TOLL_OFFER % phase)
	if (sources & CoinLedger.STOLEN) == 0:
		_offers.refuse(toll)
		return
	_offers.accept(toll)
	if (sources & CoinLedger.CLEAN) != 0:
		_offers.accept(StringName(BOTH_OFFER % phase))


## Holds him while Mammon asks about the change; false if the toll is gone by the end.
func _ask_about_change() -> bool:
	_asking = true
	var solo: SoloTalk = SoloTalk.new(self, _player, _crucifix, CHANGE_SOURCE)
	solo.hold()
	var here: bool = await solo.talk(balloon_scene, dialogue_resource, change_cue, next_action, [self])
	if here:
		here = await solo.let_go()
	_asking = false
	return here


func _change_offer() -> StringName:
	return StringName(CHANGE_OFFER % phase)


func _crucifix_up() -> bool:
	return is_instance_valid(_crucifix) and _crucifix.is_raised()


func _show_price() -> void:
	_use_text.text = CoinCounter.grouped(price)


func _on_man_came(body: Node2D) -> void:
	if body is Player:
		_player = body as Player
		_crucifix = body.get_node_or_null(^"Crucifix") as Crucifix


func _on_man_left(body: Node2D) -> void:
	if body is Player:
		_count_frames = -1
		_show_price()
