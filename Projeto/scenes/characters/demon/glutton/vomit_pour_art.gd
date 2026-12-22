extends Node2D

## The glutton's pour drawn (S3.50), from the artist's 17 frames (vomit_pour_sheet.png).
## The head plays the start and end frames at the mouth; the body and splash follow the hitbox.

## The sheet's frames: the start, in which the stream comes out and falls; the loop.
const START_FIRST: int = 0
const START_COUNT: int = 6
const LOOP_FIRST: int = 6
const LOOP_COUNT: int = 5
const END_FIRST: int = 11
const END_COUNT: int = 6

@export var pour: VomitPour
@export var head: Sprite2D
@export var body: Sprite2D
@export var splash: Sprite2D
## Size, in px of the sheet, of one frame.
@export var frame_size: Vector2 = Vector2(138.0, 136.0)
## Where the mouth is in a frame, in px of the sheet: where the stream leaves it.
@export var mouth_in_frame: Vector2 = Vector2(135.0, 4.0)
## Where, down a frame in px of the sheet, the Head ends and the Body begins.
@export var head_bottom: float = 69.0
@export var body_bottom: float = 88.0
## Frames a second of the loop.
@export_range(1.0, 30.0, 0.5) var loop_fps: float = 9.0

## Seconds the loop has run.
var _loop_time: float = 0.0


func _ready() -> void:
	assert(pour != null and head != null and body != null and splash != null,
			"VomitPourArt: assign its Pour, Head, Body and Splash.")
	# Behind its stream's own drawing, the pieces that take SP when it shows them.
	show_behind_parent = true
	for piece: Sprite2D in [head, body, splash]:
		piece.centered = false
		piece.region_enabled = true
	_draw_head(START_FIRST)
	body.visible = false
	splash.visible = false


func _process(delta: float) -> void:
	scale = Vector2(-pour.get_way(), 1.0) * 0.5
	_loop_time += delta
	# Back and forth through the loop, so its last frame never jumps to its first.
	var step: int = int(_loop_time * loop_fps) % (2 * LOOP_COUNT - 2)
	var loop_frame: int = LOOP_FIRST + (step if step < LOOP_COUNT else 2 * LOOP_COUNT - 2 - step)
	var reach: float = pour.get_reach()
	var head_end: float = reach + _head_depth()
	var head_frame: int = loop_frame
	if pour.is_stopped():
		head_frame = END_FIRST + _share_of(pour.get_tail() / head_end, END_COUNT)
	elif pour.get_front() < head_end:
		head_frame = START_FIRST + _share_of(pour.get_front() / head_end, START_COUNT)
	_draw_head(head_frame)
	_draw_fall(loop_frame, pour.get_tail() - reach, pour.get_front() - reach)


## How far under the mouth, in px of the game, the Head's band reaches.
func _head_depth() -> float:
	return (head_bottom - mouth_in_frame.y) / 2.0


func _draw_head(frame: int) -> void:
	head.region_rect = Rect2(frame * frame_size.x, 0.0, frame_size.x, head_bottom)
	head.position = Vector2(-mouth_in_frame.x, -mouth_in_frame.y)


## Body and splash, with a full loop frame, from tail to front of the fall, in px of the game.
func _draw_fall(frame: int, tail: float, front: float) -> void:
	var left: float = frame * frame_size.x
	var landed: bool = pour.get_front() >= pour.get_length()
	var floor_y: float = (pour.get_length() - VomitPour.CONTACT_DEPTH - pour.get_reach()) * 2.0
	var splash_height: float = frame_size.y - body_bottom
	splash.visible = landed
	splash.region_rect = Rect2(left, body_bottom, frame_size.x, splash_height)
	splash.position = Vector2(-mouth_in_frame.x, floor_y - splash_height)
	var body_top: float = maxf(tail, _head_depth()) * 2.0
	var body_end: float = floor_y - splash_height if landed else front * 2.0
	var body_height: float = body_end - body_top
	body.visible = body_height > 0.0
	body.region_rect = Rect2(left, head_bottom, frame_size.x, body_bottom - head_bottom)
	body.position = Vector2(-mouth_in_frame.x, body_top)
	body.scale.y = maxf(body_height, 0.0) / (body_bottom - head_bottom)


## Which of count frames a share, from 0 to 1, of the way falls on.
func _share_of(share: float, count: int) -> int:
	return clampi(int(share * count), 0, count - 1)
