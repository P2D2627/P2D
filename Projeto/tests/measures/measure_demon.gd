# Prints what chasing demons cost on a physics frame.
extends "res://tests/support/player_test.gd"


## Stamps the time of its own _physics_process.
class Stamp extends Node:
	var usec: int = 0

	func _init(priority: int) -> void:
		process_physics_priority = priority

	func _physics_process(_delta: float) -> void:
		usec = Time.get_ticks_usec()


## What a measure found, in us per physics frame.
class Cost:
	var frame: float = 0.0
	var worst_frame: float = 0.0
	var scripts: float = 0.0
	var worst_scripts: float = 0.0
	var worst_frame_warnings: int = 0


const DEMON_SCENE: PackedScene = preload("res://scenes/characters/demon/demon.tscn")
## How many demons chase the man in each measure.
const DEMON_COUNTS: Array[int] = [10, 50, 200]
## Nearest and farthest a demon starts from the man, in px.
const NEAREST: float = 50.0
const FARTHEST: float = 450.0
## Physics frames left out after the demons are put in, while they land and start after the man.
const SETTLE_FRAMES: int = 30
## Physics frames each measure averages over: five seconds of chasing and attacking.
const MEASURED_FRAMES: int = 300
## Max SP of each new man, in memory.
const MAN_MAX_SP: float = 1000000.0
## The most 50 demons may add to a physics frame on average, in ms.
const AVERAGE_BUDGET_MS: float = 1.5
## The most 50 demons may add to the worst physics frame, in ms.
const WORST_BUDGET_MS: float = 2.0
## The number of demons the budget is for.
const BUDGET_DEMONS: int = 50
const USEC_PER_MS: float = 1000.0
## Priorities that put a Stamp before or after every other node's _physics_process.
const FIRST: int = -1000000
const LAST: int = 1000000
const FLOOR_HALF_WIDTH: float = 3000.0
## A little above the floor, so the player lands on its own.
const FLOOR_START: Vector2 = Vector2(0.0, -2.0)
## How far left of the man the demon whose lunge is printed starts, in px.
const LUNGE_START: float = 200.0
## Demons that come at the man standing still together, from FARTHEST.
const APPROACHES: int = 40
## Physics frames those demons are watched for: two seconds, past their first attack.
const WATCHED_FRAMES: int = 120

## Where the man stands while the demons patrol, in px from where they start.
const MAN_AWAY: float = 2500.0
## The level-like measure of the patrol: the demons spread along ten screens of 1920 px.
const LEVEL_HALF_WIDTH: float = 9600.0
const MAN_BELOW: float = 3000.0
## The measure out of reach: a thin shelf this high over the floor, far over any attack's reach.
const SHELF_LEFT: float = 1000.0
const SHELF_WIDTH: float = 400.0
const SHELF_HEIGHT: float = 200.0
const SHELF_THICKNESS: float = 10.0
const SHELF_INSET: float = 100.0
const OUT_OF_REACH_NEAREST: float = 320.0
const OUT_OF_REACH_FARTHEST: float = 950.0
const OUT_OF_REACH_HELD: float = 10.0
const LUST_DEMON_STATS: String = "res://scenes/characters/demon/lust_demon_stats.tres"
## How many demons stand out of reach below the shelf in a measure with room for all of them to.
const ROOMY_DEMONS: int = 10
## The measures of jumping demons (ADR 0042).
const JUMPING_DEMON_STATS: String = "res://scenes/characters/demon/jumping_demon_stats.tres"
const STEP_HEIGHT: float = 96.0
const PILLAR_HEIGHT: float = 144.0

## Demons that started their warning since the last physics frame was read.
var _warnings: int = 0
## Demons that left their floor in JUMP or DROP since the measure of jumping demons started.
var _take_offs: int = 0
## True once the man of the part being measured went low, which MAN_MAX_SP should never let happen.
var _man_went_low: bool = false


func _initialize() -> void:
	make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var player: Player = await _fresh_player(null)
	if player == null:
		return
	if not await _print_lunge():
		return
	player = await _fresh_player(player)
	if player == null:
		return
	await _print_attacks()
	var first: Stamp = Stamp.new(FIRST)
	var last: Stamp = Stamp.new(LAST)
	root.add_child(first)
	root.add_child(last)
	player = await _fresh_player(player)
	if player == null:
		return
	var empty: Cost = await _measure(first, last)
	for count: int in DEMON_COUNTS:
		player = await _fresh_player(player)
		if player == null:
			return
		var demons: Array[Demon] = _spawn_demons(count)
		await wait_frames(SETTLE_FRAMES)
		if demons.any(func(demon: Demon) -> bool: return demon.get_state() == Demon.State.IDLE):
			printerr("%d demons: one is not after the man." % count)
			quit(1)
			return
		var cost: Cost = await _measure(first, last)
		var frame: float = cost.frame - empty.frame
		var worst_frame: float = cost.worst_frame - empty.frame
		var scripts: float = cost.scripts - empty.scripts
		var worst_scripts: float = cost.worst_scripts - empty.scripts
		var verdict: String = ""
		if count == BUDGET_DEMONS:
			var within: bool = frame < AVERAGE_BUDGET_MS * USEC_PER_MS \
					and worst_frame < WORST_BUDGET_MS * USEC_PER_MS
			verdict = "; budget %.0f us on average and %.0f us on the worst, %s" % [
					AVERAGE_BUDGET_MS * USEC_PER_MS, WORST_BUDGET_MS * USEC_PER_MS,
					"within" if within else "OVER"]
		print("%d demons after the man: whole frame %.0f us on average, %.0f us on the worst, on which %d started their warning; scripts %.0f and %.0f us%s"
				% [count, frame, worst_frame, cost.worst_frame_warnings, scripts, worst_scripts,
						verdict])
		for demon: Demon in demons:
			demon.queue_free()
		await wait_frames(SETTLE_FRAMES)
	player = await _fresh_player(player)
	if player == null:
		return
	player.position.x = MAN_AWAY
	var patrolling: Array[Demon] = _spawn_demons(BUDGET_DEMONS)
	await wait_frames(SETTLE_FRAMES)
	var patrol: Cost = await _measure(first, last)
	if patrolling.any(func(demon: Demon) -> bool: return demon.get_state() == Demon.State.CHASE):
		printerr("Demons on patrol: one is after the man.")
		quit(1)
		return
	print("%d demons on patrol, the man out of sight: whole frame %.0f us on average, %.0f us on the worst; scripts %.0f and %.0f us"
			% [BUDGET_DEMONS, patrol.frame - empty.frame, patrol.worst_frame - empty.frame,
					patrol.scripts - empty.scripts, patrol.worst_scripts - empty.scripts])
	for demon: Demon in patrolling:
		demon.queue_free()
	var stats: DemonStats = load(LUST_DEMON_STATS) as DemonStats
	var pace_width: float = stats.out_of_reach_pace_width
	var wait: float = stats.out_of_reach_wait
	stats.out_of_reach_wait = OUT_OF_REACH_HELD
	var shelf: StaticBody2D = make_wall(SHELF_LEFT, SHELF_LEFT + SHELF_WIDTH, -SHELF_HEIGHT,
			-SHELF_HEIGHT + SHELF_THICKNESS)
	player.position = Vector2(SHELF_LEFT + SHELF_INSET, -SHELF_HEIGHT + FLOOR_START.y)
	await wait_until_on_floor(player)
	for width: float in [0.0, pace_width]:
		stats.out_of_reach_pace_width = width
		if not await _measure_out_of_reach(first, last, empty, width, BUDGET_DEMONS):
			return
	stats.out_of_reach_pace_width = 0.0
	if not await _measure_out_of_reach(first, last, empty, 0.0, ROOMY_DEMONS):
		return
	stats.out_of_reach_pace_width = pace_width
	stats.out_of_reach_wait = wait
	shelf.queue_free()
	var jumping: DemonStats = load(JUMPING_DEMON_STATS) as DemonStats
	for height: float in [STEP_HEIGHT, PILLAR_HEIGHT]:
		player = await _fresh_player(player)
		if player == null:
			return
		if not await _measure_jumping(first, last, empty, jumping, height, player):
			return
	make_platform(-LEVEL_HALF_WIDTH, LEVEL_HALF_WIDTH)
	make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH, MAN_BELOW)
	player.position = Vector2(0.0, MAN_BELOW + FLOOR_START.y)
	var camera: Camera2D = Camera2D.new()
	root.add_child(camera)
	camera.make_current()
	var across: Array[Demon] = _spawn_demons_across(BUDGET_DEMONS)
	await wait_frames(SETTLE_FRAMES)
	var level: Cost = await _measure(first, last)
	var walking: int = across.filter(
			func(demon: Demon) -> bool: return demon.velocity.x != 0.0).size()
	if across.any(func(demon: Demon) -> bool: return demon.get_state() == Demon.State.CHASE):
		printerr("Demons across the level: one is after the man.")
		quit(1)
		return
	print("%d demons on patrol across %.0f px, a screen of %.0f px, %d walking at the end: whole frame %.0f us on average, %.0f us on the worst; scripts %.0f and %.0f us"
			% [BUDGET_DEMONS, 2.0 * LEVEL_HALF_WIDTH, root.get_visible_rect().size.x, walking,
					level.frame - empty.frame, level.worst_frame - empty.frame,
					level.scripts - empty.scripts, level.worst_scripts - empty.scripts])
	if not _never_went_low():
		return
	await remove_player(player)
	quit(0)


## A new man landed on the floor, with MAN_MAX_SP and no grab, in place of player, which goes.
func _fresh_player(player: Player) -> Player:
	if player != null:
		if not _never_went_low():
			return null
		await remove_player(player)
	var fresh: Player = await spawn_on_floor(FLOOR_START)
	if fresh == null:
		printerr("The player never landed.")
		quit(1)
		return null
	var soul_points: SoulPoints = fresh.soul_points
	soul_points.stats = soul_points.stats.duplicate() as SoulPointsStats
	soul_points.stats.max_sp = MAN_MAX_SP
	soul_points.heal(MAN_MAX_SP)
	_man_went_low = false
	soul_points.low_changed.connect(_on_man_low_changed)
	return fresh


## False if the man went low since he came in, after saying so and quitting with 1.
func _never_went_low() -> bool:
	if _man_went_low:
		printerr("The man went low with %.0f Max SP: the measure is not of demons after him."
				% MAN_MAX_SP)
		quit(1)
	return not _man_went_low


## count demons spread evenly along a level LEVEL_HALF_WIDTH to each side of the camera.
func _spawn_demons_across(count: int) -> Array[Demon]:
	var demons: Array[Demon] = []
	for index: int in count:
		var demon: Demon = DEMON_SCENE.instantiate() as Demon
		demon.faces_left = index % 2 == 0
		demon.position = FLOOR_START + Vector2(
				lerpf(-LEVEL_HALF_WIDTH, LEVEL_HALF_WIDTH, (index + 0.5) / count), 0.0)
		root.add_child(demon)
		demons.append(demon)
	return demons


## Measures and prints count demons below the man on the shelf.
func _measure_out_of_reach(first: Stamp, last: Stamp, empty: Cost, width: float,
		count: int) -> bool:
	var demons: Array[Demon] = []
	for index: int in count:
		var demon: Demon = DEMON_SCENE.instantiate() as Demon
		demon.position = FLOOR_START + Vector2(SHELF_LEFT - lerpf(OUT_OF_REACH_FARTHEST,
				OUT_OF_REACH_NEAREST, float(index) / count), 0.0)
		root.add_child(demon)
		demons.append(demon)
	await wait_frames(SETTLE_FRAMES)
	if demons.any(
			func(demon: Demon) -> bool: return demon.get_state() != Demon.State.OUT_OF_REACH):
		printerr("Demons below the shelf: one is not out of the man's reach.")
		quit(1)
		return false
	var cost: Cost = await _measure(first, last)
	var walking: int = demons.filter(
			func(demon: Demon) -> bool: return demon.velocity.x != 0.0).size()
	print("%d demons out of reach, pacing %.0f px, %d walking at the end: whole frame %.0f us on average, %.0f us on the worst; scripts %.0f and %.0f us"
			% [count, width, walking, cost.frame - empty.frame,
					cost.worst_frame - empty.frame, cost.scripts - empty.scripts,
					cost.worst_scripts - empty.scripts])
	for demon: Demon in demons:
		demon.queue_free()
	await wait_frames(SETTLE_FRAMES)
	return true


## Measures and prints BUDGET_DEMONS demons with stats below the man on a block height px high.
func _measure_jumping(first: Stamp, last: Stamp, empty: Cost, stats: DemonStats, height: float,
		player: Player) -> bool:
	var block: StaticBody2D = make_wall(SHELF_LEFT, SHELF_LEFT + 2.0 * SHELF_INSET, -height)
	var middle: float = SHELF_LEFT + SHELF_INSET
	player.position = Vector2(middle, -height + FLOOR_START.y)
	await wait_until_on_floor(player)
	var demons: Array[Demon] = []
	for index: int in BUDGET_DEMONS:
		var side: float = 1.0 if index % 2 == 0 else -1.0
		var demon: Demon = DEMON_SCENE.instantiate() as Demon
		demon.stats = stats
		demon.faces_left = side > 0.0
		demon.position = FLOOR_START + Vector2(middle + side * (SHELF_INSET
				+ lerpf(OUT_OF_REACH_NEAREST, OUT_OF_REACH_FARTHEST, float(index) / BUDGET_DEMONS)),
				0.0)
		demon.took_off.connect(_on_demon_took_off)
		root.add_child(demon)
		demons.append(demon)
	await wait_frames(SETTLE_FRAMES)
	if demons.any(func(demon: Demon) -> bool: return demon.get_state() == Demon.State.IDLE):
		printerr("Jumping demons below a block of %.0f px: one never saw the man." % height)
		quit(1)
		return false
	_take_offs = 0
	var cost: Cost = await _measure(first, last)
	var on_block: int = demons.filter(func(demon: Demon) -> bool:
			return demon.is_on_floor() and demon.global_position.y < -height / 2.0).size()
	var states: Dictionary[String, int] = {}
	for demon: Demon in demons:
		var state: String = Demon.State.keys()[demon.get_state()]
		states[state] = states.get(state, 0) + 1
	print("%d jumping demons below the man on a block of %.0f px, %d take-offs in %.0f s, at the end %d on the block, %s: whole frame %.0f us on average, %.0f us on the worst; scripts %.0f and %.0f us"
			% [BUDGET_DEMONS, height, _take_offs,
					float(MEASURED_FRAMES) / Engine.physics_ticks_per_second, on_block, states,
					cost.frame - empty.frame, cost.worst_frame - empty.frame,
					cost.scripts - empty.scripts, cost.worst_scripts - empty.scripts])
	for demon: Demon in demons:
		demon.queue_free()
	block.queue_free()
	await wait_frames(SETTLE_FRAMES)
	return true


## count demons on the floor, every other one on each side of the man, from NEAREST to FARTHEST.
func _spawn_demons(count: int) -> Array[Demon]:
	var demons: Array[Demon] = []
	for index: int in count:
		var side: float = 1.0 if index % 2 == 0 else -1.0
		var distance: float = lerpf(NEAREST, FARTHEST, float(index) / count)
		var demon: Demon = DEMON_SCENE.instantiate() as Demon
		demon.faces_left = side > 0.0
		demon.position = FLOOR_START + Vector2(side * distance, 0.0)
		demon.state_changed.connect(_on_demon_state_changed)
		root.add_child(demon)
		demons.append(demon)
	return demons


## The whole frame and the scripts' time between the two Stamps.
func _measure(first: Stamp, last: Stamp) -> Cost:
	var cost: Cost = Cost.new()
	await physics_frame
	var frame_start: int = Time.get_ticks_usec()
	_warnings = 0
	for _frame: int in MEASURED_FRAMES:
		await physics_frame
		var now: int = Time.get_ticks_usec()
		var frame: float = now - frame_start
		frame_start = now
		var scripts: float = last.usec - first.usec
		cost.frame += frame / MEASURED_FRAMES
		if frame > cost.worst_frame:
			cost.worst_frame = frame
			cost.worst_frame_warnings = _warnings
		cost.scripts += scripts / MEASURED_FRAMES
		cost.worst_scripts = maxf(cost.worst_scripts, scripts)
		_warnings = 0
	return cost


## Prints the attack of lust_demon_stats.tres the demon warns of first on flat floor.
func _print_lunge() -> bool:
	var demon: Demon = DEMON_SCENE.instantiate() as Demon
	demon.position = FLOOR_START + Vector2(-LUNGE_START, 0.0)
	var chances: PackedFloat64Array = []
	for attack: DemonAttack in demon.stats.attacks:
		chances.append(attack.chance_per_second)
		attack.chance_per_second = 1.0
	var hesitation: float = demon.stats.max_hesitation
	demon.stats.max_hesitation = 0.0
	var waits: bool = demon.stats.waits_at_retreat_distance
	demon.stats.waits_at_retreat_distance = false
	var warned_of: Array[DemonAttack] = []
	demon.warning_started.connect(func(attack: DemonAttack) -> void: warned_of.append(attack))
	root.add_child(demon)
	var warned: bool = await wait_until(
			func() -> bool: return demon.get_state() == Demon.State.WARNING)
	var take_off: Vector2 = demon.position
	var lunged: bool = false
	if warned and not warned_of[0].keeps_chasing:
		lunged = await wait_until(func() -> bool: return demon.get_state() == Demon.State.LUNGE)
	if lunged:
		var start: int = Engine.get_physics_frames()
		var peak_y: float = demon.position.y
		while not demon.is_on_floor():
			peak_y = minf(peak_y, demon.position.y)
			await physics_frame
		var seconds: float = float(Engine.get_physics_frames() - start + 1) \
				/ Engine.physics_ticks_per_second
		var attack: DemonAttack = warned_of[0]
		var asked: float = attack.get_lunge_distance_to(FLOOR_START.x - take_off.x, 0.0)
		print("Attack '%s' of lust_demon_stats.tres: %.2f px up (asked %.1f), lands %.1f px from where it warned (asked %.0f), %.3f s from take-off to standing"
				% [attack.animation, take_off.y - peak_y, attack.get_lunge_height(asked),
						demon.position.x - take_off.x, asked, seconds])
	for index: int in chances.size():
		demon.stats.attacks[index].chance_per_second = chances[index]
	demon.stats.max_hesitation = hesitation
	demon.stats.waits_at_retreat_distance = waits
	demon.queue_free()
	if not lunged:
		printerr("The demon %.0f px from the man did not lunge first." % LUNGE_START)
		quit(1)
		return false
	await wait_frames(SETTLE_FRAMES)
	return true


## Prints how APPROACHES demons of lust_demon_stats.tres.
func _print_attacks() -> void:
	var distances: Dictionary[StringName, Array] = {}
	var demons: Array[Demon] = []
	for _approach: int in APPROACHES:
		var demon: Demon = DEMON_SCENE.instantiate() as Demon
		demon.position = FLOOR_START + Vector2(-FARTHEST, 0.0)
		var on_first_warning: Callable = func(attack: DemonAttack) -> void:
			if not distances.has(attack.animation):
				distances[attack.animation] = []
			distances[attack.animation].append(absf(demon.position.x - FLOOR_START.x))
		demon.warning_started.connect(on_first_warning, CONNECT_ONE_SHOT)
		root.add_child(demon)
		demons.append(demon)
	await wait_frames(WATCHED_FRAMES)
	var lines: PackedStringArray = []
	var attacked: int = 0
	for animation: StringName in distances:
		var from: Array = distances[animation]
		attacked += from.size()
		lines.append("%s %d, from %.0f to %.0f px" % [animation, from.size(), from.min(), from.max()])
	print("First attacks of %d demons of lust_demon_stats.tres from %.0f px, at the man standing still: %d attacked in %.0f s, the others waited; %s"
			% [APPROACHES, FARTHEST, attacked,
					float(WATCHED_FRAMES) / Engine.physics_ticks_per_second, "; ".join(lines)])
	for demon: Demon in demons:
		demon.queue_free()
	await wait_frames(SETTLE_FRAMES)


func _on_demon_state_changed(_previous: Demon.State, current: Demon.State) -> void:
	if current == Demon.State.WARNING:
		_warnings += 1


func _on_demon_took_off() -> void:
	_take_offs += 1


func _on_man_low_changed(is_low: bool) -> void:
	if is_low:
		_man_went_low = true
