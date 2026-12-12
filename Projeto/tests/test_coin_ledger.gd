# Checks CoinLedger on its own, without the autoload or any level.
extends "res://tests/support/player_test.gd"

const IMP: StringName = &"imp_a"


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(_a_coin_is_picked_up_once())
	results.append(_paying_takes_everything_without_the_change())
	results.append(_keeping_the_change_takes_only_the_price())
	results.append(_short_of_the_price_pays_nothing())
	results.append(_sources_say_clean_stolen_or_both())
	results.append(_what_he_took_counts_for_its_phase_even_once_spent())
	results.append(_an_imp_snatches_at_most_what_he_holds())
	results.append(_a_purse_opens_once_and_empties())
	results.append(_a_save_brings_everything_back())
	finish(results)


func _a_coin_is_picked_up_once() -> bool:
	var ledger: CoinLedger = CoinLedger.new()
	ledger.pick(&"c1", 1000, false)
	ledger.pick(&"c2", 1000, false)
	ledger.pick(&"c1", 1000, false)
	return report(ledger.man_total() == 2000 and ledger.was_picked(&"c1") and not ledger.was_picked(&"c9"),
			"Two coins, one picked twice: %d" % ledger.man_total())


func _paying_takes_everything_without_the_change() -> bool:
	var ledger: CoinLedger = _man_with(3000)
	var paid: bool = ledger.pay(2000, false)
	return report(paid and ledger.man_total() == 0,
			"Paying 2000 with 3000, giving the change: paid %s, left %d" % [paid, ledger.man_total()])


func _keeping_the_change_takes_only_the_price() -> bool:
	var ledger: CoinLedger = _man_with(26000)
	var paid: bool = ledger.pay(2000, true)
	return report(paid and ledger.man_total() == 24000,
			"Paying 2000 with 26 000, keeping the change: left %d" % ledger.man_total())


func _short_of_the_price_pays_nothing() -> bool:
	var ledger: CoinLedger = _man_with(1000)
	var paid: bool = ledger.pay(2000, false)
	return report(not paid and ledger.man_total() == 1000,
			"Paying 2000 with 1000: paid %s, left %d" % [paid, ledger.man_total()])


func _sources_say_clean_stolen_or_both() -> bool:
	var clean: CoinLedger = _man_with(1000)
	var stolen: CoinLedger = CoinLedger.new()
	stolen.receive(1000, true)
	var both: CoinLedger = _man_with(1000)
	both.receive(1000, true)
	return report(clean.sources(1) == CoinLedger.CLEAN and stolen.sources(1) == CoinLedger.STOLEN
			and both.sources(1) == CoinLedger.CLEAN | CoinLedger.STOLEN
			and CoinLedger.new().sources(1) == 0,
			"Sources: clean %d, stolen %d, both %d" % [clean.sources(1), stolen.sources(1), both.sources(1)])


func _what_he_took_counts_for_its_phase_even_once_spent() -> bool:
	var ledger: CoinLedger = CoinLedger.new()
	ledger.receive(1000, true)
	ledger.pay(1000, true)
	ledger.phase = 2
	ledger.receive(1000, false)
	return report(ledger.sources(1) == CoinLedger.STOLEN and ledger.sources(2) == CoinLedger.CLEAN,
			"Stolen money spent in phase 1, then clean money in phase 2: phase 1 %d, phase 2 %d"
			% [ledger.sources(1), ledger.sources(2)])


func _an_imp_snatches_at_most_what_he_holds() -> bool:
	var ledger: CoinLedger = _man_with(1500)
	var first: int = ledger.snatch(IMP, 1000)
	var second: int = ledger.snatch(IMP, 1000)
	return report(first == 1000 and second == 500 and ledger.man_total() == 0 and ledger.purse_of(IMP) == 1500
			and CoinLedger.new().snatch(IMP, 1000) == 0,
			"Two snatches of 1000 from 1500: got %d and %d, the imp holds %d"
			% [first, second, ledger.purse_of(IMP)])


func _a_purse_opens_once_and_empties() -> bool:
	var ledger: CoinLedger = CoinLedger.new()
	ledger.open_purse(IMP, 5000)
	ledger.open_purse(IMP, 9000)
	var opened: int = ledger.purse_of(IMP)
	var taken: int = ledger.empty_purse(IMP)
	ledger.open_purse(IMP, 5000)
	return report(opened == 5000 and taken == 5000 and ledger.purse_of(IMP) == 0,
			"A purse opened with 5000, then 9000: holds %d, emptied of %d, opened again holds %d"
			% [opened, taken, ledger.purse_of(IMP)])


func _a_save_brings_everything_back() -> bool:
	var ledger: CoinLedger = _man_with(3500)
	ledger.pick(&"c1", 1000, false)
	ledger.receive(5000, true)
	ledger.snatch(IMP, 2500)
	ledger.pay(1000, true)
	ledger.phase = 2
	var file: ConfigFile = ConfigFile.new()
	file.set_value("run", "coins", ledger.to_save())
	var copy: ConfigFile = ConfigFile.new()
	copy.parse(file.encode_to_text())
	var back: CoinLedger = CoinLedger.new()
	back.from_save(copy.get_value("run", "coins"))
	return report(back.man_total() == ledger.man_total() and back.was_picked(&"c1")
			and back.purse_of(IMP) == 2500 and back.sources(1) == ledger.sources(1) and back.phase == 2,
			"Through a save: %d held (was %d), c1 picked %s, the imp's %d"
			% [back.man_total(), ledger.man_total(), back.was_picked(&"c1"), back.purse_of(IMP)])


## A ledger where he took balance off the floor.
func _man_with(balance: int) -> CoinLedger:
	var ledger: CoinLedger = CoinLedger.new()
	ledger.receive(balance, false)
	return ledger
