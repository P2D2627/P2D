extends "res://tests/support/player_test.gd"

## A paid toll is kept at once: the coins a death no longer gives back must not leave its gate shut.

const LEVEL_3_PATH: String = "res://scenes/levels/greed/level3.tscn"


func _initialize() -> void:
	await process_frame
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.reset()
	var level: GreedLevel = (load(LEVEL_3_PATH) as PackedScene).instantiate() as GreedLevel
	root.add_child(level)
	await wait_frames(2)
	var kept: Array[int] = [0]
	level.keep_requested.connect(func() -> void: kept[0] += 1)
	level.tolls[0].paid.emit()
	var results: Array[bool] = [report(kept[0] == 1, "a paid toll asks for a save: %d times" % kept[0])]
	level.queue_free()
	progress.reset()
	await wait_frames(2)
	finish(results)
