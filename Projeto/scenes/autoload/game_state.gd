class_name GameProgress
extends Node

## What a run of the game has reached and must outlive the phases, as the autoload GameState.

## He was given the upgrade id, with the crucifix already taken away if it was his first.
signal upgrade_granted(id: StringName)
## The crucifix key now uses the upgrade id's power.
signal power_selected(id: StringName)

enum Difficulty {
	EASY,
	NORMAL,
	HARDCORE,
}

const DEFAULT_PLAYER_NAME: String = "..."
const DIFFICULTY_KEYS: PackedStringArray = ["easy", "normal", "hardcore"]
const CRUCIFIX_RAISED: StringName = &"crucifix_raised"
## The offers his money weighs on his record in phase N of level 3: stolen, and stolen with clean.
const STOLEN_OFFER: String = "greed_toll_%d"
const BOTH_OFFER: String = "greed_both_%d"
const OFFERS_PATH: NodePath = ^"/root/Offers"

## The man's name in the lines.
var player_name: String = DEFAULT_PLAYER_NAME
var difficulty: Difficulty = Difficulty.NORMAL
## True from a new game, which Main sets, until the end of his lines in the level's opening.
var opening_due: bool = false
## False once the crucifix is lost for good: the next levels start without it.
var has_crucifix: bool = true
## Where he comes into the phase: an ArrivalPoint, as after a shortcut, or in Easy the last gate.
var arrival_point: StringName = &""
var arrival_spot: Vector2 = Vector2.ZERO
## The upgrade whose power the crucifix key uses; empty with none.
var active_power: StringName = &""
## Who holds each coin of level 3.
var ledger: CoinLedger = CoinLedger.new()
## Level 3's rotation clock, as RotationLimit left it at his last death in the maze; empty for none.
var rotation_clock: Dictionary = {}

## The events that happened, each once.
var _events: Array[StringName] = []
## The upgrades he accepted, each once, in the order he took them.
var _upgrades: Array[StringName] = []

@onready var _moral: GameMoral = get_node(^"/root/Moral") as GameMoral


func _ready() -> void:
	ledger.taken.connect(_on_money_taken)


static func difficulty_key(mode: Difficulty) -> String:
	return DIFFICULTY_KEYS[mode]


static func difficulty_from_key(key: Variant) -> Difficulty:
	if key is String and DIFFICULTY_KEYS.has(key):
		return DIFFICULTY_KEYS.find(key) as Difficulty
	return Difficulty.NORMAL


func has_event(event: StringName) -> bool:
	return _events.has(event)


func mark_event(event: StringName) -> void:
	if not _events.has(event):
		_events.append(event)


## Takes event back, as if it had not happened; only the debug jump to a phase needs to (Level).
func forget_event(event: StringName) -> void:
	_events.erase(event)


func lose_crucifix() -> void:
	has_crucifix = false


## Gives him the upgrade id, once.
func grant_upgrade(id: StringName) -> void:
	if id.is_empty() or _upgrades.has(id):
		return
	_upgrades.append(id)
	if has_crucifix:
		lose_crucifix()
	active_power = id
	upgrade_granted.emit(id)
	power_selected.emit(id)


func has_upgrade(id: StringName) -> bool:
	return _upgrades.has(id)


func count_powers() -> int:
	return (1 if has_crucifix else 0) + _upgrades.size()


## Moves the active power step upgrades on, in the order he took them, round from the last to the first.
func select_power(step: int) -> void:
	if _upgrades.size() < 2 or step == 0:
		return
	var index: int = posmod(_upgrades.find(active_power) + step, _upgrades.size())
	active_power = _upgrades[index]
	power_selected.emit(active_power)


## Back to the start of a new game, moral record included.
func reset() -> void:
	player_name = DEFAULT_PLAYER_NAME
	difficulty = Difficulty.NORMAL
	opening_due = false
	has_crucifix = true
	arrival_point = &""
	arrival_spot = Vector2.ZERO
	_events.clear()
	_upgrades.clear()
	active_power = &""
	ledger.reset()
	rotation_clock = {}
	_moral.reset()


## Everything a save keeps, as plain values.
func to_save() -> Dictionary:
	var events: PackedStringArray = []
	for event: StringName in _events:
		events.append(String(event))
	var upgrades: PackedStringArray = []
	for upgrade: StringName in _upgrades:
		upgrades.append(String(upgrade))
	return {
		"player_name": player_name,
		"difficulty": difficulty_key(difficulty),
		"opening_due": opening_due,
		"has_crucifix": has_crucifix,
		"arrival_point": String(arrival_point),
		"arrival_spot": arrival_spot,
		"events": events,
		"upgrades": upgrades,
		"active_power": String(active_power),
		"coins": ledger.to_save(),
		"rotation_clock": rotation_clock.duplicate(),
		"moral": _moral.to_save(),
	}


## Puts back what to_save() gave.
func from_save(data: Dictionary) -> void:
	reset()
	var saved_name: Variant = data.get("player_name")
	if saved_name is String:
		player_name = saved_name
	difficulty = difficulty_from_key(data.get("difficulty"))
	var saved_opening: Variant = data.get("opening_due")
	if saved_opening is bool:
		opening_due = saved_opening
	var saved_crucifix: Variant = data.get("has_crucifix")
	if saved_crucifix is bool:
		has_crucifix = saved_crucifix
	var saved_arrival: Variant = data.get("arrival_point")
	if saved_arrival is String:
		arrival_point = StringName(saved_arrival)
	var saved_spot: Variant = data.get("arrival_spot")
	if saved_spot is Vector2:
		arrival_spot = saved_spot
	var saved_events: Variant = data.get("events")
	if saved_events is PackedStringArray:
		for event: String in saved_events:
			mark_event(StringName(event))
	var saved_upgrades: Variant = data.get("upgrades")
	if saved_upgrades is PackedStringArray:
		for upgrade: String in saved_upgrades:
			_upgrades.append(StringName(upgrade))
	var saved_power: Variant = data.get("active_power")
	if saved_power is String and _upgrades.has(StringName(saved_power)):
		active_power = StringName(saved_power)
	elif not _upgrades.is_empty():
		active_power = _upgrades.back()
	var saved_coins: Variant = data.get("coins")
	if saved_coins is Dictionary:
		ledger.from_save(saved_coins)
	var saved_clock: Variant = data.get("rotation_clock")
	if saved_clock is Dictionary:
		rotation_clock = saved_clock.duplicate()
	var saved_moral: Variant = data.get("moral")
	if saved_moral is Dictionary:
		_moral.from_save(saved_moral)


## His record weighs his money as he takes it, never at the toll: stolen takes the phase's offer once,
## stolen with clean one more. Clean money weighs nothing.
func _on_money_taken(of_phase: int, sources: int) -> void:
	var offers: GameOffers = get_node_or_null(OFFERS_PATH) as GameOffers
	if offers == null or (sources & CoinLedger.STOLEN) == 0:
		return
	offers.accept(StringName(STOLEN_OFFER % of_phase))
	if (sources & CoinLedger.CLEAN) != 0:
		offers.accept(StringName(BOTH_OFFER % of_phase))
