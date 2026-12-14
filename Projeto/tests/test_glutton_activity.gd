# Checks the glutton as a member of the ActivityTracker: asleep at rest far off the screen, awake near it.
extends "res://tests/support/player_test.gd"

const GLUTTON_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/glutton.tscn")
const LEVEL_PATH: String = "res://scenes/levels/gluttony/level2.tscn"
const FLOOR_HALF_WIDTH: float = 30000.0
const ABOVE_FLOOR: Vector2 = Vector2(0.0, -2.0)
## Where the glutton stands, in px from the man's start: far past Sleep Margin.
const POST: float = 6000.0
## The man's run, in px a physics frame: 720 px/s.
const RUN_STEP: float = 12.0
const SETTLE_FRAMES: int = 60
## Long enough for its first spit to come due.
const SPIT_FRAMES: int = 900
## Level 2's gluttons land and go to sleep in these frames.
const LEVEL_FRAMES: int = 120

var _camera: Camera2D
var _tracker: ActivityTracker
var _player: Player


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")),
			int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	await process_frame
	var results: Array[bool] = []
	results.append(await _most_of_level_2_sleeps_at_the_start())
	make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	_camera = Camera2D.new()
	root.add_child(_camera)
	_camera.make_current()
	_tracker = ActivityTracker.new()
	root.add_child(_tracker)
	_player = await spawn_on_floor(ABOVE_FLOOR)
	if _player == null:
		results.append(report(false, "the man lands"))
		finish(results)
		return
	put_a_stand_in(_player)
	var glutton: Glutton = GLUTTON_SCENE.instantiate() as Glutton
	glutton.position = ABOVE_FLOOR + Vector2(POST, 0.0)
	root.add_child(glutton)
	await _steps(SETTLE_FRAMES + _tracker.cycle_frames)
	var x: float = glutton.global_position.x
	await _steps(SETTLE_FRAMES)
	results.append(report(_tracker.is_asleep(glutton) and glutton.is_on_floor() and glutton.global_position.x == x,
			"a glutton far off the screen sleeps on its floor and stands still"))

	var asleep_in_sight: int = 0
	while glutton.global_position.x - _player.global_position.x > glutton.stats.sight_distance / 2.0:
		await _move_screen(RUN_STEP)
		var away: float = glutton.global_position.x - _player.global_position.x
		if _tracker.is_asleep(glutton) and (away < glutton.stats.sight_distance
				or away < root.get_visible_rect().size.x / 2.0):
			asleep_in_sight += 1
	results.append(report(asleep_in_sight == 0,
			"as the man runs up, it is awake on every frame he is on its screen or in its sight: asleep on %d"
			% asleep_in_sight))
	var warned: bool = await wait_until(func() -> bool: return glutton.get_state() == Glutton.State.WARNING,
			SPIT_FRAMES)
	results.append(report(warned, "woken, it vomits at the man"))
	await _move_screen(-POST)
	await _steps(1)
	results.append(report(warned and not _tracker.is_asleep(glutton) and not glutton.get_state() in [Glutton.State.IDLE,
			Glutton.State.PATROL],
			"in the middle of a vomit, far off the screen, it stays awake"))
	var asleep: bool = await wait_until(func() -> bool: return _tracker.is_asleep(glutton), SPIT_FRAMES)
	results.append(report(asleep and glutton.get_state() in [Glutton.State.IDLE, Glutton.State.PATROL],
			"done vomiting, it sleeps again: %s" % Glutton.State.find_key(glutton.get_state())))
	finish(results)


func _most_of_level_2_sleeps_at_the_start() -> bool:
	var level: Node = (load(LEVEL_PATH) as PackedScene).instantiate()
	root.add_child(level)
	await _steps(LEVEL_FRAMES)
	var tracker: ActivityTracker = get_first_node_in_group(ActivityTracker.TRACKER_GROUP) as ActivityTracker
	# Their vomit joins them in the group's node, so only the gluttons count.
	var glutton_nodes: Array[Node] = level.get_node(^"Gluttons").get_children().filter(
			func(node: Node) -> bool: return node is Glutton)
	var gluttons: int = glutton_nodes.size()
	# The backdrop's rocks (ParallaxSprite) are members too, as in level 1.
	var rocks: int = level.find_children("*", "Sprite2D", true, false).filter(
			func(node: Node) -> bool: return node is ParallaxSprite).size()
	var members: int = tracker.get_member_count() - rocks
	var awake: int = glutton_nodes.filter(func(node: Node) -> bool: return not tracker.is_asleep(node)).size()
	level.queue_free()
	await _steps(2)
	return report(members == gluttons and awake < gluttons / 2,
			"Level 2: %d of its %d gluttons joined (%d rocks apart), %d awake at the start"
			% [members, gluttons, rocks, awake])


## Moves the man, and the screen with him, by dx px, and lets a frame run whole.
func _move_screen(dx: float) -> void:
	_player.global_position.x += dx
	_camera.position.x = _player.global_position.x
	await _steps(1)


## Lets frames run whole: the physics, where the tracker checks, and then the process.
func _steps(frames: int) -> void:
	for _frame: int in frames:
		await physics_frame
		await process_frame
