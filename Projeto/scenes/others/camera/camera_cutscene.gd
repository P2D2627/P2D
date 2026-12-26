class_name CameraCutscene
extends Node

## A short camera cutscene.

## The cutscene started: the camera is about to leave the man.
signal started
## The camera got to shot, or a skip passed it.
signal shot_reached(shot: CameraShot)
## Event was marked in GameState; Main saves, so a death does not undo it.
signal event_marked
## The camera is back with the man, who moves again on the next physics frame.
signal finished

## The group every cutscene joins, where Main finds them.
const GROUP: StringName = &"camera_cutscenes"
## Name of the cutscene's change to the man's movement, and of what keeps his crucifix down.
const SOURCE: StringName = &"camera_cutscene"
## A move's way is shown to the ActivityTracker as screens along it.
const WAY_STEP: float = 0.5
const WAY_MOST: int = 64

## The level's camera, which the cutscene moves.
@export var camera: GameCamera
## The man who waits while it plays.
@export var player: Player
## The camera zone that starts it the first time the man is inside it.
@export var trigger_zone: CameraZone
## Or the area that does, the first time he stands on its floor, such as a save point's.
@export var trigger_area: Area2D
## With a talk_ended(cue) signal connected to play_after_talk(), the talk whose end starts it.
@export var talk_cue: String = ""
## The GameState event that says it was seen, so it plays once in the game.
@export var event: StringName = &""
## With Cuts To The Shots off, seconds the camera takes to come back to the man after the last shot.
@export_range(0.1, 10.0, 0.1, "suffix:s") var return_time: float = 2.0
## What ends it at once.
@export var skip_action: StringName = &"jump"
## On: the level waits while it plays; only it, the camera and Keep Running go on.
@export var pauses_the_level: bool = false
## What runs on while it pauses the level, as the gates it shows.
var keep_running: Array[Node] = []
## Seconds before Skip Action can end it, so a press made just before it started does not.
@export_range(0.0, 3.0, 0.05, "suffix:s") var skip_delay: float = 0.5
## On, with Cuts To The Shots off: a move between places too far apart for one screen pulls back half way.
@export var zoom_out_to_travel: bool = true

@export_group("Cut")
@export var cuts_to_the_shots: bool = true
@export_range(0.0, 2.0, 0.05, "suffix:s") var lean_time: float = 0.2
@export_range(0.0, 600.0, 10.0, "suffix:px") var lean_distance: float = 0.0
@export_range(0.5, 1.0, 0.01) var cut_zoom: float = 0.9
@export_range(1.0, 2.0, 0.01) var close_in: float = 1.3
@export_range(0.5, 10.0, 0.05, "suffix:s") var close_in_time: float = 3.0
@export_range(0.0, 3.0, 0.05, "suffix:s") var settle_time: float = 0.6
@export_range(0.0, 1.0, 0.01) var gate_shake: float = 0.3

@export_group("Motion Blur")
## With Cuts To The Shots off, how much of each frame's move the screen streaks along.
@export_range(0.0, 2.0, 0.05) var motion_blur: float = 0.0
## With Cuts To The Shots off, the longest streak, in px of the screen.
@export_range(0.0, 200.0, 1.0, "suffix:px") var max_blur: float = 40.0

@export_group("Replay")
## The phase whose first death shows it once more, as the level starts over there.
@export_range(0, 9) var replay_phase: int = 0
## The GameState event that says it was shown again, so only the first death brings it back.
@export var replay_event: StringName = &""
## Seconds after the level starts before it plays again, so the screen is back from black first.
@export_range(0.0, 5.0, 0.05, "suffix:s") var replay_delay: float = 0.8

## True while it plays.
var _playing: bool = false
## True while Trigger Zone or Trigger Area can still start it.
var _watching: bool = false
var _shots: Array[CameraShot] = []
## The shot the camera goes to or stays on; the number of shots while it goes back to the man.
var _index: int = 0
var _leaning: bool = false
var _is_still: bool = false
var _shown_gates: Array[Gate] = []
## True while the camera stays on the shot at _index.
var _holding: bool = false
## Seconds since the camera left for the shot at _index, or since it got there while it stays.
var _time: float = 0.0
## Seconds since it started, for Skip Delay.
var _elapsed: float = 0.0
## Where the current move starts and ends: the screen's middle and the zoom.
var _from_centre: Vector2 = Vector2.ZERO
var _from_zoom: float = 1.0
var _to_centre: Vector2 = Vector2.ZERO
var _to_zoom: float = 1.0
## The zoom half way through the move, further out than both ends when the move pulls back.
var _mid_zoom: float = 1.0
var _move_time: float = 1.0
## Where the camera was on the man when it started, to come back to.
var _home_centre: Vector2 = Vector2.ZERO
var _home_zoom: float = 1.0
## Where the camera was on the last physics frame, for the streak.
var _last_centre: Vector2 = Vector2.ZERO
## No run and no jump while it plays.
var _modifier: MovementModifier = MovementModifier.new(0.0, 1.0, true)
## While it pauses the level: each node it keeps running, with the process mode it had.
var _kept_modes: Dictionary[Node, ProcessMode] = {}

@onready var _progress: GameProgress = get_node_or_null(^"/root/GameState") as GameProgress
@onready var _run_stats: GameRunStats = get_node_or_null(^"/root/RunStats") as GameRunStats
@onready var _settings: GameSettings = get_node_or_null(^"/root/Settings") as GameSettings


## Joins the group on entering the tree, so Main finds it as soon as it adds the level.
func _enter_tree() -> void:
	add_to_group(GROUP)


## Gone with its level mid-play: the level it paused must not stay paused.
func _exit_tree() -> void:
	_unpause_the_level()


func _ready() -> void:
	for child: Node in get_children():
		if child is CameraShot:
			_shots.append(child as CameraShot)
	assert(not _shots.is_empty(), "CameraCutscene %s: add CameraShot children." % name)
	_watching = (trigger_zone != null or trigger_area != null) and not was_seen()
	set_physics_process(_watching)
	if replay_phase > 0 and not replay_event.is_empty():
		# Paused with the level, and counted in physics frames, as the cutscene moves.
		get_tree().create_timer(replay_delay, false, true).timeout.connect(replay)


func _physics_process(delta: float) -> void:
	if _playing:
		_advance(delta)
	elif _watching and is_instance_valid(player) and _is_triggered():
		play()


func _is_triggered() -> bool:
	if trigger_zone != null and trigger_zone.has_point(player.global_position):
		return true
	return trigger_area != null and player.is_on_floor() and trigger_area.overlaps_body(player)


## True while a cutscene of tree pauses the level: Main's Pause then does nothing.
static func holds_the_game(tree: SceneTree) -> bool:
	for node: Node in tree.get_nodes_in_group(GROUP):
		if not (node as CameraCutscene)._kept_modes.is_empty():
			return true
	return false


static func playing_in(tree: SceneTree) -> CameraCutscene:
	for node: Node in tree.get_nodes_in_group(GROUP):
		if (node as CameraCutscene).is_playing():
			return node as CameraCutscene
	return null


## True once it was seen in the game: its Event is marked in GameState.
func was_seen() -> bool:
	return not event.is_empty() and _progress != null and _progress.has_event(event)


func is_playing() -> bool:
	return _playing


func is_a_cut() -> bool:
	return cuts_to_the_shots or _cuts()


func get_shown_view() -> Rect2:
	if not _playing or _leaning:
		return Rect2()
	return _shots[mini(_index, _shots.size() - 1)].get_view()


## For a talk_ended(cue) signal: plays it when the talk was from Talk Cue (any.
func play_after_talk(cue: String) -> void:
	if talk_cue.is_empty() or cue == talk_cue:
		play()


## Starts it, and says whether it did.
func play() -> bool:
	if was_seen() or not _can_start():
		return false
	_begin(event)
	return true


## Plays it once more, as Replay Delay after the level starts does, and says whether it did.
func replay() -> bool:
	if not is_replay_due() or not _can_start():
		return false
	_begin(replay_event)
	return true


## True while replay() would show it again, the camera and the man allowing: it was seen.
func is_replay_due() -> bool:
	return (replay_phase > 0 and not replay_event.is_empty() and was_seen() and _progress != null
			and not _progress.has_event(replay_event) and _run_stats != null
			and _run_stats.get_phase() == replay_phase and _run_stats.deaths_in_phase(replay_phase) > 0)


## The camera leaves the man, and mark, when one is given, is marked in GameState.
func _begin(mark: StringName) -> void:
	_playing = true
	_watching = false
	if not mark.is_empty() and _progress != null:
		_progress.mark_event(mark)
		event_marked.emit()
	# Home is where the camera was on the man: right after a talk.
	_home_centre = camera.get_home_centre()
	_home_zoom = camera.get_home_zoom()
	_last_centre = camera.global_position
	_index = 0
	_holding = false
	_time = 0.0
	_elapsed = 0.0
	camera.direct()
	_hold_the_man()
	if pauses_the_level:
		_pause_the_level()
	if cuts_to_the_shots:
		_leaning = true
		_from_centre = camera.global_position
		_show_the_shots()
	else:
		_start_move()
	set_physics_process(true)
	started.emit()


func _can_start() -> bool:
	return (not _playing and not _shots.is_empty() and is_instance_valid(camera)
			and is_instance_valid(player) and not player.is_dead() and not player.is_grabbed()
			and not camera.is_directed())


func _advance(delta: float) -> void:
	_elapsed += delta
	if (not skip_action.is_empty() and _elapsed >= skip_delay
			and Input.is_action_just_pressed(skip_action)):
		_skip()
		return
	_time += delta
	if cuts_to_the_shots:
		_advance_by_cuts()
		return
	if _holding:
		camera.set_motion_blur(Vector2.ZERO)
		if _time >= _shots[_index].hold_time:
			_index += 1
			_holding = false
			_time = 0.0
			_start_move()
		return
	var done: float = 1.0 if _cuts() else clampf(_time / _move_time, 0.0, 1.0)
	_place(0.5 - 0.5 * cos(PI * done))
	if done < 1.0:
		return
	if _index >= _shots.size():
		_finish(_cuts())
		return
	_holding = true
	_time = 0.0
	_reach(_shots[_index])


func _advance_by_cuts() -> void:
	if _leaning:
		if _time < lean_time:
			_lean()
			return
		_leaning = false
		_cut_to_the_shot()
		return
	_is_still = _is_still or _cuts()
	if not _holding and _time >= minf(settle_time, close_in_time):
		_holding = true
		_reach(_shots[_index])
	if not _is_still and _a_shown_gate_slides():
		camera.hold_shake(gate_shake)
	if _time < close_in_time:
		if not _is_still:
			_close_in()
		return
	_index += 1
	if _index < _shots.size():
		_cut_to_the_shot()
		return
	_cut_to(_home_centre, _home_zoom)
	_finish(true)


func _a_shown_gate_slides() -> bool:
	for index: int in _shown_gates.size():
		if is_instance_valid(_shown_gates[index]) and _shown_gates[index].is_sliding():
			return true
	return false


func _lean() -> void:
	if _cuts():
		return
	var way: Vector2 = (_shots[0].get_view().get_center() - _from_centre).limit_length(lean_distance)
	var done: float = _time / lean_time
	camera.global_position = _from_centre + way * done * done


func _cut_to_the_shot() -> void:
	var view: Rect2 = _shots[_index].get_view()
	_time = 0.0
	_holding = false
	_is_still = _cuts()
	_from_zoom = _zoom_at_the_cut(view)
	_from_centre = camera.centre_to_show(view, _from_zoom)
	_to_zoom = _from_zoom * close_in
	_to_centre = camera.centre_to_show(view, _to_zoom)
	_mid_zoom = _from_zoom
	_shown_gates.clear()
	for node: Node in get_tree().get_nodes_in_group(Gate.GROUP):
		if view.intersects((node as Gate).shut_rect()):
			_shown_gates.append(node as Gate)
	_cut_to(_from_centre, _from_zoom)


func _zoom_at_the_cut(view: Rect2) -> float:
	return minf(camera.zoom_to_show(view), _home_zoom * cut_zoom)


func _close_in() -> void:
	var eased: float = smoothstep(0.0, 1.0, _time / close_in_time)
	camera.global_position = _centre_at(eased)
	camera.zoom = Vector2.ONE * _zoom_at(eased)


func _cut_to(centre: Vector2, level: float) -> void:
	camera.global_position = centre
	camera.zoom = Vector2.ONE * level
	camera.reset_physics_interpolation()


func _show_the_shots() -> void:
	var screens: Array[Rect2] = [_screen_at(_home_centre, _home_zoom)]
	for shot: CameraShot in _shots:
		var level: float = _zoom_at_the_cut(shot.get_view())
		screens.append(_screen_at(camera.centre_to_show(shot.get_view(), level), level))
	camera.show_the_way(screens)


## From where the camera is to the shot at _index, or back to the man after the last.
func _start_move() -> void:
	_from_centre = camera.global_position
	_from_zoom = camera.zoom.x
	if _index < _shots.size():
		var shot: CameraShot = _shots[_index]
		var view: Rect2 = shot.get_view()
		_to_zoom = _home_zoom if shot.keep_zoom else camera.zoom_to_show(view)
		_to_centre = camera.centre_to_show(view, _to_zoom)
		_move_time = shot.travel_time
	else:
		_to_zoom = _home_zoom
		_to_centre = _home_centre
		_move_time = return_time
	_mid_zoom = minf(_from_zoom, _to_zoom)
	if zoom_out_to_travel:
		var both: Rect2 = _screen_at(_from_centre, _from_zoom).merge(_screen_at(_to_centre, _to_zoom))
		_mid_zoom = minf(_mid_zoom, camera.zoom_to_show(both))
	_show_the_way()


## Puts the camera eased of the way along the move.
func _place(eased: float) -> void:
	camera.global_position = _centre_at(eased)
	camera.zoom = Vector2.ONE * _zoom_at(eased)
	if _cuts():
		camera.reset_physics_interpolation()
		camera.set_motion_blur(Vector2.ZERO)
		_last_centre = camera.global_position
		return
	var step: Vector2 = (camera.global_position - _last_centre) * camera.zoom.x
	_last_centre = camera.global_position
	camera.set_motion_blur((step * motion_blur).limit_length(max_blur))


## The player's Reduce motion option: each move is a cut.
func _cuts() -> bool:
	return _settings != null and _settings.is_reduce_motion_on()


## The middle of the screen eased of the way along the move: a straight line.
func _centre_at(eased: float) -> Vector2:
	return _from_centre.lerp(_to_centre, eased)


## The zoom eased of the way along the move: evenly in scale.
func _zoom_at(eased: float) -> float:
	var from: float = log(_from_zoom)
	var to: float = log(_to_zoom)
	var mid: float = log(_mid_zoom)
	var level: float = lerpf(from, to, eased)
	if mid < minf(from, to):
		# A curve through from, mid (half way) and to.
		var control: float = 2.0 * mid - 0.5 * (from + to)
		var rest: float = 1.0 - eased
		level = rest * rest * from + 2.0 * eased * rest * control + eased * eased * to
	return exp(level)


## Shows the camera's ActivityTracker the screens the move passes, ends included.
func _show_the_way() -> void:
	var start: Rect2 = _screen_at(_from_centre, _from_zoom)
	var end: Rect2 = _screen_at(_to_centre, _to_zoom)
	var shortest: float = minf(minf(start.size.x, start.size.y), minf(end.size.x, end.size.y))
	var steps: int = clampi(ceili(_from_centre.distance_to(_to_centre) / (shortest * WAY_STEP)), 1,
			WAY_MOST - 1)
	var screens: Array[Rect2] = []
	for index: int in steps + 1:
		var along: float = float(index) / steps
		screens.append(_screen_at(_centre_at(along), _zoom_at(along)))
	camera.show_the_way(screens)


## What the screen shows with its middle at centre and zoom level, in the level.
func _screen_at(centre: Vector2, level: float) -> Rect2:
	var size: Vector2 = camera.get_viewport_rect().size / level
	return Rect2(centre - size / 2.0, size)


func _reach(shot: CameraShot) -> void:
	shot_reached.emit(shot)
	shot.arrived.emit()


## Every shot not reached yet says so, and the camera cuts back to the man.
func _skip() -> void:
	var first: int = _index + 1 if _holding else _index
	for index: int in range(first, _shots.size()):
		_reach(_shots[index])
	_cut_to(_home_centre, _home_zoom)
	_finish(true)


func _finish(at_rest: bool) -> void:
	_playing = false
	_unpause_the_level()
	set_physics_process(false)
	camera.release(at_rest)
	finished.emit()
	_let_the_man_go()


## The level waits; it, the camera and Keep Running go on.
func _pause_the_level() -> void:
	var running: Array[Node] = [self, camera]
	running.append_array(keep_running)
	for node: Node in running:
		if is_instance_valid(node) and not _kept_modes.has(node):
			_kept_modes[node] = node.process_mode
			node.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true


func _unpause_the_level() -> void:
	if _kept_modes.is_empty():
		return
	for node: Node in _kept_modes:
		if is_instance_valid(node):
			node.process_mode = _kept_modes[node]
	_kept_modes.clear()
	get_tree().paused = false


## While it plays, the man stands still, with no run, no jump and no crucifix, and no hit lands.
func _hold_the_man() -> void:
	player.add_movement_modifier(SOURCE, _modifier)
	player.hold_still()
	var crucifix: Crucifix = player.get_node_or_null(^"Crucifix") as Crucifix
	if crucifix != null:
		crucifix.block(SOURCE, true)
	var hurtbox: Hurtbox = _find_hurtbox()
	if hurtbox != null:
		hurtbox.set_closed(true)


## On the next physics frame, so the press of Skip Action that ended it does not also make him.
func _let_the_man_go() -> void:
	await get_tree().physics_frame
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	player.remove_movement_modifier(SOURCE)
	player.let_go()
	var crucifix: Crucifix = player.get_node_or_null(^"Crucifix") as Crucifix
	if crucifix != null:
		crucifix.unblock(SOURCE)
	var hurtbox: Hurtbox = _find_hurtbox()
	if hurtbox != null:
		hurtbox.set_closed(false)


func _find_hurtbox() -> Hurtbox:
	for child: Node in player.get_children():
		if child is Hurtbox:
			return child as Hurtbox
	return null
