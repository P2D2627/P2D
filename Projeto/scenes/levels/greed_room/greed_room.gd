extends Level

## The room where level 3's pieces are tried out, one at a time.

## Gives him Asmodeus's charm at the start, before the stomach, as the levels would.
@export var give_charm: bool = false
## Gives him the demon's stomach at the start, as if he had taken it from Beelzebub.
@export var give_stomach: bool = false


func _ready() -> void:
	super._ready()
	var progress: GameProgress = get_node(^"/root/GameState") as GameProgress
	if give_charm:
		progress.grant_upgrade(&"charm")
	if give_stomach:
		progress.grant_upgrade(&"stomach")
