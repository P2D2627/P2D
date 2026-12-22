extends "res://tests/support/player_test.gd"

const Dust := preload("res://scenes/characters/components/contact_dust/contact_dust.gd")
const DustStats := preload("res://scenes/characters/components/contact_dust/contact_dust_stats.gd")
const DEMON_SCENE: PackedScene = preload("res://scenes/characters/demon/demon.tscn")
const FLOOR_LEFT: float = -3000.0
const FLOOR_RIGHT: float = 3000.0
const START := Vector2(0.0, -60.0)
const RUN_FRAMES: int = 120
const FAR: float = 150.0
const NEAR: float = 2.0
const HARD_DROP: float = 1000.0
const SOFT_DROP: float = 100.0
const WALL_LEFT: float = 300.0
const WALL_RIGHT: float = 348.0
const WALL_TOP: float = -2400.0
const WALL_DROP := Vector2(250.0, -1800.0)
const DOG_START := Vector2(500.0, -40.0)
const SETTLE_FRAMES: int = 30
const TRACE_FRAMES: int = 300
const TRACE_JUMPS: Array[int] = [20, 110, 200]
const TRACE_RUN: Array[Vector2i] = [Vector2i(0, 1), Vector2i(90, -1), Vector2i(160, 1), Vector2i(260, 0)]
const SHAPE_PATH: NodePath = ^"CollisionShape2D"
const JUMP_PREFIX: String = "Jump"
const FIRST_JUMP_PUFFS: Array[NodePath] = [^"Jump0Left", ^"Jump0Right"]
const SECOND_JUMP_PUFFS: Array[NodePath] = [^"Jump1Left", ^"Jump1Right"]
const WALL_JUMP_PUFFS: Array[NodePath] = [^"WallJumpUp", ^"WallJumpDown"]
const QUICK_HOP := Vector2(400.0, 0.0)
const LAND_PREFIX: String = "Land"
const RIG_NAME: String = "LightingRig"
const SETTINGS_PATH: NodePath = ^"Settings"
const LIT_LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const DUST_PATH: NodePath = ^"ContactDust"
const TILES_PATH: NodePath = ^"Tiles"
const PLAYER_PATH: NodePath = ^"Player"

var _stats: DustStats = DustStats.new()


func _initialize() -> void:
	await process_frame
	make_platform(FLOOR_LEFT, FLOOR_RIGHT)
	var results: Array[bool] = []
	results.append(await _the_dust_rises_where_the_man_jumps_and_never_where_he_jumped_before())
	results.append(await _a_quick_second_jump_leaves_the_first_puff_where_it_was())
	results.append(await _a_hard_landing_flings_specks_and_a_soft_one_does_not())
	results.append(await _sliding_down_a_wall_leaves_dust_only_while_he_slides())
	results.append(await _a_dog_warning_kicks_dust_away_from_the_man_even_with_fewer_particles())
	results.append(await _a_repelled_dog_smokes_until_it_recovers())
	results.append(await _a_freed_dog_takes_its_dust_with_it())
	results.append(await _fewer_particles_halves_every_emitter_and_gives_it_back())
	results.append(await _the_man_moves_the_same_with_and_without_the_dust())
	results.append(await _the_lit_level_draws_it_under_the_rock_for_the_man_and_every_dog())
	finish(results)


func _the_dust_rises_where_the_man_jumps_and_never_where_he_jumped_before() -> bool:
	var man: Player = await spawn_on_floor(START)
	if man == null:
		return report(false, "Dust where he jumps: the man never stood on the floor")
	var stand_in: StandInInput = put_a_stand_in(man)
	stand_in.hold_jump = true
	var dust: Dust = _make_dust(man, [])
	var first_feet: Vector2 = _feet(man)
	stand_in.press_jump()
	await man.jumped
	await wait_until_on_floor(man)
	stand_in.run_direction = 1.0
	await wait_frames(RUN_FRAMES)
	stand_in.run_direction = 0.0
	await wait_until(func() -> bool: return man.is_on_floor() and is_zero_approx(man.velocity.x))
	var second_feet: Vector2 = _feet(man)
	stand_in.press_jump()
	await man.jumped
	var puffs: Array[CPUParticles2D] = _emitters_of(dust).filter(func(emitter: CPUParticles2D) -> bool:
			return emitter.name.begins_with(JUMP_PREFIX) and emitter.emitting)
	var at_second: bool = puffs.size() == 2 and puffs.all(func(puff: CPUParticles2D) -> bool:
			return _is_under(puff, second_feet))
	var nearest_first: float = INF
	for puff: CPUParticles2D in puffs:
		nearest_first = minf(nearest_first, puff.global_position.distance_to(first_feet))
	var interpolated: PackedStringArray = []
	for emitter: CPUParticles2D in _emitters_of(dust):
		if emitter.is_physics_interpolated_and_enabled():
			interpolated.append(emitter.name)
	await wait_until_on_floor(man)
	await physics_frame
	var landing_feet: Vector2 = _feet(man)
	var landing_clouds: int = _emitters_of(dust).filter(func(emitter: CPUParticles2D) -> bool:
			return (emitter.name.begins_with(LAND_PREFIX) and emitter.emitting
					and _is_under(emitter, landing_feet))).size()
	dust.queue_free()
	await remove_player(man)
	return report(physics_interpolation and at_second and nearest_first >= FAR
			and interpolated.is_empty() and landing_clouds == 2,
			("Dust where he jumps: physics interpolation on %s; the second jump's puffs at its feet %s, "
			+ "%.0f px from the first jump's (at least %.0f); emitters drawn with interpolation %s; "
			+ "%d landing clouds under his feet where he landed (expected 2)")
			% [physics_interpolation, at_second, nearest_first, FAR, interpolated, landing_clouds])


func _a_quick_second_jump_leaves_the_first_puff_where_it_was() -> bool:
	var man: Player = await spawn_on_floor(START)
	if man == null:
		return report(false, "Quick second jump: the man never stood on the floor")
	var dust: Dust = _make_dust(man, [])
	var first_feet: Vector2 = _feet(man)
	man.jumped.emit(0, 0)
	man.global_position += QUICK_HOP
	var second_feet: Vector2 = _feet(man)
	man.jumped.emit(0, 0)
	var first_alive: bool = FIRST_JUMP_PUFFS.all(func(path: NodePath) -> bool:
			var puff: CPUParticles2D = dust.get_node(path) as CPUParticles2D
			return puff.emitting and _is_under(puff, first_feet))
	var second_fired: bool = SECOND_JUMP_PUFFS.all(func(path: NodePath) -> bool:
			var puff: CPUParticles2D = dust.get_node(path) as CPUParticles2D
			return puff.emitting and _is_under(puff, second_feet))
	man.jumped.emit(1, 0)
	var late_jumps: int = _emitters_of(dust).filter(func(emitter: CPUParticles2D) -> bool:
			return (emitter.name.begins_with(JUMP_PREFIX) and emitter.emitting
					and _is_under(emitter, second_feet))).size()
	dust.queue_free()
	await remove_player(man)
	return report(first_alive and second_fired and late_jumps == 2,
			("Quick second jump: the first puff still rises where it was %s; the second at the new feet %s; "
			+ "a jump past the edge adds none (%d puffs at the feet, expected 2)")
			% [first_alive, second_fired, late_jumps])


func _a_hard_landing_flings_specks_and_a_soft_one_does_not() -> bool:
	var hard: Array = await _landing_from(HARD_DROP)
	var soft: Array = await _landing_from(SOFT_DROP)
	var stronger: bool = hard[2] > soft[2] and hard[3] > soft[3]
	return report(hard.slice(0, 2) == [true, true] and soft.slice(0, 2) == [true, false] and stronger,
			("Landings: from %.0f px, clouds and specks %s (expected [true, true]); from %.0f px %s "
			+ "(expected [true, false]); the hard cloud bigger and faster %s (size %.2f to %.2f, "
			+ "speed %.0f to %.0f px/s)") % [HARD_DROP, hard.slice(0, 2), SOFT_DROP, soft.slice(0, 2),
			stronger, soft[2], hard[2], soft[3], hard[3]])


func _sliding_down_a_wall_leaves_dust_only_while_he_slides() -> bool:
	var wall: StaticBody2D = make_wall(WALL_LEFT, WALL_RIGHT, WALL_TOP)
	var man: Player = spawn_player(WALL_DROP)
	var stand_in: StandInInput = put_a_stand_in(man)
	stand_in.run_direction = 1.0
	var dust: Dust = _make_dust(man, [])
	var slide: CPUParticles2D = dust.get_node(^"Slide") as CPUParticles2D
	var sliding: bool = await wait_until(func() -> bool:
			return man.is_on_wall_only() and man.velocity.y > _stats.slide_min_speed)
	await process_frame
	var trails: bool = slide.emitting
	var on_the_wall: bool = absf(slide.global_position.x - WALL_LEFT) <= NEAR
	var wall_jumps: Array[int] = [0]
	man.wall_jumped.connect(func(_late: int, _buffered: int) -> void: wall_jumps[0] += 1)
	await physics_frame
	stand_in.press_jump()
	var jumped_off: bool = await wait_until(func() -> bool: return wall_jumps[0] > 0)
	var wall_puffs_x: Array[float] = []
	var off_the_face: bool = jumped_off
	for path: NodePath in WALL_JUMP_PUFFS:
		var puff: CPUParticles2D = dust.get_node(path) as CPUParticles2D
		wall_puffs_x.append(puff.global_position.x if puff.emitting else NAN)
		off_the_face = off_the_face and puff.emitting and absf(puff.global_position.x - WALL_LEFT) <= NEAR
	stand_in.run_direction = 0.0
	await wait_until_on_floor(man)
	await process_frame
	var stops: bool = not slide.emitting
	var slide_x: float = slide.global_position.x
	dust.queue_free()
	await remove_player(man)
	wall.queue_free()
	return report(sliding and trails and on_the_wall and off_the_face and stops,
			("Wall slide: he slid %s; the trail runs while he slides %s, on the wall's face %s "
			+ "(at x %.0f, the wall at %.0f); he jumped off it %s, its puffs at x %s, on the face %s; "
			+ "it stops on the floor %s")
			% [sliding, trails, on_the_wall, slide_x, WALL_LEFT, jumped_off, wall_puffs_x, off_the_face, stops])


func _a_dog_warning_kicks_dust_away_from_the_man_even_with_fewer_particles() -> bool:
	var settings: GameSettings = root.get_node(SETTINGS_PATH) as GameSettings
	settings.set_reduced_particles(true)
	var man: Player = await spawn_on_floor(START)
	var dog: Demon = await _spawn_dog()
	var dust: Dust = _make_dust(man, [dog])
	dog.warning_started.emit(dog.stats.attacks[0])
	var warn: CPUParticles2D = dust.get_dog_holder(dog).get_node(^"Warn") as CPUParticles2D
	var expected: int = settings.particle_amount(_stats.warn_amount)
	var amount: int = warn.amount
	var kicked: bool = warn.emitting and amount == expected and amount >= 1
	var away: bool = warn.direction.x > 0.0
	var at_feet: bool = _is_under(warn, _feet(dog))
	settings.set_reduced_particles(GameSettings.DEFAULT_REDUCED_PARTICLES)
	dust.queue_free()
	dog.queue_free()
	await remove_player(man)
	return report(kicked and away and at_feet,
			("Dog warning with Fewer particles: the puff fires with %d particles (expected %d, never 0) %s; "
			+ "away from the man %s; at the dog's feet %s") % [amount, expected, kicked, away, at_feet])


func _a_repelled_dog_smokes_until_it_recovers() -> bool:
	var man: Player = await spawn_on_floor(START)
	var dog: Demon = await _spawn_dog()
	var dust: Dust = _make_dust(man, [dog])
	dog.state_changed.emit(Demon.State.CHASE, Demon.State.REPELLED)
	var smoke: CPUParticles2D = dust.get_dog_holder(dog).get_node(^"Smoke") as CPUParticles2D
	var smokes: bool = smoke.emitting
	dog.state_changed.emit(Demon.State.REPELLED, Demon.State.RETREAT)
	var stops: bool = not smoke.emitting
	dust.queue_free()
	dog.queue_free()
	await remove_player(man)
	return report(smokes and stops, "Repelled dog: smokes %s; stops when it recovers %s" % [smokes, stops])


func _a_freed_dog_takes_its_dust_with_it() -> bool:
	var man: Player = await spawn_on_floor(START)
	var dog: Demon = await _spawn_dog()
	var dust: Dust = _make_dust(man, [dog])
	dog.landed.emit()
	var holder: Node2D = dust.get_dog_holder(dog)
	var made: bool = holder != null and (holder.get_node(^"LandLeft") as CPUParticles2D).emitting
	dog.queue_free()
	await wait_frames(2)
	await process_frame
	var gone: bool = not is_instance_valid(holder)
	dust.queue_free()
	await remove_player(man)
	return report(made and gone, "Freed dog: its dust made on landing %s; freed with it %s" % [made, gone])


func _fewer_particles_halves_every_emitter_and_gives_it_back() -> bool:
	var settings: GameSettings = root.get_node(SETTINGS_PATH) as GameSettings
	var man: Player = await spawn_on_floor(START)
	var dog: Demon = await _spawn_dog()
	var dust: Dust = _make_dust(man, [dog])
	dog.warning_started.emit(dog.stats.attacks[0])
	var emitters: Array[CPUParticles2D] = _emitters_of(dust)
	var full: Array[int] = _amounts_of(emitters)
	settings.set_reduced_particles(true)
	await process_frame
	var expected: Array[int] = []
	for amount: int in full:
		expected.append(settings.particle_amount(amount))
	var fewer: Array[int] = _amounts_of(emitters)
	settings.set_reduced_particles(false)
	await process_frame
	var back: Array[int] = _amounts_of(emitters)
	settings.set_reduced_particles(GameSettings.DEFAULT_REDUCED_PARTICLES)
	dust.queue_free()
	dog.queue_free()
	await remove_player(man)
	return report(fewer == expected and back == full and fewer != full,
			"Fewer particles: %d emitters, %s to %s (expected %s) and back to %s"
			% [emitters.size(), full, fewer, expected, back])


func _the_man_moves_the_same_with_and_without_the_dust() -> bool:
	var without: Array[Vector2] = await _trace(false)
	var with_dust: Array[Vector2] = await _trace(true)
	var first_difference: int = -1
	for frame: int in mini(without.size(), with_dust.size()):
		if not without[frame].is_equal_approx(with_dust[frame]):
			first_difference = frame
			break
	return report(without.size() == TRACE_FRAMES and with_dust.size() == TRACE_FRAMES
			and first_difference == -1,
			"Same moves: %d and %d frames traced; first frame that differs %d (expected -1)"
			% [without.size(), with_dust.size(), first_difference])


func _the_lit_level_draws_it_under_the_rock_for_the_man_and_every_dog() -> bool:
	var level: Node = (load(LIT_LEVEL_PATH) as PackedScene).instantiate()
	var dust: Dust = level.get_node(DUST_PATH) as Dust
	root.add_child(level)
	var rig: Node = level.find_child(RIG_NAME, false, false)
	await wait_until(func() -> bool: return rig != null and bool(rig.call(&"is_ready")))
	var under_the_rock: bool = dust.get_index() < level.get_node(TILES_PATH).get_index()
	var man: Player = level.get_node(PLAYER_PATH) as Player
	man.jumped.emit(0, 0)
	var hears_the_man: bool = FIRST_JUMP_PUFFS.all(func(path: NodePath) -> bool:
			return (dust.get_node(path) as CPUParticles2D).emitting)
	var dogs: Array[Demon] = Dust.find_dogs(level)
	var deaf_to: int = dogs.filter(func(dog: Demon) -> bool:
			return not (_listens(dog.warning_started, dust) and _listens(dog.landed, dust)
					and _listens(dog.state_changed, dust))).size()
	level.queue_free()
	await process_frame
	return report(under_the_rock and hears_the_man and not dogs.is_empty() and deaf_to == 0,
			("Lit level 1: the dust drawn before the tiles once the rig is set up %s; it puffs when the man jumps %s; "
			+ "%d dogs in the level, %d it does not hear (expected 0)")
			% [under_the_rock, hears_the_man, dogs.size(), deaf_to])


func _trace(with_dust: bool) -> Array[Vector2]:
	var trace: Array[Vector2] = []
	var wall: StaticBody2D = make_wall(WALL_LEFT, WALL_RIGHT, WALL_TOP)
	var man: Player = await spawn_on_floor(START)
	var stand_in: StandInInput = put_a_stand_in(man)
	stand_in.hold_jump = true
	var dust: Dust = _make_dust(man, []) if with_dust else null
	var bursts: int = 0
	for frame: int in TRACE_FRAMES:
		for run: Vector2i in TRACE_RUN:
			if run.x == frame:
				stand_in.run_direction = float(run.y)
		if TRACE_JUMPS.has(frame):
			stand_in.press_jump()
		await physics_frame
		trace.append(man.global_position)
		if dust != null:
			bursts += _emitters_of(dust).filter(func(emitter: CPUParticles2D) -> bool:
					return emitter.emitting).size()
	if dust != null:
		dust.queue_free()
		if bursts == 0:
			trace.clear()
	await remove_player(man)
	wall.queue_free()
	await physics_frame
	return trace


func _landing_from(height: float) -> Array:
	var man: Player = spawn_player(Vector2(START.x, -height))
	var dust: Dust = _make_dust(man, [])
	var landed: bool = await wait_until_on_floor(man)
	await physics_frame
	var feet: Vector2 = _feet(man)
	var clouds: Array[CPUParticles2D] = _emitters_of(dust).filter(func(emitter: CPUParticles2D) -> bool:
			return emitter.name.begins_with(LAND_PREFIX) and emitter.emitting and _is_under(emitter, feet))
	var specks: bool = (dust.get_node(^"Debris") as CPUParticles2D).emitting
	var size: float = clouds[0].scale_amount_max if not clouds.is_empty() else 0.0
	var speed: float = clouds[0].initial_velocity_max if not clouds.is_empty() else 0.0
	dust.queue_free()
	await remove_player(man)
	return [landed and not clouds.is_empty(), specks, size, speed]


func _listens(event: Signal, listener: Object) -> bool:
	return event.get_connections().any(func(connection: Dictionary) -> bool:
			return (connection[&"callable"] as Callable).get_object() == listener)


func _make_dust(man: Player, dogs: Array[Demon]) -> Dust:
	var dust := Dust.new()
	root.add_child(dust)
	dust.setup(man, dogs)
	return dust


func _spawn_dog() -> Demon:
	var dog: Demon = DEMON_SCENE.instantiate() as Demon
	dog.position = DOG_START
	root.add_child(dog)
	await wait_frames(SETTLE_FRAMES)
	dog.process_mode = Node.PROCESS_MODE_DISABLED
	return dog


func _feet(body: Node2D) -> Vector2:
	var shape: CollisionShape2D = body.get_node(SHAPE_PATH) as CollisionShape2D
	var half: Vector2 = (shape.shape as RectangleShape2D).size * 0.5
	return shape.global_position + Vector2(0.0, half.y - _stats.feet_lift)


func _is_under(emitter: CPUParticles2D, feet: Vector2) -> bool:
	return (absf(emitter.global_position.y - feet.y) <= NEAR
			and absf(emitter.global_position.x - feet.x) <= Dust.ROLL_OFFSET + NEAR)


func _emitters_of(dust: Node) -> Array[CPUParticles2D]:
	var emitters: Array[CPUParticles2D] = []
	emitters.assign(dust.find_children("*", "CPUParticles2D", true, false))
	return emitters


func _amounts_of(emitters: Array[CPUParticles2D]) -> Array[int]:
	var amounts: Array[int] = []
	for emitter: CPUParticles2D in emitters:
		amounts.append(emitter.amount)
	return amounts
