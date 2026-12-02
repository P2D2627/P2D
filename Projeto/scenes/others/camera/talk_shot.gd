class_name TalkShot
extends RefCounted

## The camera's shot in a talk, worked out from what has to show and where. The figures are the union of the
## drawn rects of the man and of who talks to him, in the level. The room is the part of the screen they may
## take: under the answers' wheel and over the bottom bar, with a gap on each side. Pure, so the tests check
## it alone; TalkFraming measures the figures and the room, and moves the camera.

## How many times the search for a carry's time halves its range: 1.2 s to 0.07 ms.
const CARRY_HALVINGS: int = 14


## The zoom that puts the figures whole inside the room: Max Zoom, or less where the room is too short or too
## narrow for them, and never less than Min Zoom.
static func zoom_to_fit(figures: Rect2, room: Rect2, max_zoom: float, min_zoom: float) -> float:
	var level: float = max_zoom
	if figures.size.y > 0.0:
		level = minf(level, room.size.y / figures.size.y)
	if figures.size.x > 0.0:
		level = minf(level, room.size.x / figures.size.x)
	return maxf(level, min_zoom)


## Where the camera's centre goes, in the level, for a screen of screen size at zoom level: the figures' feet
## on the room's bottom and their middle across on the room's middle, with the camera moved lean px of the
## screen to the right (to the left below 0). The lean is cut short where it would push them out of the room.
## Figures taller than the room at level, as when even Min Zoom is too close for them, have their heads on the
## room's top instead, so the bottom bar cuts their legs and never their faces.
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


## How far along a move the camera is when done (0 to 1) of its time went by: a sine ease in and out, the
## cutscenes' curve.
static func ease_along(done: float) -> float:
	return 0.5 - 0.5 * cos(PI * clampf(done, 0.0, 1.0))


## How far the speed a move started with still takes it when done of its time went by, in seconds of that
## speed per second of the move's time: done × (1 - done)², the Hermite curve that leaves at that speed and
## ends at rest. Added to the ease, a move started mid-move goes on from the speed the camera had, slows
## and turns without a jolt, and still ends at rest where it goes; from rest it adds nothing.
static func carry_along(done: float) -> float:
	var along: float = clampf(done, 0.0, 1.0)
	return along * (1.0 - along) * (1.0 - along)


## The longest a speed toward a wall may carry before it dies out, in seconds up to time, so the camera
## slows to rest inside the wall instead of stopping dead on it: at each step of a move, the carry's way,
## speed × carry_along × that carry's time, fits in the room the move's eased way leaves there, rooms[i]
## after i + 1 steps of step seconds. All of time where it fits, as with no wall near, and with no speed
## toward it; all of it too with a wall the eased way is past at its first step, as with limits narrower
## than the screen, where Camera2D holds the view whatever the carry. A longer carry goes further at every
## moment, so halving the range between a time that fits and one that does not finds it.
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


## The zoom eased of the way from one level to another, evenly in scale, as the cutscenes', so a zoom in does
## not rush at the end.
static func zoom_along(from: float, to: float, eased: float) -> float:
	return exp(lerpf(log(from), log(to), eased))
