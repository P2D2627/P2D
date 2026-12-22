class_name ActivityTracker
extends Node
## Puts to sleep what is at rest and far off the screen, and wakes it as the screen comes near.

## The group the tracker is in, for the members to find it, and the one its members are in.
const TRACKER_GROUP: StringName = &"activity_tracker"
const MEMBER_GROUP: StringName = &"activity"
## What a member answers: the world rect where it is or acts (required).
const RECT_METHOD: StringName = &"get_activity_rect"
const SLEEP_METHOD: StringName = &"can_sleep"
## Runs before the nodes it puts to sleep and wakes.
const PHYSICS_PRIORITY: int = -100

## How near the screen, in px, a member's rect has to come to wake it.
@export_range(0.0, 4000.0, 8.0, "suffix:px") var wake_margin: float = 480.0
## How far off the screen, in px, a member's rect has to be to put it to sleep, once it can sleep.
@export_range(0.0, 8000.0, 8.0, "suffix:px") var sleep_margin: float = 960.0
## Physics frames over which every member is checked once.
@export_range(1, 60, 1) var cycle_frames: int = 6
## Off, every member is awake, as with no tracker, so the cost can be compared while playing.
@export var enabled: bool = true:
	set(value):
		enabled = value
		_had_screen = false
		if not enabled:
			_wake_all()

## The man, or whatever the camera follows: a screen's worth round him counts as the screen.
var focus: Node2D = null
## More of the world that counts as the screen, in the level.
var extra_views: Array[Rect2] = []:
	set(value):
		extra_views = value
		_had_screen = false

## Every member, in the order they are checked in, and the next to check.
var _members: Array[Node] = []
var _next: int = 0
## Each member answers can_sleep() or not: found once, as it joins.
var _asks_before_sleep: Dictionary[Node, bool] = {}
## The members asleep, each with its own process mode, given back as it wakes.
var _asleep: Dictionary[Node, ProcessMode] = {}
## The screen's middle and Focus's place on the last frame with a camera, and whether there was one.
var _last_center: Vector2 = Vector2.ZERO
var _last_focus: Vector2 = Vector2.ZERO
var _had_screen: bool = false


## For a member: joins the tracker the level has, if any.
static func join(member: Node) -> void:
	member.add_to_group(MEMBER_GROUP)
	var tracker: ActivityTracker = member.get_tree().get_first_node_in_group(TRACKER_GROUP) as ActivityTracker
	if tracker != null:
		tracker._add(member)


func _enter_tree() -> void:
	add_to_group(TRACKER_GROUP)


func _ready() -> void:
	assert(sleep_margin >= wake_margin, "ActivityTracker: Sleep Margin must be no less than Wake Margin.")
	process_physics_priority = PHYSICS_PRIORITY
	for member: Node in get_tree().get_nodes_in_group(MEMBER_GROUP):
		_add(member)


func _physics_process(_delta: float) -> void:
	if not enabled:
		return
	var viewport: Viewport = get_viewport()
	if viewport.get_camera_2d() == null:
		_had_screen = false
		_wake_all()
		return
	var screen: Rect2 = viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect()
	var views: Array[Rect2] = [screen]
	var center: Vector2 = screen.get_center()
	var jumped: bool = not _had_screen or center.distance_to(_last_center) > wake_margin
	if is_instance_valid(focus):
		views.append(Rect2(focus.global_position - screen.size / 2.0, screen.size))
		jumped = jumped or focus.global_position.distance_to(_last_focus) > wake_margin
		_last_focus = focus.global_position
	views.append_array(extra_views)
	var wake_areas: Array[Rect2] = []
	var sleep_areas: Array[Rect2] = []
	for view: Rect2 in views:
		wake_areas.append(view.grow(wake_margin))
		sleep_areas.append(view.grow(sleep_margin))
	_had_screen = true
	_last_center = center
	if jumped:
		for member: Node in _members:
			_check(member, wake_areas, sleep_areas)
		_next = 0
		return
	for _index: int in ceili(float(_members.size()) / cycle_frames):
		if _next >= _members.size():
			_next = 0
		_check(_members[_next], wake_areas, sleep_areas)
		_next += 1


## How many members the tracker runs, and how many of them are awake, for the debug overlay.
func get_member_count() -> int:
	return _members.size()


func get_awake_count() -> int:
	return _members.size() - _asleep.size()


## True while member is asleep.
func is_asleep(member: Node) -> bool:
	return _asleep.has(member)


func _add(member: Node) -> void:
	if _asks_before_sleep.has(member):
		return
	assert(member.has_method(RECT_METHOD), "ActivityTracker: a member needs get_activity_rect().")
	_members.append(member)
	_asks_before_sleep[member] = member.has_method(SLEEP_METHOD)
	member.tree_exiting.connect(_remove.bind(member), CONNECT_ONE_SHOT)


func _remove(member: Node) -> void:
	_members.erase(member)
	_asks_before_sleep.erase(member)
	_asleep.erase(member)


func _check(member: Node, wake_areas: Array[Rect2], sleep_areas: Array[Rect2]) -> void:
	var rect: Rect2 = member.call(RECT_METHOD)
	if _asleep.has(member):
		if _meets_any(rect, wake_areas):
			_wake(member)
	elif not _meets_any(rect, sleep_areas) \
			and (not _asks_before_sleep[member] or member.call(SLEEP_METHOD)):
		_asleep[member] = member.process_mode
		member.process_mode = Node.PROCESS_MODE_DISABLED


## True when rect touches one of areas, borders included.
func _meets_any(rect: Rect2, areas: Array[Rect2]) -> bool:
	for area: Rect2 in areas:
		if rect.intersects(area, true):
			return true
	return false


func _wake_all() -> void:
	for member: Node in _asleep.keys():
		_wake(member)


func _wake(member: Node) -> void:
	member.process_mode = _asleep[member]
	_asleep.erase(member)
