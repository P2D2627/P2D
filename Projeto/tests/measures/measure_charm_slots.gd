extends "res://tests/support/player_test.gd"

const DOG_SCENE: PackedScene = preload("res://scenes/characters/demon/demon.tscn")
const HEADLESS: String = "headless"
const BATCHES: int = 6
const DOGS_PER_BATCH: int = 10
const FIRST_DOG: Vector2 = Vector2(200.0, 200.0)
const DOG_GAP: Vector2 = Vector2(40.0, 60.0)
const CHARM_TIME: float = 2.0
const SETTLE_FRAMES: int = 3
const SHOW_FRAMES: int = 20
const RELEASE_FRAMES: int = 120


class ErrorCounter:
	extends Logger
	var errors: int = 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtrace: Array[ScriptBacktrace]) -> void:
		errors += 1


func _initialize() -> void:
	await process_frame
	if DisplayServer.get_name() == HEADLESS:
		print("measure_charm_slots needs a window: only drawing runs out of instance slots")
		quit(1)
		return
	var counter: ErrorCounter = ErrorCounter.new()
	OS.add_logger(counter)
	var charmer: Node2D = Node2D.new()
	root.add_child(charmer)
	print("Charm then release %d batches of %d dogs, all kept in the tree" % [BATCHES, DOGS_PER_BATCH])
	print("batch | dogs so far | errors in the batch")
	for b: int in BATCHES:
		var before: int = counter.errors
		var batch: Array[DemonBase] = []
		for i: int in DOGS_PER_BATCH:
			var dog: DemonBase = DOG_SCENE.instantiate() as DemonBase
			dog.position = FIRST_DOG + Vector2(DOG_GAP.x * i, DOG_GAP.y * b)
			root.add_child(dog)
			batch.append(dog)
		await wait_frames(SETTLE_FRAMES)
		for dog: DemonBase in batch:
			dog.charm(CHARM_TIME, charmer)
		await wait_frames(SHOW_FRAMES)
		for dog: DemonBase in batch:
			dog.end_charm()
		await wait_frames(RELEASE_FRAMES)
		print("%d | %d | %d" % [b, (b + 1) * DOGS_PER_BATCH, counter.errors - before])
	OS.remove_logger(counter)
	print("Errors in all: %d (0 due)" % counter.errors)
	quit(0 if counter.errors == 0 else 1)
