extends RefCounted

const BALLOON: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const LETTERS: String = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,;:!?'’\"“”…-–—()"
const JOINED_LETTERS: String = " ff fi fl ffi ffl"

static var _done: bool = false


static func run(host: Node) -> void:
	if _done:
		return
	_done = true
	var balloon: DialogueBalloon = BALLOON.instantiate()
	balloon.rehearses = true
	balloon.process_mode = Node.PROCESS_MODE_DISABLED
	balloon.hide()
	host.add_child(balloon)
	balloon.cut_the_letters(LETTERS + JOINED_LETTERS)
	balloon.free()
