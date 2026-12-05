class_name CoinLedger
extends RefCounted

## Who holds each coin of level 3, with no nodes: the man, an imp, or nobody once it is spent.

## His coins changed; total is what he holds now.
signal changed(total: int)

const MAN: StringName = &"man"
const SPENT: StringName = &"spent"
## How he got his coins, as bits: off the floor, or from an imp.
const CLEAN: int = 1
const STOLEN: int = 2

## The phase he is in, 1 to 3: a phase toll paid moves him on.
var phase: int = 1

## Each known coin's holder and value.
var _owner: Dictionary[StringName, StringName] = {}
var _value: Dictionary[StringName, int] = {}
## His coins, oldest first.
var _man: Array[StringName] = []
## By phase, how he got the coins he took there.
var _taken: Dictionary[int, int] = {}


## The coin id goes to him, and his phase learns how: stolen when it came from an imp.
func give_to_man(id: StringName, value: int, stolen: bool) -> void:
	if _owner.get(id) == MAN:
		return
	_owner[id] = MAN
	_value[id] = value
	_man.append(id)
	_taken[phase] = _taken.get(phase, 0) | (STOLEN if stolen else CLEAN)
	changed.emit(man_total())


## The coin id goes to the imp, from his hand or as part of its own bag.
func give_to_imp(id: StringName, value: int, imp: StringName) -> void:
	var was_his: bool = _man.has(id)
	_man.erase(id)
	_owner[id] = imp
	_value[id] = value
	if was_his:
		changed.emit(man_total())


## Takes his last coin away, for an imp: its id, or empty when he has none.
func take_last_from_man() -> StringName:
	if _man.is_empty():
		return &""
	var id: StringName = _man.pop_back()
	_owner.erase(id)
	changed.emit(man_total())
	return id


## The holder of id: MAN, SPENT, an imp, or empty while it lies where the level put it.
func owner_of(id: StringName) -> StringName:
	return _owner.get(id, &"")


func value_of(id: StringName) -> int:
	return _value.get(id, 0)


func man_total() -> int:
	var total: int = 0
	for id: StringName in _man:
		total += _value[id]
	return total


func imp_coins(imp: StringName) -> Array[StringName]:
	var coins: Array[StringName] = []
	for id: StringName in _owner:
		if _owner[id] == imp:
			coins.append(id)
	return coins


## CLEAN and STOLEN bits of how he got the coins he took in the phase of that number.
func sources(of_phase: int) -> int:
	return _taken.get(of_phase, 0)


## Pays price, oldest coins first; all of them unless he keeps the change.
func pay(price: int, keep_change: bool) -> bool:
	if man_total() < price:
		return false
	var paid: int = 0
	while not _man.is_empty() and (not keep_change or paid < price):
		var id: StringName = _man.pop_front()
		paid += _value[id]
		_owner[id] = SPENT
	changed.emit(man_total())
	return true


func reset() -> void:
	_owner.clear()
	_value.clear()
	_man.clear()
	_taken.clear()
	phase = 1
	changed.emit(0)


## Every coin's holder, his phase and how he got his coins, as plain values a save can keep.
func to_save() -> Dictionary:
	var coins: Dictionary = {}
	for id: StringName in _owner:
		coins[String(id)] = [String(_owner[id]), _value[id]]
	var man: PackedStringArray = []
	for id: StringName in _man:
		man.append(String(id))
	return {"coins": coins, "man": man, "phase": phase, "taken": _taken.duplicate()}


## Puts back what to_save() gave.
func from_save(data: Dictionary) -> void:
	reset()
	var coins: Variant = data.get("coins")
	if coins is Dictionary:
		for id: Variant in coins:
			var entry: Variant = coins[id]
			if id is String and entry is Array and entry.size() == 2:
				_owner[StringName(id)] = StringName(entry[0])
				_value[StringName(id)] = int(entry[1])
	var man: Variant = data.get("man")
	if man is PackedStringArray:
		for id: String in man:
			if _owner.get(StringName(id)) == MAN:
				_man.append(StringName(id))
	phase = int(data.get("phase", 1))
	var taken: Variant = data.get("taken")
	if taken is Dictionary:
		for number: Variant in taken:
			if number is int and taken[number] is int:
				_taken[number] = taken[number]
	changed.emit(man_total())
