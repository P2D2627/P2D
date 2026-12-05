# Checks CoinLedger on its own, without the autoload or any level.
extends "res://tests/support/player_test.gd"

const IMP: StringName = &"imp_a"


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(_coins_off_the_floor_add_up_once())
	results.append(_paying_takes_every_coin_without_the_change())
	results.append(_keeping_the_change_pays_oldest_first_and_rounds_up())
	results.append(_short_of_the_price_pays_nothing())
	results.append(_sources_say_clean_stolen_or_both())
	results.append(_what_he_took_counts_for_its_phase_even_once_spent())
	results.append(_a_snatched_coin_goes_to_the_imp_and_comes_back_stolen())
	results.append(_a_save_brings_every_coin_back())
	finish(results)


func _coins_off_the_floor_add_up_once() -> bool:
	var ledger: CoinLedger = CoinLedger.new()
	ledger.give_to_man(&"c1", 1000, false)
	ledger.give_to_man(&"c2", 1000, false)
	ledger.give_to_man(&"c1", 1000, false)
	return report(ledger.man_total() == 2000 and ledger.owner_of(&"c1") == CoinLedger.MAN
			and ledger.owner_of(&"c9").is_empty(),
			"Two coins, one taken twice: %d, c9's holder '%s'" % [ledger.man_total(), ledger.owner_of(&"c9")])


func _paying_takes_every_coin_without_the_change() -> bool:
	var ledger: CoinLedger = _man_with([1000, 1000, 1000])
	var paid: bool = ledger.pay(2000, false)
	return report(paid and ledger.man_total() == 0 and ledger.owner_of(&"c3") == CoinLedger.SPENT,
			"Paying 2000 with 3000, giving the change: paid %s, left %d" % [paid, ledger.man_total()])


func _keeping_the_change_pays_oldest_first_and_rounds_up() -> bool:
	var ledger: CoinLedger = _man_with([2500, 2500, 1000])
	var paid: bool = ledger.pay(4000, true)
	return report(paid and ledger.man_total() == 1000 and ledger.owner_of(&"c1") == CoinLedger.SPENT
			and ledger.owner_of(&"c3") == CoinLedger.MAN,
			"Paying 4000 with 2500, 2500, 1000, keeping the change: left %d" % ledger.man_total())


func _short_of_the_price_pays_nothing() -> bool:
	var ledger: CoinLedger = _man_with([1000])
	var paid: bool = ledger.pay(2000, false)
	return report(not paid and ledger.man_total() == 1000,
			"Paying 2000 with 1000: paid %s, left %d" % [paid, ledger.man_total()])


func _sources_say_clean_stolen_or_both() -> bool:
	var clean: CoinLedger = _man_with([1000])
	var stolen: CoinLedger = CoinLedger.new()
	stolen.give_to_man(&"bag1", 1000, true)
	var both: CoinLedger = _man_with([1000])
	both.give_to_man(&"bag1", 1000, true)
	return report(clean.sources(1) == CoinLedger.CLEAN and stolen.sources(1) == CoinLedger.STOLEN
			and both.sources(1) == CoinLedger.CLEAN | CoinLedger.STOLEN
			and CoinLedger.new().sources(1) == 0,
			"Sources: clean %d, stolen %d, both %d" % [clean.sources(1), stolen.sources(1), both.sources(1)])


func _what_he_took_counts_for_its_phase_even_once_spent() -> bool:
	var ledger: CoinLedger = CoinLedger.new()
	ledger.give_to_man(&"bag1", 1000, true)
	ledger.pay(1000, true)
	ledger.phase = 2
	ledger.give_to_man(&"c1", 1000, false)
	return report(ledger.sources(1) == CoinLedger.STOLEN and ledger.sources(2) == CoinLedger.CLEAN,
			"A stolen coin spent in phase 1, then a clean one in phase 2: phase 1 %d, phase 2 %d"
			% [ledger.sources(1), ledger.sources(2)])


func _a_snatched_coin_goes_to_the_imp_and_comes_back_stolen() -> bool:
	var ledger: CoinLedger = _man_with([1000, 1000])
	var id: StringName = ledger.take_last_from_man()
	ledger.give_to_imp(id, ledger.value_of(id), IMP)
	var with_imp: bool = ledger.imp_coins(IMP) == [&"c2"] and ledger.man_total() == 1000
	for coin: StringName in ledger.imp_coins(IMP):
		ledger.give_to_man(coin, ledger.value_of(coin), true)
	return report(id == &"c2" and with_imp and ledger.sources(1) == CoinLedger.CLEAN | CoinLedger.STOLEN
			and CoinLedger.new().take_last_from_man().is_empty(),
			"The imp took %s (with it: %s); taken back, sources %d" % [id, with_imp, ledger.sources(1)])


func _a_save_brings_every_coin_back() -> bool:
	var ledger: CoinLedger = _man_with([1000, 2500])
	ledger.give_to_man(&"bag1", 5000, true)
	ledger.give_to_imp(&"bag2", 5000, IMP)
	ledger.pay(1000, true)
	ledger.phase = 2
	var file: ConfigFile = ConfigFile.new()
	file.set_value("run", "coins", ledger.to_save())
	var copy: ConfigFile = ConfigFile.new()
	copy.parse(file.encode_to_text())
	var back: CoinLedger = CoinLedger.new()
	back.from_save(copy.get_value("run", "coins"))
	var held: int = back.man_total()
	return report(held == 7500 and back.owner_of(&"c1") == CoinLedger.SPENT
			and back.imp_coins(IMP) == [&"bag2"] and back.sources(1) == ledger.sources(1) and back.phase == 2
			and back.take_last_from_man() == &"bag1",
			"Through a save: %d held, c1 '%s', the imp's %s" % [held, back.owner_of(&"c1"), back.imp_coins(IMP)])


## A ledger where he picked up coins c1, c2... off the floor, worth values.
func _man_with(values: Array[int]) -> CoinLedger:
	var ledger: CoinLedger = CoinLedger.new()
	for index: int in values.size():
		ledger.give_to_man(StringName("c%d" % (index + 1)), values[index], false)
	return ledger
