# Demon senses a test sets by hand: can_see says Sees, whatever stands between.
extends DemonSenses

var sees: bool = false


func _ready() -> void:
	pass


func can_see(_man: Node2D) -> bool:
	return sees
