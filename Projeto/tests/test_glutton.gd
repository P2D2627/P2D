# Checks the glutton, level 2's demon (S3.27): it and the level-1 dog are both a DemonBase, with the
# Charm's hook; its stats file has the values the group asked for, and its body has round ends, as
# its art, standing on its feet. It walks to and fro along its own floor at Patrol Speed, turned
# back by the end of its floor and by a wall, and never leaves the floor: no jump. The crucifix
# pushes it Weight times less far than a dog: slower toward the man, faster away, sliding off as it
# stands, and never off the end of its floor.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_glutton.gd
extends "res://tests/support/player_test.gd"

const GLUTTON_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/glutton.tscn")
const DOG_SCENE: PackedScene = preload("res://scenes/characters/demon/demon.tscn")
const STATS_PATH: String = "res://scenes/characters/demon/glutton/glutton_stats.tres"
const CRUCIFIX_NODE: NodePath = ^"Crucifix"
## How far, in px, the bottom of its body may be off its feet.
const SIZE_TOLERANCE: float = 1.0
## The values the group asked for: the spit, the pour, the puddle and the bounce.
const SPIT_DAMAGE: float = 20.0
const POUR_SP_PER_SECOND: float = 10.0
const PUDDLE_SP_PER_SECOND: float = 5.0
const BOUNCE_JUMP_SHARE: float = 1.75
## A glutton is put a little over the floor, at y = 0, and lands on it.
const SPAWN_Y: float = -2.0
## A quick walk, so the cases are short, with no pause at the ends.
const WALK_SPEED: float = 300.0
const WIDE_PATROL: float = 2000.0
const FLOOR_HALF_WIDTH: float = 400.0
const WATCH_FRAMES: int = 400
## How far, in px, a glutton walking on its floor may rise or sink: it stands a fraction of a px
## over it.
const FLOOR_TOLERANCE: float = 1.0
## The wall in the wall case, from x = WALL_LEFT to WALL_RIGHT.
const WALL_LEFT: float = 200.0
const WALL_RIGHT: float = 260.0
const WALL_HEIGHT: float = 300.0
## Two seconds: the glutton gets to the wall in half of one and walks back for the rest.
const WALL_FRAMES: int = 120
## The crucifix cases: the man stands MAN_X from where the glutton is put, its crucifix reaching the
## glutton, which walks at WEIGHT_WALK_SPEED, the level's Patrol Speed. Its speed is read over
## WEIGHT_FRAMES, once WEIGHT_SETTLE_FRAMES have gone since the crucifix went up, within
## SPEED_TOLERANCE px/s: a frame's push is read a frame late at the start and the end.
const MAN_X: float = -120.0
const WEIGHT_WALK_SPEED: float = 90.0
const SETTLE_FRAMES: int = 60
const WEIGHT_SETTLE_FRAMES: int = 5
const WEIGHT_FRAMES: int = 20
const SPEED_TOLERANCE: float = 3.5
## The edge case: the floor ends at EDGE_X, the glutton stands EDGE_GAP px from it, and the push
## has EDGE_FRAMES to take it there; its middle stops within EDGE_TOLERANCE px of the edge.
const EDGE_X: float = 400.0
const EDGE_GAP: float = 40.0
const EDGE_FRAMES: int = 120
const EDGE_TOLERANCE: float = 2.0


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(_the_glutton_and_the_dog_are_both_a_demon_base())
	results.append(_its_stats_file_has_the_level_values())
	results.append(await _it_walks_both_ways_and_never_leaves_its_floor())
	results.append(await _a_wall_turns_it_back())
	results.append(await _the_crucifix_pushes_it_by_its_weight())
	results.append(await _the_crucifix_never_pushes_it_off_its_floor())
	finish(results)


## Both kinds of demon extend DemonBase, which has the Charm's hook, and a glutton charmed for now
## does nothing new.
func _the_glutton_and_the_dog_are_both_a_demon_base() -> bool:
	var glutton: Node = GLUTTON_SCENE.instantiate()
	var dog: Node = DOG_SCENE.instantiate()
	var both: bool = glutton is DemonBase and dog is DemonBase
	var hook: bool = glutton.has_method(&"charm") and dog.has_method(&"charm")
	glutton.free()
	dog.free()
	return report(both and hook, "The glutton and the dog are both a DemonBase %s, with charm() %s"
			% [both, hook])


## glutton_stats.tres is a GluttonStats with the spit, the pour, the puddle and the bounce the
## group asked for, and the glutton's body has round ends, as its art, its bottom on its feet; its
## size is the art's, set in the scene.
func _its_stats_file_has_the_level_values() -> bool:
	var stats: GluttonStats = load(STATS_PATH) as GluttonStats
	var values: bool = stats != null and stats.spit_damage == SPIT_DAMAGE \
			and stats.pour_sp_per_second == POUR_SP_PER_SECOND \
			and stats.puddle_sp_per_second == PUDDLE_SP_PER_SECOND \
			and stats.bounce_jump_share == BOUNCE_JUMP_SHARE
	var glutton: Glutton = GLUTTON_SCENE.instantiate() as Glutton
	var body: CollisionShape2D = glutton.get_node(^"CollisionShape2D") as CollisionShape2D
	var rounded: bool = body.shape is CapsuleShape2D or body.shape is CircleShape2D
	var size: Vector2 = body.shape.get_rect().size
	var on_its_feet: bool = absf(body.position.y + size.y / 2.0) <= SIZE_TOLERANCE
	glutton.free()
	return report(values and rounded and on_its_feet,
			"Stats file: spit %s SP, pour %s SP/s, puddle %s SP/s, bounce %s x the jump %s; body %s, rounded %s, on its feet %s"
			% [stats.spit_damage if stats != null else -1.0,
			stats.pour_sp_per_second if stats != null else -1.0,
			stats.puddle_sp_per_second if stats != null else -1.0,
			stats.bounce_jump_share if stats != null else -1.0, values, size, rounded,
			on_its_feet])


## On a floor 800 px wide, with a patrol wider than it, the glutton walks to near each end and back,
## never faster than Patrol Speed, always on the floor and at its height, and never off its end.
func _it_walks_both_ways_and_never_leaves_its_floor() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var glutton: Glutton = await _spawn_glutton(0.0, _walking_stats(WALK_SPEED))
	var floor_y: float = glutton.position.y
	var half: float = glutton.get_half_size().x
	var lowest_x: float = INF
	var highest_x: float = -INF
	var fastest: float = 0.0
	var on_floor: bool = true
	var level: bool = true
	for _frame: int in WATCH_FRAMES:
		await physics_frame
		lowest_x = minf(lowest_x, glutton.position.x)
		highest_x = maxf(highest_x, glutton.position.x)
		fastest = maxf(fastest, absf(glutton.velocity.x))
		on_floor = on_floor and glutton.is_on_floor()
		level = level and absf(glutton.position.y - floor_y) <= FLOOR_TOLERANCE
	await _clear([ground, glutton])
	var near_ends: float = FLOOR_HALF_WIDTH - 2.0 * half
	var both_ways: bool = highest_x > near_ends and lowest_x < -near_ends
	var stays_on: bool = highest_x + half <= FLOOR_HALF_WIDTH and lowest_x - half >= -FLOOR_HALF_WIDTH
	return report(both_ways and stays_on and on_floor and level and fastest <= WALK_SPEED + 0.01,
			"Walk on an %d px floor: from x %.1f to %.1f (both ways %s, never off its end %s), at most %.1f px/s (Patrol Speed %d), always on the floor %s and at its height %s"
			% [2.0 * FLOOR_HALF_WIDTH, lowest_x, highest_x, both_ways, stays_on, fastest,
			WALK_SPEED, on_floor, level])


## A wall ahead of the glutton turns it back before its body gets into it.
func _a_wall_turns_it_back() -> bool:
	var ground: StaticBody2D = make_platform(-1000.0, 1000.0)
	var wall: StaticBody2D = make_wall(WALL_LEFT, WALL_RIGHT, -WALL_HEIGHT)
	var glutton: Glutton = await _spawn_glutton(0.0, _walking_stats(WALK_SPEED))
	var half: float = glutton.get_half_size().x
	var highest_x: float = -INF
	for _frame: int in WALL_FRAMES:
		await physics_frame
		highest_x = maxf(highest_x, glutton.position.x)
	var turned: float = highest_x - glutton.position.x
	await _clear([ground, wall, glutton])
	var stopped: bool = highest_x + half <= WALL_LEFT + FLOOR_TOLERANCE \
			and highest_x + half >= WALL_LEFT - 2.0 * FLOOR_TOLERANCE
	return report(stopped and turned > half,
			"Wall at x %d: the glutton's front got to %.1f and then it walked %.1f px back"
			% [WALL_LEFT, highest_x + half, turned])


## The man raises his crucifix with the glutton inside its reach. The push moves the glutton Weight
## times less far than a dog: walking toward the man it goes Patrol Speed less the push, walking away
## Patrol Speed plus it, and standing it slides off at the push alone.
func _the_crucifix_pushes_it_by_its_weight() -> bool:
	var toward: Array = await _speed_by_the_crucifix(-1.0, WIDE_PATROL)
	var away: Array = await _speed_by_the_crucifix(1.0, WIDE_PATROL)
	var standing: Array = await _speed_by_the_crucifix(1.0, 0.0)
	var push: float = toward[1]
	var fine: bool = push > 0.0 and push < WEIGHT_WALK_SPEED \
			and absf(toward[0] - (push - WEIGHT_WALK_SPEED)) <= SPEED_TOLERANCE \
			and absf(away[0] - (WEIGHT_WALK_SPEED + push)) <= SPEED_TOLERANCE \
			and absf(standing[0] - push) <= SPEED_TOLERANCE
	return report(fine,
			"Weighed by the crucifix: push %.1f px/s; toward the man %.1f px/s (%.1f expected), away %.1f (%.1f), standing %.1f (%.1f)"
			% [push, toward[0], push - WEIGHT_WALK_SPEED, away[0], WEIGHT_WALK_SPEED + push,
			standing[0], push])


## A standing glutton near the end of its floor, the man raising his crucifix on its other side:
## the push slides it to the end of its floor, its middle over the edge, and no further.
func _the_crucifix_never_pushes_it_off_its_floor() -> bool:
	var ground: StaticBody2D = make_platform(-1000.0, EDGE_X)
	var man: Player = await spawn_on_floor(Vector2(EDGE_X - EDGE_GAP + MAN_X, SPAWN_Y))
	var stand_in: StandInInput = put_a_stand_in(man)
	var stats: GluttonStats = _walking_stats(WEIGHT_WALK_SPEED)
	stats.patrol_width = 0.0
	var glutton: Glutton = await _spawn_glutton(EDGE_X - EDGE_GAP, stats)
	stand_in.crucifix_held = true
	for _frame: int in EDGE_FRAMES:
		await physics_frame
	var end_x: float = glutton.position.x
	var on_floor: bool = glutton.is_on_floor()
	stand_in.crucifix_held = false
	await _clear([ground, man, glutton])
	var at_the_edge: bool = end_x <= EDGE_X and end_x >= EDGE_X - EDGE_TOLERANCE
	return report(at_the_edge and on_floor,
			"Pushed to the end of its floor at x %d: stopped at x %.1f %s, still on its floor %s"
			% [EDGE_X, end_x, at_the_edge, on_floor])


## How fast the glutton goes, in px/s + to the right, while the man's crucifix, to its left, is up:
## it walks way, 1 right or -1 left, with patrol_width, or stands with none. Also gives the push the
## crucifix gives it, its Repel Force over the glutton's Weight.
func _speed_by_the_crucifix(way: float, patrol_width: float) -> Array:
	var ground: StaticBody2D = make_platform(-2000.0, 2000.0)
	var man: Player = await spawn_on_floor(Vector2(MAN_X, SPAWN_Y))
	var stand_in: StandInInput = put_a_stand_in(man)
	var stats: GluttonStats = _walking_stats(WEIGHT_WALK_SPEED)
	stats.patrol_width = patrol_width
	var glutton: Glutton = GLUTTON_SCENE.instantiate() as Glutton
	glutton.stats = stats
	glutton.attacks = 0
	glutton.faces_left = way < 0.0
	glutton.position = Vector2(0.0, SPAWN_Y)
	root.add_child(glutton)
	await wait_until(glutton.is_on_floor)
	var crucifix: Crucifix = man.get_node(CRUCIFIX_NODE) as Crucifix
	var repellable: Repellable = glutton.get_node(^"%Repellable") as Repellable
	var push: float = crucifix.stats.repel_force / repellable.weight
	stand_in.crucifix_held = true
	await wait_until(crucifix.is_raised, SETTLE_FRAMES)
	for _frame: int in WEIGHT_SETTLE_FRAMES:
		await physics_frame
	var from_x: float = glutton.position.x
	for _frame: int in WEIGHT_FRAMES:
		await physics_frame
	var speed: float = (glutton.position.x - from_x) * Engine.physics_ticks_per_second / WEIGHT_FRAMES
	stand_in.crucifix_held = false
	await _clear([ground, man, glutton])
	return [speed, push]


## Stats for a glutton that walks at speed with no pause, its patrol wider than any floor here, and
## a sight too small to ever see the man.
func _walking_stats(speed: float) -> GluttonStats:
	var stats: GluttonStats = GluttonStats.new()
	stats.patrol_width = WIDE_PATROL
	stats.patrol_speed = speed
	stats.patrol_pause_min = 0.0
	stats.patrol_pause_max = 0.0
	stats.sight_distance = 1.0
	return stats


## A glutton put at x over the floor, with stats and no attacks, so it only walks, once it has
## landed.
func _spawn_glutton(x: float, stats: GluttonStats) -> Glutton:
	var glutton: Glutton = GLUTTON_SCENE.instantiate() as Glutton
	glutton.stats = stats
	glutton.attacks = 0
	glutton.position = Vector2(x, SPAWN_Y)
	root.add_child(glutton)
	await wait_until(glutton.is_on_floor)
	return glutton


## Takes out what a case made at the end of the frame, and waits for it.
func _clear(nodes: Array[Node]) -> void:
	for node: Node in nodes:
		if is_instance_valid(node):
			node.queue_free()
	await physics_frame
