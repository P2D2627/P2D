class_name TalkShot
extends RefCounted

## The camera's shot in a talk, worked out from what has to show and where.

## How many times the search for a carry's time halves its range: 1.2 s to 0.07 ms.
const CARRY_HALVINGS: int = 14


## The zoom that puts the figures whole inside the room: Max Zoom.
static func zoom_to_fit(figures: Rect2, room: Rect2, max_zoom: float, min_zoom: float) -> float:
	var level: float = max_zoom
	if figures.size.y > 0.0:
		level = minf(level, room.size.y / figures.size.y)
	if figures.size.x > 0.0:
		level = minf(level, room.size.x / figures.size.x)
	return maxf(level, min_zoom)


## Where the camera's centre goes, in the level, for a screen of screen size at zoom level.
static func centre_for(figures: Rect2, room: Rect2, screen: Vector2, level: float, lean: float) -> Vector2:
	var spare: float = maxf(0.0, (room.size.x - figures.size.x * level) / 2.0)
	var across: float = room.get_center().x - clampf(lean, -spare, spare)
	if figures.size.y * level > room.size.y:
		var heads_on_screen: Vector2 = Vector2(across, room.position.y)
		var heads_in_level: Vector2 = Vector2(figures.get_center().x, figures.position.y)
		return heads_in_level - (heads_on_screen - screen / 2.0) / level
	var feet_on_screen: Vector2 = Vector2(across, room.end.y)
	var feet_in_level: Vector2 = Vector2(figures.get_center().x, figures.end.y)
	return feet_in_level - (feet_on_screen - screen / 2.0) / level


## How far along a move the camera is when done (0 to 1) of its time went by.
static func ease_along(done: float) -> float:
	return 0.5 - 0.5 * cos(PI * clampf(done, 0.0, 1.0))


## How far the speed a move started with still takes it when done of its time went by.
static func carry_along(done: float) -> float:
	var along: float = clampf(done, 0.0, 1.0)
	return along * (1.0 - along) * (1.0 - along)


## The longest a speed toward a wall may carry before it dies out, in seconds up to time.
static func carry_time_within(rooms: PackedFloat32Array, speed: float, step: float, time: float) -> float:
	if speed <= 0.0 or rooms.is_empty() or rooms[0] < 0.0 or _carry_fits(rooms, speed, step, time):
		return time
	var fits: float = 0.0
	var passes: float = time
	for _halving: int in CARRY_HALVINGS:
		var middle: float = (fits + passes) / 2.0
		if _carry_fits(rooms, speed, step, middle):
			fits = middle
		else:
			passes = middle
	return fits


## Whether a carry of speed over carry_time fits in rooms at every step it lasts.
static func _carry_fits(rooms: PackedFloat32Array, speed: float, step: float, carry_time: float) -> bool:
	for index: int in rooms.size():
		var at: float = (index + 1) * step
		if at >= carry_time:
			return true
		if speed * carry_along(at / carry_time) * carry_time > rooms[index]:
			return false
	return true


## The zoom eased of the way from one level to another, evenly in scale, as the cutscenes'.
static func zoom_along(from: float, to: float, eased: float) -> float:
	return exp(lerpf(log(from), log(to), eased))
