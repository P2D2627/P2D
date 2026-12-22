extends Node

const PROGRESS_PATH: NodePath = ^"/root/GameState"


func _ready() -> void:
	var progress: GameProgress = get_node_or_null(PROGRESS_PATH) as GameProgress
	if progress != null:
		progress.grant_upgrade(Charm.UPGRADE)
