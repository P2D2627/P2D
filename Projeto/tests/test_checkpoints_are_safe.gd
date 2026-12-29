# Checks that the man can come back at every checkpoint of the three levels without dying at once:
# at the save points, and in Easy past every gate.
# Alone it runs every level; "-- 1", "-- 2" or "-- 3" runs one, to run them side by side.
extends "res://tests/support/player_test.gd"

const GateCheckpoint = preload("res://scenes/objects/gates/gate_checkpoint.gd")
const LEVELS: PackedStringArray = [
	"res://scenes/levels/lust/level1_lit.tscn",
	"res://scenes/levels/gluttony/level2_lit.tscn",
	"res://scenes/levels/greed/level3_lit.tscn",
]
## Five seconds away from the keyboard: he stands still through them.
const REACT_FRAMES: int = 300
const SETTLE_FRAMES: int = 60
## How far from the gate he may stop, in tiles, each way.
const STOPS: Array[int] = [2, 4, 6, 9]
const TILE: float = 48.0
const KNEE: float = 60.0
const DROP: float = 1500.0
const STEP_DOWN: float = 700.0
const FAR: float = 110.0
const INTO: float = 12.0
## Moved more than this while standing still, something hit him.
const STILL_WITHIN: float = 24.0
## How near a gate a demon starts for the spot it starts on to be tried too, in px.
const DEMON_NEAR: float = 1300.0
const GATE_B: NodePath = ^"Gates/GateB"
const BY_THE_BIG_DOG: Vector2 = Vector2(16200.0, 7824.0)
const AWAY_FRAMES: int = 180


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	var asked: PackedStringArray = OS.get_cmdline_user_args()
	for index: int in LEVELS.size():
		if asked.is_empty() or asked.has(str(index + 1)):
			await _check_level(load(LEVELS[index]) as PackedScene, results)
	if asked.is_empty() or asked.has("1"):
		results.append(await _the_shield_ends_when_he_walks_away())
	_progress().reset()
	finish(results)


func _check_level(scene: PackedScene, results: Array[bool]) -> void:
	var level: Level = await _new_level(scene)
	var events: Array[StringName] = []
	for node: Node in get_nodes_in_group(SavePoint.GROUP):
		events.append((node as SavePoint).event)
	var gates: Dictionary[NodePath, Array] = {}
	for node: Node in get_nodes_in_group(GateCheckpoint.GROUP):
		var gate: Gate = node.get_parent() as Gate
		gates[level.get_path_to(gate)] = _stops_by(level, gate)
	await _remove(level)
	results.append(report(not events.is_empty() and not gates.is_empty(),
			"%s: %d save points, %d gates" % [scene.resource_path.get_file(), events.size(), gates.size()]))
	for index: int in events.size():
		results.append(await _safe_at_the_save_point(scene, events.slice(0, index + 1)))
	for path: NodePath in gates:
		results.append(await _safe_past_the_gate(scene, path, gates[path]))


func _safe_at_the_save_point(scene: PackedScene, events: Array[StringName]) -> bool:
	var level: Level = await _new_level(scene, events)
	var hurt: String = await _what_happens_to(level)
	await _remove(level)
	return report(hurt.is_empty(), "Back at %s: %s" % [events.back(), hurt if hurt else "safe"])


## Wherever he stops past the gate, if the game saves there, he comes back safe there.
func _safe_past_the_gate(scene: PackedScene, path: NodePath, stops: Array) -> bool:
	var wrong: PackedStringArray = []
	var saved: int = 0
	for stop: Vector2 in stops:
		var level: Level = await _new_level(scene)
		var gate: Gate = level.get_node(path) as Gate
		var id: StringName = GateCheckpoint.id_of(gate, level)
		if not await _saves_at(level, gate, stop):
			await _remove(level)
			continue
		saved += 1
		var spot: Vector2 = _progress().arrival_spot
		await _remove(level)
		level = await _new_level(scene, [id], id, spot)
		var hurt: String = await _what_happens_to(level)
		if not hurt.is_empty():
			wrong.append("%s %s" % [spot, hurt])
		await _remove(level)
	return report(saved > 0 and wrong.is_empty(), "Easy, past %s: %d of %d stops save, not safe: %s"
			% [path, saved, stops.size(), wrong])


## Beside the big dog nothing hits him while he stays; once he walks away it ends, for good.
func _the_shield_ends_when_he_walks_away() -> bool:
	var scene: PackedScene = load(LEVELS[0]) as PackedScene
	var level: Level = await _new_level(scene)
	var id: StringName = GateCheckpoint.id_of(level.get_node(GATE_B) as Gate, level)
	await _remove(level)
	level = await _new_level(scene, [id], id, BY_THE_BIG_DOG)
	var hurtbox: Hurtbox = level.player.get_node(^"Hurtbox") as Hurtbox
	var input: StandInInput = put_a_stand_in(level.player)
	await wait_frames(REACT_FRAMES)
	var shielded: bool = hurtbox.is_invulnerable()
	input.run_direction = -1.0
	await wait_frames(AWAY_FRAMES)
	var ended: bool = not hurtbox.is_invulnerable()
	input.run_direction = 0.0
	_put(level.player, BY_THE_BIG_DOG)
	await wait_frames(2)
	var for_good: bool = not hurtbox.is_invulnerable()
	await _remove(level)
	return report(shielded and ended and for_good,
			"By the big dog: shielded while he stays %s, over once away %s, and not again back there %s"
			% [shielded, ended, for_good])


## Puts him past the open gate, on stop, with nobody around to touch him before the save.
func _saves_at(level: Level, gate: Gate, stop: Vector2) -> bool:
	for node: Node in level.find_children("*", "CharacterBody2D", true, false):
		if node != level.player:
			node.process_mode = Node.PROCESS_MODE_DISABLED
	gate.open_now()
	var middle: Vector2 = gate.shut_rect().get_center()
	var across: Vector2 = Vector2.RIGHT if gate.slide_way == Gate.SlideWay.UP else Vector2.DOWN
	var side: float = signf((stop - middle).dot(across))
	# First far on the other side, so only the next move counts as the pass.
	_put(level.player, middle - across * side * FAR)
	await physics_frame
	await physics_frame
	_put(level.player, middle + across * side * INTO)
	await physics_frame
	await physics_frame
	_put(level.player, stop)
	return await wait_until(func() -> bool: return not _progress().arrival_point.is_empty(), SETTLE_FRAMES)


## What went wrong while he stood still where he came back; empty when nothing did.
func _what_happens_to(level: Level) -> String:
	await physics_frame
	var from: float = level.player.global_position.x
	for frame: int in REACT_FRAMES:
		await physics_frame
		if level.player.is_dead():
			return "dead at frame %d by %s" % [frame, level.player.get_death_source()]
		if absf(level.player.global_position.x - from) > STILL_WITHIN:
			return "thrown at frame %d" % frame
	return ""


## The floor on both sides of a gate, or above and below a hatch.
func _stops_by(level: Level, gate: Gate) -> Array[Vector2]:
	gate.open_now()
	var stops: Array[Vector2] = []
	var shut: Rect2 = gate.shut_rect()
	var from: Vector2 = Vector2(shut.get_center().x, shut.end.y - KNEE)
	if gate.slide_way != Gate.SlideWay.UP:
		var landing: Vector2 = _hit(level, gate, shut.get_center(), Vector2(0.0, DROP))
		if not landing.is_finite():
			return stops
		stops.append(landing)
		stops.append_array(_floor_beside(level, gate, landing + Vector2.UP * KNEE))
		# Below the platforms under a hatch, the next flat ground.
		for stop: Vector2 in stops.duplicate():
			var next: Vector2 = _hit(level, gate, stop + Vector2.DOWN * KNEE, Vector2(0.0, STEP_DOWN))
			if next.is_finite():
				stops.append(next)
		from.y = shut.position.y - KNEE
	stops.append_array(_floor_beside(level, gate, from))
	for node: Node in level.find_children("*", "CharacterBody2D", true, false):
		if node is DemonBase and (node as Node2D).global_position.distance_to(from) < DEMON_NEAR:
			stops.append((node as Node2D).global_position)
	return stops


func _floor_beside(level: Level, gate: Gate, from: Vector2) -> Array[Vector2]:
	var stops: Array[Vector2] = []
	for side: float in [-1.0, 1.0]:
		for tiles: int in STOPS:
			var away: Vector2 = Vector2(side * tiles * TILE, 0.0)
			if _hit(level, gate, from, away).is_finite():
				break
			var floor_at: Vector2 = _hit(level, gate, from + away, Vector2(0.0, STEP_DOWN))
			if floor_at.is_finite():
				stops.append(floor_at)
	return stops


func _hit(level: Level, gate: Gate, from: Vector2, way: Vector2) -> Vector2:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, from + way,
			level.player.collision_mask, [gate.get_rid(), level.player.get_rid()])
	var hit: Dictionary = level.get_world_2d().direct_space_state.intersect_ray(query)
	return hit.get("position", Vector2.INF) as Vector2


func _put(player: Player, feet: Vector2) -> void:
	player.global_position = feet
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()


## A new copy of the level, with him placed as Main places him.
func _new_level(scene: PackedScene, events: Array[StringName] = [], arrival: StringName = &"",
		spot: Vector2 = Vector2.ZERO) -> Level:
	_progress().reset()
	_progress().difficulty = GameProgress.Difficulty.EASY
	for event: StringName in events:
		_progress().mark_event(event)
	_progress().arrival_point = arrival
	_progress().arrival_spot = spot
	var level: Level = scene.instantiate() as Level
	if not arrival.is_empty():
		level.player.position = spot
	root.add_child(level)
	for node: Node in get_nodes_in_group(GateCheckpoint.GROUP):
		(node as GateCheckpoint).watch(level)
	await physics_frame
	return level


func _remove(level: Level) -> void:
	level.queue_free()
	await physics_frame
	await physics_frame


func _progress() -> GameProgress:
	return root.get_node(^"/root/GameState") as GameProgress
