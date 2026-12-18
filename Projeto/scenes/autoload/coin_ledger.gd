class_name CoinLedger
extends RefCounted

## His money in level 3 as one balance, like a card, with what each imp holds and the coins already picked up.

## His balance changed; total is what he holds now.
signal changed(total: int)
## Money came to him in the phase of that number, which has now been taken in the ways of sources.
signal taken(of_phase: int, sources: int)

## How he got his money, as bits: off the floor, or from an imp.
const CLEAN: int = 1
const STOLEN: int = 2

## The phase he is in, 1 to 3: a phase toll paid moves him on.
var phase: int = 1
## What each phase's toll costs, phase 1's first, as the level sets them: Mammon's lines say them.
var toll_prices: Array[int] = []

var _balance: int = 0
## The level's coins he picked up, which stay gone.
var _picked: Dictionary[StringName, bool] = {}
## What each imp holds.
var _purses: Dictionary[StringName, int] = {}
## By phase, how he got the money he took there.
var _taken: Dictionary[int, int] = {}


## For the lines: the price of phase's toll in words, "twelve thousand", with a capital to start a line.
func price_words(of_phase: int, opening: bool = false) -> String:
	if of_phase < 1 or of_phase > toll_prices.size():
		return "?"
	var price: int = toll_prices[of_phase - 1]
	var thousands: int = floori(price / 1000.0)
	var words: String = NumberWords.spell(price)
	if price >= 1000 and price % 1000 == 0 and thousands <= NumberWords.MOST_IN_WORDS:
		words = NumberWords.spell(thousands) + " thousand"
	return words.left(1).to_upper() + words.substr(1) if opening else words


## He picks up the level's coin id, worth value, once; stolen when an imp dropped it.
func pick(id: StringName, value: int, stolen: bool) -> void:
	if _picked.has(id):
		return
	_picked[id] = true
	receive(value, stolen)


## Money comes to him, and his phase learns how: stolen when it came from an imp.
func receive(value: int, stolen: bool) -> void:
	_balance += value
	_taken[phase] = _taken.get(phase, 0) | (STOLEN if stolen else CLEAN)
	changed.emit(_balance)
	taken.emit(phase, _taken[phase])


func was_picked(id: StringName) -> bool:
	return _picked.has(id)


func man_total() -> int:
	return _balance


## The imp takes up to amount from him into its purse: what it got.
func snatch(imp: StringName, amount: int) -> int:
	var got: int = mini(amount, _balance)
	_balance -= got
	_purses[imp] = purse_of(imp) + got
	changed.emit(_balance)
	return got


func purse_of(imp: StringName) -> int:
	return _purses.get(imp, 0)


## The imp's purse starts with its bag, unless the ledger already knows what it holds.
func open_purse(imp: StringName, bag: int) -> void:
	if not _purses.has(imp):
		_purses[imp] = bag


## Takes everything out of the imp's purse: what it held.
func empty_purse(imp: StringName) -> int:
	var held: int = purse_of(imp)
	_purses[imp] = 0
	return held


## One imp robs another: up to amount from the robbed one's purse into the thief's. What it took.
func pass_purse(robbed: StringName, thief: StringName, amount: int) -> int:
	var got: int = mini(amount, purse_of(robbed))
	_purses[robbed] = purse_of(robbed) - got
	_purses[thief] = purse_of(thief) + got
	return got


## CLEAN and STOLEN bits of how he got the money he took in the phase of that number.
func sources(of_phase: int) -> int:
	return _taken.get(of_phase, 0)


## Pays price: all he holds, or only the price when he keeps the change.
func pay(price: int, keep_change: bool) -> bool:
	if _balance < price:
		return false
	_balance = _balance - price if keep_change else 0
	changed.emit(_balance)
	return true


## He loses all he holds; the coins and purses whose names start with one of names are as at first.
func start_over(names: PackedStringArray) -> void:
	for starts_with: String in names:
		for id: StringName in _picked.keys():
			if String(id).begins_with(starts_with):
				_picked.erase(id)
		for imp: StringName in _purses.keys():
			if String(imp).begins_with(starts_with):
				_purses.erase(imp)
	_balance = 0
	changed.emit(_balance)


func reset() -> void:
	_balance = 0
	_picked.clear()
	_purses.clear()
	_taken.clear()
	phase = 1
	changed.emit(0)


## His balance, the coins picked up, the imps' purses, his phase and how he got his money, for a save.
func to_save() -> Dictionary:
	var picked: PackedStringArray = []
	for id: StringName in _picked:
		picked.append(String(id))
	var purses: Dictionary = {}
	for imp: StringName in _purses:
		purses[String(imp)] = _purses[imp]
	return {"balance": _balance, "picked": picked, "purses": purses, "phase": phase,
			"taken": _taken.duplicate()}


## Puts back what to_save() gave.
func from_save(data: Dictionary) -> void:
	reset()
	_balance = int(data.get("balance", 0))
	phase = int(data.get("phase", 1))
	var picked: Variant = data.get("picked")
	if picked is PackedStringArray:
		for id: String in picked:
			_picked[StringName(id)] = true
	var purses: Variant = data.get("purses")
	if purses is Dictionary:
		for imp: Variant in purses:
			if imp is String and purses[imp] is int:
				_purses[StringName(imp)] = purses[imp]
	var taken: Variant = data.get("taken")
	if taken is Dictionary:
		for number: Variant in taken:
			if number is int and taken[number] is int:
				_taken[number] = taken[number]
	changed.emit(_balance)
