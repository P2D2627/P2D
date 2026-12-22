extends "res://tests/support/player_test.gd"

const INDICATOR_SCENE: PackedScene = preload("res://scenes/screens/save_indicator.tscn")
const FIRST_TEXTS: Array[String] = ["Saving.", "Saving..", "Saving...", "Saving."]
const WATCH_FRAMES: int = 130
const FRAME_TOLERANCE: int = 2


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _the_dots_count_up_and_start_over())
	finish(results)


func _the_dots_count_up_and_start_over() -> bool:
	var indicator: SaveIndicator = INDICATOR_SCENE.instantiate() as SaveIndicator
	root.add_child(indicator)
	await process_frame
	var label: Label = indicator.get_node(^"%Label") as Label
	var dot_time: Variant = indicator.get(&"dot_time")
	indicator.show_saved()
	var texts: Array[String] = []
	var frames_each: Array[int] = []
	for _frame: int in WATCH_FRAMES:
		await process_frame
		if texts.is_empty() or texts.back() != label.text:
			texts.append(label.text)
			frames_each.append(0)
		frames_each[-1] += 1
	indicator.queue_free()
	await process_frame
	var first: Array[String] = texts.slice(0, FIRST_TEXTS.size())
	var expected_frames: int = roundi(float(dot_time) * 60.0) if dot_time != null else -1
	var steady: bool = (frames_each.size() > 2
			and absi(frames_each[1] - expected_frames) <= FRAME_TOLERANCE)
	return report(first == FIRST_TEXTS and steady,
			"Saving: texts %s (expected %s first); the second lasted %s frames (expected %d, Dot Time)"
			% [first, FIRST_TEXTS, frames_each[1] if frames_each.size() > 1 else -1,
			expected_frames])
