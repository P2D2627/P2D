class_name TalkFraming
extends Node

## A talk shown as a scene, in the level's GameCamera. When a DialogueBalloon starts, black bars slide in at
## the top and bottom of the screen, under the balloon, and the camera leaves the man to frame him and who
## talks to him together. The shot is as close as Max Zoom, with their feet just over the bottom bar and their
## heads under the answers' wheel, so a taller demon gets a wider shot (TalkShot works it out from their drawn
## figures). A talker may ask for a closer shot for one talk, through get_talk_zoom(), as Asmodeus does for
## her first meeting with the man: the camera goes to that zoom, or less where the two would not fit whole
## between the bars, with their feet over the bottom bar and their heads free to reach up past the wheel's
## bottom. The man takes no hits meanwhile: it closes his hurtbox if it was open, and opens it again at the
## end unless a cutscene has the camera then; what holds him still is the talker's. Once the first shot has
## held Hold Time, the camera leans a little to whoever has the turn, and again each time the turn changes:
## the demon while she speaks, the man while he speaks and once the answers are due. Each side holds at
## least Min Side Time, so lines skipped fast do not swing it to and fro. In a close shot the heads reach
## the wheel's bottom row, so the answers wait for the lean to the man, which starts at once, mid-move or
## not. A move started mid-move goes on from the speed the camera has and slows it down, so it never stops
## dead or turns in one frame. When the balloon goes, the bars slide out and the camera eases back, in
## Return Time and with the curve it came in with, to where it was on the man before the talk, moved as far
## as he moved since; he moves again at once, and only then is the camera given back. A cutscene may take
## the camera meanwhile
## (GameCamera.let_be_taken()): the way back stops, and the cutscene comes back to where the camera was on
## the man before the talk. With Reduce Motion the camera stays with the man, with no zoom and no
## lean, and the bars fade in and out at full height; with Show Bars off there are no bars. The
## player's Reduce motion option (autoload Settings) does the same as Reduce Motion on, and the
## Cinematic bars option off as Show Bars off; the two here force them on this framing. Changed in
## the pause, the two options count at once for the bars already in or held. The balloon
## tells every node in its group TALK_WATCHERS, so a new talker gets all this with nothing to wire
## in the level. A talk while a CameraCutscene has the camera leaves the
## camera and the man's hurtbox to the cutscene and only shows the bars. The soul bar hides through the
## balloon's own group.
## A scripted moment may also hold the bars in with no talk, through the same group: hold_bars() and
## release_bars(), with a holder's name, as the man's talks to himself do (SoloTalk) from the black of
## the level's opening, or through the crucifix's lesson's wait. They stay in while any holder holds
## them or a talk shows them.

## The bars' layer: over the level (1 and 2), under the HUD and the tutorial's band (5), so a moment
## that holds the bars with no balloon still shows the band's key and the soul bar over them (a talk
## hides both itself), and under the balloon (8) and the pause menu (10).
const BARS_LAYER: int = 4
## Where the autoload Settings is in the tree. Looked up there instead of named in the code, as the
## options screen does, so this script compiles before the autoloads exist.
const SETTINGS_PATH: NodePath = ^"/root/Settings"
## The player's options, in the Effects section, that change the bars already in.
const BARS_OPTIONS: Array[String] = ["cinematic_bars", "reduce_motion"]

## The camera it moves; its player is the man.
@export var camera: GameCamera

@export_group("Bars")
## Off: a talk shows no bars.
@export var show_bars: bool = true
## Each bar's height, as a share of the visible height: 0.128 leaves a 2.39:1 picture on a 16:9 screen, the
## cinema's scope frame, 138 px each at 1080 px; 0.067 is the thinner 2D games' (72 px, about 2.05:1).
@export_range(0.0, 0.2, 0.001) var bar_share: float = 0.128
## Seconds the bars take to slide in, slowing down as they come.
@export_range(0.0, 2.0, 0.05, "suffix:s") var bars_in_time: float = 0.8
## Seconds the bars take to slide out, speeding up as they go: shorter than in.
@export_range(0.0, 2.0, 0.05, "suffix:s") var bars_out_time: float = 0.6
## With Reduce Motion, seconds the bars take to fade in or out instead.
@export_range(0.0, 2.0, 0.05, "suffix:s") var bars_fade_time: float = 0.2
@export var bars_color: Color = Color.BLACK

@export_group("Shot")
## On: the camera stays with the man in a talk, with no zoom and no lean, and the bars fade.
@export var reduce_motion: bool = false
## The closest the camera comes: 2.0 shows the demons' art one texel to a pixel at 1080p.
@export_range(1.0, 4.0, 0.05) var max_zoom: float = 2.0
## The furthest the camera pulls back to fit the figures.
@export_range(0.25, 2.0, 0.05) var min_zoom: float = 0.5
## Room between the figures' feet and the bottom bar, in px of the screen.
@export_range(0.0, 200.0, 1.0, "suffix:px") var feet_gap: float = 16.0
## Room between the figures' heads and the bottom of the answers' wheel, in px of the screen: the answer
## pointed at grows past that bottom by its platform's growing, 2.6 px (test_talk_framing). In a close
## shot, room between their heads and where the top bar ends.
@export_range(0.0, 200.0, 1.0, "suffix:px") var head_gap: float = 8.0
## Room kept on each side of the screen, in px of the screen.
@export_range(0.0, 600.0, 1.0, "suffix:px") var side_gap: float = 96.0
## Seconds the camera takes to the shot as a talk starts: it settles before the first line is read.
@export_range(0.1, 5.0, 0.05, "suffix:s") var enter_time: float = 1.4
## Seconds the camera takes back to the man as a talk ends.
@export_range(0.1, 5.0, 0.05, "suffix:s") var return_time: float = 1.2

@export_group("Lean")
## How far the camera leans to whoever has the turn, as a share of the screen's width.
@export_range(0.0, 0.3, 0.01) var lean_share: float = 0.1
## Seconds a lean takes.
@export_range(0.1, 5.0, 0.05, "suffix:s") var lean_time: float = 0.7
## Seconds the first shot holds, both in the middle, before the camera first leans; after that, it leans
## as soon as the turn changes, past Min Side Time, so it never shows one for long while the other speaks.
@export_range(0.0, 10.0, 0.1, "suffix:s") var hold_time: float = 2.0
## Seconds the camera stays on a side, once there, before it leans again: lines skipped fast, the turn
## changing with each, would otherwise swing it from one to the other without end.
@export_range(0.0, 3.0, 0.05, "suffix:s") var min_side_time: float = 0.5

## The balloon of the talk it frames, and the node that balloon was added to, who talks to the man.
var _balloon: DialogueBalloon = null
var _talker: Node2D = null
## What draws the man and the talker, found once as the talk starts; null where there is none.
var _man_figure: Node2D = null
var _talker_figure: Node2D = null
## The zoom the talker asked for this talk; 0 for the shot that fits both.
var _asked_zoom: float = 0.0
## True while it has the camera for a talk, and while it eases it back to the man after one.
var _framing: bool = false
var _returning: bool = false
## Where the camera was on the man as the talk started, and where he was: the way back goes there, moved as
## far as he moved since.
var _home_centre: Vector2 = Vector2.ZERO
var _home_zoom: float = 1.0
var _man_at_home: Vector2 = Vector2.ZERO
## The man's hurtbox while this talk keeps it closed: only when it was open as the talk started.
var _hurtbox: Hurtbox = null
## True while the camera goes to a new shot; then _time counts the move, else how long the shot has held.
var _moving: bool = false
var _time: float = 0.0
var _move_time: float = 1.0
var _from_centre: Vector2 = Vector2.ZERO
var _from_zoom: float = 1.0
## How fast the camera went at its last step, in px of the level and in zoom's log a second, and how fast
## it went as the move under way started: that move carries this speed and lets it die out.
var _velocity: Vector2 = Vector2.ZERO
var _zoom_rate: float = 0.0
var _from_velocity: Vector2 = Vector2.ZERO
var _from_zoom_rate: float = 0.0
## How long that speed carries before it dies out, across in x and up and down in y: the move's time, or
## less near the camera's own limits on that axis; below 0 until the move's first step works it out. The
## zoom's speed carries all of the move's time.
var _carry_time: Vector2 = Vector2(-1.0, -1.0)
## The side the camera leans to: 1 right, -1 left, 0 neither.
var _lean_side: float = 0.0
## How far in the bars are, from 0 to 1.
var _bars_in: float = 0.0
var _bars_tween: Tween
var _bars: CanvasLayer
var _top_bar: ColorRect
var _bottom_bar: ColorRect
## Who holds the bars in with no talk, by name.
var _bar_holders: Array[StringName] = []
## The autoload Settings, with the player's Reduce motion and Cinematic bars options; null without
## it, as in a scene run alone.
var _settings: GameSettings


func _enter_tree() -> void:
	add_to_group(DialogueBalloon.TALK_WATCHERS)
	# Made here, not in _ready, for a holder readied first: the level's opening comes before the camera
	# in level 1, and holds the bars from its own _ready. The player's options are read here too, so
	# they already count for that holder.
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	if _settings != null and not _settings.option_changed.is_connected(_on_option_changed):
		_settings.option_changed.connect(_on_option_changed)
	if _bars == null:
		_bars = CanvasLayer.new()
		_bars.name = "Bars"
		_bars.layer = BARS_LAYER
		_bars.visible = false
		add_child(_bars)
		_top_bar = _make_bar(Control.PRESET_TOP_WIDE)
		_bottom_bar = _make_bar(Control.PRESET_BOTTOM_WIDE)


func _ready() -> void:
	set_physics_process(false)
	# A window resized mid-talk keeps the bars at their share of the new height.
	get_viewport().size_changed.connect(func() -> void: _set_bars_in(_bars_in))
	if is_instance_valid(camera):
		camera.taken.connect(_on_camera_taken)


func _physics_process(delta: float) -> void:
	if _returning:
		_ease_back(delta)
		return
	if not is_instance_valid(_balloon) or not is_instance_valid(_talker):
		_end_talk()
		return
	var side: float = _turn_side()
	var answers_due: bool = _balloon.are_answers_due()
	# Answers that come due mid-move do not wait for it to end: the lean to the man starts from here, at
	# the camera's speed, and takes its first step this frame, so the camera never stands still for one.
	if _moving and answers_due and side != _lean_side:
		_lean_side = side
		_start_move(lean_time)
	_time += delta
	var figures: Rect2 = _figures()
	var screen: Vector2 = _screen()
	var close: bool = _asked_zoom > 0.0
	var room: Rect2 = _room(close)
	var level: float = TalkShot.zoom_to_fit(figures, room, _asked_zoom if close else max_zoom, min_zoom)
	var centre: Vector2 = TalkShot.centre_for(figures, room, screen, level, _lean_side * lean_share * screen.x)
	centre = camera.centre_to_show(Rect2(centre - screen / (2.0 * level), screen / level), level)
	if _moving:
		_step_move(centre, level, delta)
		if _time >= _move_time:
			_moving = false
			_time = 0.0
		return
	_place(centre, level, delta)
	# Answers held back for room show once the camera has leaned to the man.
	if answers_due and _lean_side == side:
		_balloon.show_answers()
	# The first shot, with both in the middle, holds Hold Time; then each side Min Side Time. Answers
	# waiting for room do not wait for either: the man has to choose, and the turn will not swing back.
	var held: float = 0.0 if answers_due else (hold_time if _lean_side == 0.0 else min_side_time)
	if side != _lean_side and _time >= held:
		_lean_side = side
		_start_move(lean_time)


## Called by the balloon as it starts: talker is the node it was added to, who talks to the man.
func talk_began(balloon: DialogueBalloon, talker: Node) -> void:
	if is_instance_valid(_balloon) or not _has_man():
		return
	# A talker that shows its own talks, as Asmodeus with Centres Camera, gets nothing from here.
	if is_instance_valid(talker) and talker.has_method(&"frames_its_own_talks") \
			and talker.call(&"frames_its_own_talks"):
		return
	_balloon = balloon
	_talker = talker as Node2D
	_bars_come_in()
	# A talk that starts while the last one's camera eases back takes it on from there.
	var was_returning: bool = _returning
	_returning = false
	if camera.is_directed():
		return
	_close_hurtbox()
	if _reduces_motion() or _talker == null:
		if was_returning:
			set_physics_process(false)
			camera.release()
		return
	_man_figure = camera.player.get_node_or_null(^"Sprite") as Node2D
	_talker_figure = _talker.call(&"get_figure") as Node2D if _talker.has_method(&"get_figure") else null
	_asked_zoom = float(_talker.call(&"get_talk_zoom")) if _talker.has_method(&"get_talk_zoom") else 0.0
	# A close shot has the heads beside the wheel's bottom row: the answers wait for the lean to the man.
	# Set past Reduce Motion's return, as with no lean to come they must never wait.
	balloon.answers_wait = _asked_zoom > 0.0
	# Taken on from a way back, the camera's home is still the one from before the last talk, with the man
	# where he was then: kept, so the man's walk since counts on the way back from this one.
	# Taken from the man's camera, the shot starts from rest; from a way back, at the speed it had.
	if not was_returning:
		_home_centre = camera.get_home_centre()
		_home_zoom = camera.get_home_zoom()
		_man_at_home = camera.player.global_position
		_velocity = Vector2.ZERO
		_zoom_rate = 0.0
	camera.direct()
	_framing = true
	_lean_side = 0.0
	_start_move(enter_time)
	set_physics_process(true)


## Called by the balloon as it goes: the camera eases back to the man, the bars go and he can be hit.
func talk_finished(balloon: DialogueBalloon) -> void:
	if balloon == _balloon:
		_end_talk()


## Brings the bars in for holder, with or without a talk, and keeps them in until release_bars() from
## it: sliding as in a talk, or with At Once all in that frame, as under a black screen.
func hold_bars(holder: StringName, at_once: bool) -> void:
	if holder in _bar_holders:
		return
	_bar_holders.append(holder)
	if not _shows_bars():
		return
	if at_once:
		if _bars_tween != null:
			_bars_tween.kill()
		_set_bars_in(1.0)
	else:
		_bars_come_in()


## Lets go of the bars holder held; with no other holder and no talk, they go out.
func release_bars(holder: StringName) -> void:
	if holder not in _bar_holders:
		return
	_bar_holders.erase(holder)
	if _bar_holders.is_empty() and not is_instance_valid(_balloon) and is_inside_tree():
		_bars_go_out()


## True while it has the camera. For the tests.
func is_framing() -> bool:
	return _framing


## True while the camera eases back to the man after a talk. For the tests.
func is_returning() -> bool:
	return _returning


## The height of each bar now, in px of the screen. For the tests.
func get_bar_height() -> float:
	return _bottom_bar.size.y if _bars.visible else 0.0


## How opaque the bars are now, from 0 to 1. For the tests.
func get_bar_alpha() -> float:
	return _bottom_bar.modulate.a if _bars.visible else 0.0


## What figure draws, in the level: a Sprite2D's rect, or an AnimatedSprite2D's frame, with its offset,
## scale and turn. Anything else is a point where it stands.
static func drawn_rect(figure: Node2D) -> Rect2:
	var local: Rect2 = Rect2()
	if figure is Sprite2D:
		local = (figure as Sprite2D).get_rect()
	elif figure is AnimatedSprite2D:
		var sprite: AnimatedSprite2D = figure as AnimatedSprite2D
		var texture: Texture2D = null
		if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(sprite.animation):
			texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
		if texture != null:
			var size: Vector2 = texture.get_size()
			local = Rect2(sprite.offset - (size / 2.0 if sprite.centered else Vector2.ZERO), size)
	return figure.global_transform * local


func _has_man() -> bool:
	return is_instance_valid(camera) and is_instance_valid(camera.player)


## Starts the camera's way back to the man, letting a cutscene take it meanwhile; takes the bars out, unless
## a holder holds them, and opens the hurtbox this talk closed, unless a cutscene has the camera, and so the
## man, now: its end opens it. Answers held back for room show now, as nothing leans for them any more.
func _end_talk() -> void:
	if is_instance_valid(_balloon):
		_balloon.answers_wait = false
		_balloon.show_answers()
	_balloon = null
	_talker = null
	_man_figure = null
	_talker_figure = null
	_asked_zoom = 0.0
	_moving = false
	set_physics_process(false)
	if _framing and _has_man():
		_returning = true
		camera.let_be_taken()
		_start_move(return_time)
		set_physics_process(true)
	_framing = false
	if is_instance_valid(_hurtbox) and not (is_instance_valid(camera) and camera.is_directed()):
		_hurtbox.set_closed(false)
	_hurtbox = null
	if is_inside_tree() and _bar_holders.is_empty():
		_bars_go_out()


## One step of the way back: to where the camera was on the man before the talk, moved as far as he moved,
## and to its zoom then; at the end, the camera is given back.
func _ease_back(delta: float) -> void:
	if not _has_man():
		_returning = false
		set_physics_process(false)
		return
	_time += delta
	var screen: Vector2 = _screen()
	var home: Vector2 = _home_centre + camera.player.global_position - _man_at_home
	home = camera.centre_to_show(Rect2(home - screen / (2.0 * _home_zoom), screen / _home_zoom), _home_zoom)
	_step_move(home, _home_zoom, delta)
	if _time >= _move_time:
		_returning = false
		set_physics_process(false)
		camera.release()


## A cutscene took the camera on the way back: it is the cutscene's now.
func _on_camera_taken() -> void:
	if _returning:
		_returning = false
		set_physics_process(false)


## Starts a move of time seconds from where the camera is, at the speed it has: from rest, as a lean
## after a shot held, or mid-move, as the lean to the man when answers come due or the way back when the
## talk ends, so the camera never stops dead or turns in one frame.
func _start_move(time: float) -> void:
	_moving = true
	_time = 0.0
	_move_time = time
	_from_centre = camera.global_position
	_from_zoom = camera.zoom.x
	_from_velocity = _velocity
	_from_zoom_rate = _zoom_rate
	_carry_time = Vector2(-1.0, -1.0)


## One step of the move under way, to centre at zoom level: eased from where it started, with the speed it
## started at carried and let die out, so it ends at rest on them. The camera stays inside its own limits,
## where Camera2D would hold the view while the camera went on.
func _step_move(centre: Vector2, level: float, delta: float) -> void:
	if _carry_time.x < 0.0:
		_carry_time = _carry_time_within_limits(centre, level, delta)
	var zoom: float = _zoom_at(level, _time)
	var carried: Vector2 = Vector2(_carried(_time, _carry_time.x), _carried(_time, _carry_time.y))
	var eased: float = TalkShot.ease_along(_time / _move_time)
	var at: Vector2 = _from_centre.lerp(centre, eased) + _from_velocity * carried
	var screen: Vector2 = _screen()
	_place(camera.centre_to_show(Rect2(at - screen / (2.0 * zoom), screen / zoom), zoom), zoom, delta)


## The zoom at seconds into the move toward zoom level: eased there from where it started, with the zoom's
## speed it started at carried all of the move's time, near the camera's own limits too, where the centre
## keeps a screen that grows inside them.
func _zoom_at(level: float, seconds: float) -> float:
	var eased: float = TalkShot.ease_along(seconds / _move_time)
	var carried: float = _carried(seconds, _move_time)
	return TalkShot.zoom_along(_from_zoom, level, eased) * exp(_from_zoom_rate * carried)


## How far, in seconds of the speed the move started at, a carry of carry_time seconds still takes the
## camera seconds into the move: none with a carry of no time.
func _carried(seconds: float, carry_time: float) -> float:
	return TalkShot.carry_along(seconds / carry_time) * carry_time if carry_time > 0.0 else 0.0


## How long the speed a move starts at may carry on each axis before it dies out: all of the move's time,
## or less where it would take an edge of the screen past the camera's own limits, as a wall where a lean
## to her ends does on the way back, so the camera slows to rest inside the limit, not on it. Worked out
## on the move's first step, toward centre at zoom level, with the room its eased way leaves each edge at
## each step of step seconds: a way back that zooms out, or a lean away from the wall, leaves more. A wall
## on one axis leaves the other's carry whole.
func _carry_time_within_limits(centre: Vector2, level: float, step: float) -> Vector2:
	var carry: Vector2 = Vector2(_move_time, _move_time)
	for axis: int in 2:
		for side: float in [1.0, -1.0]:
			carry[axis] = minf(carry[axis], _carry_time_to_edge(centre, level, step, axis, side))
	return carry


## The carry's time for one edge of the screen on axis: the right or bottom one with side 1, the left or
## top one with -1. The room it has at each step is from where the move's eased way and its zoom put it,
## the zoom's speed carried, to the limit; the carry takes it on at the camera's speed on that axis.
func _carry_time_to_edge(centre: Vector2, level: float, step: float, axis: int, side: float) -> float:
	var half_screen: float = _screen()[axis] / 2.0
	var far: Vector2 = Vector2(camera.limit_right, camera.limit_bottom)
	var near: Vector2 = Vector2(camera.limit_left, camera.limit_top)
	var limit: float = far[axis] if side > 0.0 else near[axis]
	var rooms: PackedFloat32Array = PackedFloat32Array()
	for steps: int in range(1, ceili(_move_time / step) + 1):
		var seconds: float = steps * step
		var eased: float = TalkShot.ease_along(seconds / _move_time)
		var edge: float = lerpf(_from_centre[axis], centre[axis], eased) \
				+ side * half_screen / _zoom_at(level, seconds)
		rooms.append(side * (limit - edge))
	return TalkShot.carry_time_within(rooms, side * _from_velocity[axis], step, _move_time)


## Puts the camera at centre and zoom level, keeping how fast it went there for the next move to start at.
func _place(centre: Vector2, level: float, delta: float) -> void:
	_velocity = (centre - camera.global_position) / delta
	_zoom_rate = log(level / camera.zoom.x) / delta
	camera.global_position = centre
	camera.zoom = Vector2.ONE * level


## The man and who talks to him, as one rect in the level. A talker with no get_figure() counts as where
## she stands.
func _figures() -> Rect2:
	return _drawn_rect_of(_man_figure, camera.player).merge(_drawn_rect_of(_talker_figure, _talker))


func _drawn_rect_of(figure: Node2D, stand_in: Node2D) -> Rect2:
	return drawn_rect(figure) if is_instance_valid(figure) else Rect2(stand_in.global_position, Vector2.ZERO)


## The part of the screen the figures may take: under the wheel by Head Gap, over where the bottom bar ends by
## Feet Gap (whether or not the bars show, so the shot is the same), and Side Gap in from each side. For a
## close shot, under the top bar by Head Gap instead, so the figures may reach up past the wheel's bottom.
func _room(close: bool) -> Rect2:
	var screen: Vector2 = _screen()
	var top: float = (screen.y * bar_share if close else _balloon.get_answers_rect().end.y) + head_gap
	var bottom: float = maxf(top + 1.0, screen.y * (1.0 - bar_share) - feet_gap)
	return Rect2(side_gap, top, screen.x - 2.0 * side_gap, bottom - top)


func _screen() -> Vector2:
	return camera.get_viewport_rect().size


## The side of whoever has the turn, seen from the man: the talker's while she speaks, his own once the
## answers are due, shown or waiting. 0 with the two in the same place.
func _turn_side() -> float:
	var talker: Node2D = _talker_figure if is_instance_valid(_talker_figure) else _talker
	var talker_side: float = signf(talker.global_position.x - camera.player.global_position.x)
	return -talker_side if _balloon.is_mans_turn() else talker_side


## Closes the man's hurtbox if it is open; one something else closed, as a demon's hold, is left to it.
func _close_hurtbox() -> void:
	for child: Node in camera.player.get_children():
		if child is Hurtbox:
			if not (child as Hurtbox).is_closed():
				_hurtbox = child as Hurtbox
				_hurtbox.set_closed(true)
			return


func _make_bar(preset: Control.LayoutPreset) -> ColorRect:
	var bar: ColorRect = ColorRect.new()
	bar.color = bars_color
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.add_child(bar)
	bar.set_anchors_and_offsets_preset(preset)
	return bar


func _bars_come_in() -> void:
	if _shows_bars():
		_tween_bars(1.0, bars_fade_time if _reduces_motion() else bars_in_time, Tween.EASE_OUT)


func _bars_go_out() -> void:
	if _bars_in > 0.0:
		_tween_bars(0.0, bars_fade_time if _reduces_motion() else bars_out_time, Tween.EASE_IN)


func _tween_bars(to: float, time: float, easing: Tween.EaseType) -> void:
	if _bars_tween != null:
		_bars_tween.kill()
	_bars_tween = create_tween()
	_bars_tween.set_trans(Tween.TRANS_LINEAR if _reduces_motion() else Tween.TRANS_CUBIC).set_ease(easing)
	_bars_tween.tween_method(_set_bars_in, _bars_in, to, time)


## The player changed an option. Cinematic bars and Reduce motion count at once for the bars a
## holder or a talk has in: they are all the way in or out in that frame, with no slide or fade,
## since the options change in the pause, where a tween waits for the game to run. The camera of a
## talk under way keeps the Reduce motion it began with.
func _on_option_changed(section: String, key: String) -> void:
	if section != GameSettings.SECTION_EFFECTS or key not in BARS_OPTIONS or not is_inside_tree():
		return
	if _bars_tween != null:
		_bars_tween.kill()
	var wanted: bool = not _bar_holders.is_empty() or is_instance_valid(_balloon)
	_set_bars_in(1.0 if wanted and _shows_bars() else 0.0)


## Show Bars here, unless the player turned the Cinematic bars option off.
func _shows_bars() -> bool:
	return show_bars and (_settings == null or _settings.is_cinematic_bars_on())


## Reduce Motion here, or the player's Reduce motion option.
func _reduces_motion() -> bool:
	return reduce_motion or (_settings != null and _settings.is_reduce_motion_on())


## Draws the bars amount of the way in: sliding, at that share of their height, or, with Reduce Motion, at
## their whole height and that opaque.
func _set_bars_in(amount: float) -> void:
	_bars_in = amount
	var reduced: bool = _reduces_motion()
	var height: float = bar_share * _screen().y * (1.0 if reduced else amount)
	_top_bar.offset_top = 0.0
	_top_bar.offset_bottom = height
	_bottom_bar.offset_top = -height
	_bottom_bar.offset_bottom = 0.0
	var alpha: float = amount if reduced else 1.0
	_top_bar.modulate.a = alpha
	_bottom_bar.modulate.a = alpha
	_bars.visible = amount > 0.0
