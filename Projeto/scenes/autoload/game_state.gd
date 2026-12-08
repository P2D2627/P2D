class_name GameProgress
extends Node

## What a run of the game has reached and must outlive the phases, as the autoload GameState.

## He was given the upgrade id, with the crucifix already taken away if it was his first.
signal upgrade_granted(id: StringName)

const DEFAULT_PLAYER_NAME: String = "..."
const CRUCIFIX_RAISED: StringName = &"crucifix_raised"

## The man's name in the lines.
var player_name: String = DEFAULT_PLAYER_NAME
## True from a new game, which Main sets, until the end of his lines in the level's opening.
var opening_due: bool = false
## False once the crucifix is lost for good: the next levels start without it.
var has_crucifix: bool = true
## The id of the ArrivalPoint where he comes into the phase, as after a shortcut.
var arrival_point: StringName = &""
## Who holds each coin of level 3.
var ledger: CoinLedger = CoinLedger.new()

## The events that happened, each once.
var _events: Array[StringName] = []
## The upgrades he accepted, each once, in the order he took them.
var _upgrades: Array[StringName] = []

@onready var _moral: GameMoral = get_node(^"/root/Moral") as GameMoral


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
	upgrade_granted.emit(id)


func has_upgrade(id: StringName) -> bool:
	return _upgrades.has(id)


func count_powers() -> int:
	return (1 if has_crucifix else 0) + _upgrades.size()


## Back to the start of a new game, moral record included.
func reset() -> void:
	player_name = DEFAULT_PLAYER_NAME
	opening_due = false
	has_crucifix = true
	arrival_point = &""
	_events.clear()
	_upgrades.clear()
	ledger.reset()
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
		"opening_due": opening_due,
		"has_crucifix": has_crucifix,
		"arrival_point": String(arrival_point),
		"events": events,
		"upgrades": upgrades,
		"coins": ledger.to_save(),
		"moral": _moral.to_save(),
	}


## Puts back what to_save() gave.
func from_save(data: Dictionary) -> void:
	reset()
	var saved_name: Variant = data.get("player_name")
	if saved_name is String:
		player_name = saved_name
	var saved_opening: Variant = data.get("opening_due")
	if saved_opening is bool:
		opening_due = saved_opening
	var saved_crucifix: Variant = data.get("has_crucifix")
	if saved_crucifix is bool:
		has_crucifix = saved_crucifix
	var saved_arrival: Variant = data.get("arrival_point")
	if saved_arrival is String:
		arrival_point = StringName(saved_arrival)
	var saved_events: Variant = data.get("events")
	if saved_events is PackedStringArray:
		for event: String in saved_events:
			mark_event(StringName(event))
	var saved_upgrades: Variant = data.get("upgrades")
	if saved_upgrades is PackedStringArray:
		for upgrade: String in saved_upgrades:
			_upgrades.append(StringName(upgrade))
	var saved_coins: Variant = data.get("coins")
	if saved_coins is Dictionary:
		ledger.from_save(saved_coins)
	var saved_moral: Variant = data.get("moral")
	if saved_moral is Dictionary:
		_moral.from_save(saved_moral)
