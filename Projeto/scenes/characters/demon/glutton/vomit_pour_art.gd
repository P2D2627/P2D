extends Node2D

## The glutton's pour drawn (S3.50), from the artist's 15 frames (glutton_pour_sheet.png). They were
## drawn as a short pour onto the floor right in front of the glutton; the stream falls much further
## off a ledge, so each frame is cut in three bands: the Head, the bend from the mouth, kept at the
## mouth as drawn; the Splash, kept where the stream lands, on a floor or on the man's head; and the
## Body between them, stretched down to fill the fall. The phases follow the stream, not a clock,
## so the art always shows where it hurts: the first frames while its front falls, by how far down
## it is; the middle ones in a loop while it pours and lies landed; the last ones while its tail
## falls, by how far down that is. It is drawn facing left, so it is mirrored for a stream going
## right, and at twice the game's size, so at half scale. It only reads its stream, which never
## touches it. Its origin is the stream's, the mouth.

## The sheet's frames: the start, in which the stream comes out and falls; the loop, in which it
## pours; and the end, in which it thins out.
const START_FIRST: int = 0
const START_COUNT: int = 6
const LOOP_FIRST: int = 6
const LOOP_COUNT: int = 5
const END_FIRST: int = 11
const END_COUNT: int = 4

@export var pour: VomitPour
@export var head: Sprite2D
@export var body: Sprite2D
@export var splash: Sprite2D
## Size, in px of the sheet, of one frame.
@export var frame_size: Vector2 = Vector2(132.0, 136.0)
## Where the mouth is in a frame, in px of the sheet: where the stream leaves it.
@export var mouth_in_frame: Vector2 = Vector2(129.0, 4.0)
## Where, down a frame in px of the sheet, the Head ends and the Body begins, and where the Body ends
## and the Splash begins.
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
	_draw_frame(START_FIRST, 0.0, false)


func _process(delta: float) -> void:
	scale = Vector2(-pour.get_way(), 1.0) * 0.5
	var length: float = maxf(pour.get_length(), 1.0)
	var landed: bool = pour.get_front() >= pour.get_length()
	var landing: float = pour.get_length() - VomitPour.CONTACT_DEPTH - pour.get_reach()
	if pour.is_stopped():
		_draw_frame(END_FIRST + _share_of(pour.get_tail() / length, END_COUNT), landing, true)
	elif not landed:
		var falling: float = maxf(pour.get_front() - pour.get_reach(), 0.0)
		_draw_frame(START_FIRST + _share_of(pour.get_front() / length, START_COUNT), falling,
				false)
	else:
		_loop_time += delta
		_draw_frame(LOOP_FIRST + int(_loop_time * loop_fps) % LOOP_COUNT, landing, true)


## Draws frame down to bottom px under the mouth, in the game's px; with its splash there if
## landed.
func _draw_frame(frame: int, bottom: float, landed: bool) -> void:
	var left: float = frame * frame_size.x
	var top: float = -mouth_in_frame.y
	var floor_y: float = bottom * 2.0
	head.region_rect = Rect2(left, 0.0, frame_size.x, head_bottom)
	head.position = Vector2(-mouth_in_frame.x, top)
	var splash_height: float = frame_size.y - body_bottom
	splash.visible = landed
	splash.region_rect = Rect2(left, body_bottom, frame_size.x, splash_height)
	splash.position = Vector2(-mouth_in_frame.x, floor_y - splash_height)
	var body_top: float = top + head_bottom
	var body_end: float = floor_y - splash_height if landed else floor_y
	var body_height: float = body_end - body_top
	body.visible = body_height > 0.0
	body.region_rect = Rect2(left, head_bottom, frame_size.x, body_bottom - head_bottom)
	body.position = Vector2(-mouth_in_frame.x, body_top)
	body.scale.y = maxf(body_height, 0.0) / (body_bottom - head_bottom)


## Which of count frames a share, from 0 to 1, of the way falls on.
func _share_of(share: float, count: int) -> int:
	return clampi(int(share * count), 0, count - 1)
