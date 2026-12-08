extends Level

## The room where level 3's pieces are tried out, one at a time.

## Gives him the demon's stomach at the start, as if he had taken it from Beelzebub.
@export var give_stomach: bool = false


func _ready() -> void:
	super._ready()
	if give_stomach:
		(get_node(^"/root/GameState") as GameProgress).grant_upgrade(&"stomach")
