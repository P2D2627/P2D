extends "res://tests/support/player_test.gd"

const LEVEL_3_PATH: String = "res://scenes/levels/greed/level3.tscn"


func _initialize() -> void:
	await process_frame
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.reset()
	var level: Node = (load(LEVEL_3_PATH) as PackedScene).instantiate()
	var hud: RotationHud = level.get_node(^"RotationHud") as RotationHud
	progress.mark_event(hud.shown_from.event)
	root.add_child(level)
	await wait_frames(2)
	var dial: Control = hud.get_node(^"%Dial") as Control
	var count: Control = hud.get_node(^"%Count") as Control
	hud.limit.changed.emit(10)
	var results: Array[bool] = []
	results.append(report(dial.visible, "the open colour shows after the first checkpoint"))
	results.append(report(count.visible, "phase 3's rotations left show"))
	level.queue_free()
	progress.reset()
	await wait_frames(2)
	finish(results)
