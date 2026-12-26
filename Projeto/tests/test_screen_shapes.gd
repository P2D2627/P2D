extends "res://tests/support/player_test.gd"

const SHOWN: Dictionary[Vector2i, Vector2] = {
	Vector2i(1920, 1080): Vector2(1920.0, 1080.0),
	Vector2i(2560, 1080): Vector2(1920.0, 1080.0),
	Vector2i(3440, 1440): Vector2(1920.0, 1080.0),
	Vector2i(5120, 1440): Vector2(1920.0, 1080.0),
	Vector2i(1920, 1200): Vector2(1920.0, 1200.0),
	Vector2i(2560, 1600): Vector2(1920.0, 1200.0),
}
const PIXEL: float = 1.0


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	for window: Vector2i in SHOWN:
		root.size = window
		await process_frame
		await process_frame
		results.append(_it_shows(window, SHOWN[window]))
		results.append(_the_picture_is_whole_and_centred(window, SHOWN[window]))
	finish(results)


func _it_shows(window: Vector2i, expected: Vector2) -> bool:
	var seen: Vector2 = root.get_visible_rect().size
	return report(root.size == window and seen.is_equal_approx(expected),
			"a %d x %d window shows %.0f x %.0f of the game (expected %.0f x %.0f)"
			% [window.x, window.y, seen.x, seen.y, expected.x, expected.y])


func _the_picture_is_whole_and_centred(window: Vector2i, expected: Vector2) -> bool:
	var picture: Rect2 = root.get_final_transform() * root.get_visible_rect()
	var scale: float = minf(window.x / expected.x, window.y / expected.y)
	var bars: Vector2 = (Vector2(window) - expected * scale) / 2.0
	var off: Vector2 = (picture.position - bars).abs().max((picture.end - (Vector2(window) - bars)).abs())
	return report(maxf(off.x, off.y) < PIXEL,
			"in a %d x %d window the picture goes from %s to %s, with bars of %.0f x %.0f px (expected %.0f x %.0f)"
			% [window.x, window.y, picture.position, picture.end, picture.position.x, picture.position.y,
			bars.x, bars.y])
