# Checks that levels 2 and 3 start framed like level 1, by the fixed framing (FixedFraming).
extends "res://tests/support/base_test.gd"

const LEVELS: Array[PackedScene] = [
	preload("res://scenes/levels/gluttony/level2.tscn"),
	preload("res://scenes/levels/greed/level3.tscn"),
]
const FIXED: String = "Fixed"
## Frames for the level, the camera and the overlay's deferred call to set up.
const SETUP_FRAMES: int = 3


func _initialize() -> void:
	var results: Array[bool] = []
	DebugOverlay.camera_mode = ""
	for scene: PackedScene in LEVELS:
		var level: Node = scene.instantiate()
		root.add_child(level)
		for _frame: int in SETUP_FRAMES:
			await process_frame
		var framing: String = (level.get_node(^"GameCamera") as GameCamera).get_framing_name()
		results.append(report(framing == FIXED, "%s starts framed by %s (%s)"
				% [scene.resource_path.get_file(), framing, FIXED]))
		level.queue_free()
		await process_frame
	quit(0 if not results.has(false) else 1)


func report(passed: bool, what: String) -> bool:
	print(("PASS: " if passed else "FAIL: ") + what)
	return passed
