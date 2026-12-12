extends CanvasLayer

## His coins in the top right corner, rewritten only when the ledger says they changed.

@onready var _count: Label = %Count


func _ready() -> void:
	var ledger: CoinLedger = (get_node(^"/root/GameState") as GameProgress).ledger
	ledger.changed.connect(_show)
	_show(ledger.man_total())


func _show(total: int) -> void:
	_count.text = grouped(total)


## total with a space every three digits, as Mammon's tolls are written: 12 000.
static func grouped(total: int) -> String:
	var digits: String = str(total)
	var text: String = ""
	for index: int in digits.length():
		if index > 0 and (digits.length() - index) % 3 == 0:
			text += " "
		text += digits[index]
	return text
