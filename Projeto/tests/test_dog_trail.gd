# Checks that the biggest dog goes after the man by his trail (#271, phase C).
extends "res://tests/support/player_test.gd"

const BIGGEST_SCENE: PackedScene = preload("res://scenes/characters/demon/biggest_demon.tscn")
const LEVEL_PATH: String = "res://scenes/levels/lust/level1.tscn"
const STATS_PATHS: Array[String] = [
	"res://scenes/characters/demon/lust_demon_stats.tres",
	"res://scenes/characters/demon/big_demon_stats.tres",
	"res://scenes/characters/demon/jumping_demon_stats.tres",
	"res://scenes/characters/demon/tutorial_blocker_stats.tres",
]
const BIGGEST_STATS_PATH: String = "res://scenes/characters/demon/biggest_demon_stats.tres"
## How thick, in px, the one-way platforms built here are: a tile's top half, as level 1's.
const PLATFORM_DEPTH: float = 24.0
const FLOOR_HALF_LENGTH: float = 2400.0
## The dog's spot on the floor, and the man's beside it, where it notices him.
const DOG_X: float = 900.0
const MAN_NOTICED_X: float = 600.0
## A one-way platform narrower than the biggest dog's 168 px body, one jump of the man's up.
const NARROW_LEFT: float = -400.0
const NARROW_RIGHT: float = -256.0
const NARROW_TOP: float = -192.0
## A one-way platform up to the left, a one-way shelf above it reaching right over the dog.
const LEFT_PLATFORM_LEFT: float = -500.0
const LEFT_PLATFORM_RIGHT: float = -356.0
const LEFT_PLATFORM_TOP: float = -192.0
const SHELF_LEFT: float = -450.0
const SHELF_RIGHT: float = 1400.0
const SHELF_TOP: float = -384.0
const ON_LEFT_PLATFORM: Vector2 = Vector2(-428.0, -192.0)
const ON_SHELF_LEFT: Vector2 = Vector2(-300.0, -384.0)
const ON_SHELF_ABOVE_THE_DOG: Vector2 = Vector2(900.0, -384.0)
## West of the left platform's right side: the dog got this far only by going the man's way.
const WENT_LEFT_X: float = -300.0
## How high over a spot, in px, the man is put, so he lands there.
const DROP_IN: float = 40.0
## Frames given to the dog to notice the man, to him to land, and to the dog to get where he went.
const NOTICE_FRAMES: int = 120
const LAND_FRAMES: int = 120
const FOLLOW_FRAMES: int = 900
## How near a floor's top, in px, feet are to stand on it.
const ON_TOP: float = 4.0
## Level 1, on its grid of 48 px tiles: the hall's floor.
const HALL_FLOOR: float = 10320.0
const LEVEL_MAN_START: Vector2 = Vector2(7400.0, 10320.0)
const WAY_BACK: Array[Vector2] = [
	Vector2(4728.0, 10128.0), Vector2(4488.0, 9936.0), Vector2(4248.0, 9792.0), Vector2(3900.0, 9696.0),
	Vector2(3504.0, 9600.0), Vector2(3312.0, 9408.0), Vector2(3504.0, 9216.0), Vector2(3780.0, 9168.0),
	Vector2(4200.0, 8976.0), Vector2(4080.0, 8784.0), Vector2(3640.0, 8784.0), Vector2(3432.0, 8640.0),
	Vector2(3336.0, 8496.0), Vector2(3432.0, 8304.0), Vector2(4700.0, 8304.0), Vector2(5000.0, 8448.0),
	Vector2(5550.0, 8832.0), Vector2(7008.0, 10320.0), Vector2(8600.0, 10320.0),
]
## The corridor behind gate 3: the dog is in it with its feet on the corridor's floor between.
const CORRIDOR_FLOOR: float = 8304.0
const CORRIDOR_LEFT: float = 4400.0
const CORRIDOR_RIGHT: float = 4850.0
const LEVEL_SETTLE_FRAMES: int = 30
const LEVEL_NOTICE_FRAMES: int = 600
## Frames the man waits on each landing of the way back.
const WAYPOINT_FRAMES: int = 20
const LOOP_FRAMES: int = 6000
## The seed every case starts from, so the dogs' draws repeat.
const SEED: int = 27
## The seeds the leap at the man on the narrow platform is tried from.
const LEAP_SEEDS: Array[int] = [1, 2, 3, 5, 7]
## A block the dog stands on, LEDGE_TOP px over the floor, and where the man stands below it.
const LEDGE_LEFT: float = 300.0
const LEDGE_RIGHT: float = 1400.0
const LEDGE_TOP: float = -384.0
const MAN_ON_LEDGE_X: float = 600.0
const UNDER_THE_DROP: Vector2 = Vector2(-27.0, 0.0)
## How high over the dog's back, in px, the man is put to land on it.
const ON_ITS_BACK_FRAMES: int = 3
## A second one-way platform, up and to the left of the narrow one, for a trail of two steps up.
const HIGHER_LEFT: float = -700.0
const HIGHER_RIGHT: float = -556.0
const HIGHER_TOP: float = -384.0
## Where the dog is put back on the floor, as if thrown, once on the first platform.
const THROWN_TO: Vector2 = Vector2(600.0, -2.0)
const ON_FIRST_FRAMES: int = 10
## A block higher than the dog's Jump Height, and where the man stands on it.
const TOO_HIGH_LEFT: float = -700.0
const TOO_HIGH_RIGHT: float = -300.0
const TOO_HIGH_TOP: float = -300.0
## Where the man comes back down to, in the dog's sight and within its reach.
const BACK_BESIDE_IT: Vector2 = Vector2(700.0, 0.0)
const BESIDE_IT_FRAMES: int = 20
## A narrow one-way platform right over the dog's spot, out of its reach, where the man stands.
const ABOVE_IT_HALF_WIDTH: float = 72.0
const ABOVE_IT_TOP: float = -144.0
## Heights of the narrow platform, to its side, the man stands on, as a refuge.
const SIDE_REFUGE_TOPS: Array[float] = [-144.0, -192.0]
## A wide one-way platform the man stands on, and where, with room beside him for the dog.
const WIDE_LEFT: float = -900.0
const WIDE_RIGHT: float = 300.0
const WIDE_TOP: float = -192.0
const ON_THE_WIDE_ONE: Vector2 = Vector2(-300.0, -192.0)
## Where on a solid block as wide as that platform the man moves on to after landing.
const NEAR_ITS_EDGE: Vector2 = Vector2(150.0, -192.0)
## Frames the dog has, once the man has moved on from where he stood over it, to jump.
const MOVED_ON_FRAMES: int = 20
## A wall the man hides behind, on the dog's floor, where he stands, and frames the dog is watched.
const HIDING_WALL_LEFT: float = 1600.0
const HIDING_WALL_RIGHT: float = 1700.0
const HIDING_WALL_TOP: float = -1500.0
const HIDDEN: Vector2 = Vector2(2200.0, 0.0)
const HIDDEN_FRAMES: int = 600
## How near the hiding wall, in px, the dog's body gets for it to count as gone after him there.
const NEAR_THE_WALL: float = 48.0
## Frames given to the dog to bark at a step it cannot take.
const BARK_FRAMES: int = 400
const EDGE_GAPS: Array[float] = [0.0, 20.0]
const LUNGE_EDGE_GAPS: Array[float] = [40.0, 60.0, 90.0]
const AT_THE_EDGE_FRAMES: int = 600
const GROUND_TOP: float = 0.0
const STAND_OFF_MAN_X: float = 500.0
const STAND_OFF_SHELF_LEFT: float = 400.0
const STAND_OFF_SHELF_RIGHT: float = 600.0
const STAND_OFF_SHELF_TOP: float = -192.0
const ON_THE_SHELF_BY_THE_WALL: Vector2 = Vector2(STAND_OFF_MAN_X, STAND_OFF_SHELF_TOP)
const STAND_OFF_WALL_LEFT: float = 700.0
const STAND_OFF_WALL_RIGHT: float = 800.0
const STAND_OFF_WALL_TOP: float = -600.0
const STAND_OFF_SETTLE_FRAMES: int = 60
const STAND_OFF_WATCH_FRAMES: int = 240
const BARKED_IN_PLACE: float = 8.0
## A pit between the dog's floor and a block whose top is PIT_FAR_TOP.
const PIT_LEFT: float = -300.0
const PIT_RIGHT: float = 300.0
const PIT_BOTTOM: float = 600.0
const PIT_FAR_TOP: float = -220.0
const ACROSS_THE_PIT: Vector2 = Vector2(-500.0, -220.0)
const IN_THE_PIT: float = 100.0
## The dog's floor ending at FLOOR_END over a gap, past which a block's top is FAR_BLOCK_TOP.
const FLOOR_END: float = 300.0
const FAR_BLOCK_RIGHT: float = 200.0
const FAR_BLOCK_TOP: float = -192.0
const FAR_ALONG: Vector2 = Vector2(-500.0, -192.0)


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(await _it_jumps_up_onto_a_narrow_platform_after_the_man())
	results.append(await _without_follows_trail_it_stays_below())
	results.append(_only_the_biggest_dog_follows_trail())
	results.append(_only_the_biggest_dog_stands_off())
	results.append(await _it_goes_his_way_not_straight_to_him())
	results.append(await _it_drops_onto_the_floor_where_the_man_stands())
	results.append(await _the_man_on_its_back_is_no_step_of_his_trail())
	results.append(await _thrown_back_it_takes_the_trail_again())
	results.append(await _at_a_step_too_high_it_barks())
	results.append(await _at_a_pit_too_wide_to_jump_up_across_it_stops_and_barks())
	results.append(await _it_jumps_up_onto_the_near_end_of_a_floor_he_landed_far_along())
	results.append(await _with_the_man_standing_right_above_it_it_barks_below())
	for top: float in SIDE_REFUGE_TOPS:
		results.append(await _with_the_man_on_a_narrow_platform_to_its_side_it_barks_below(top))
	results.append(await _with_its_leap_the_man_on_a_narrow_platform_to_its_side_dies())
	results.append(await _with_the_man_on_a_wide_platform_it_jumps_up_beside_him())
	results.append(await _with_the_man_near_the_edge_on_its_side_it_jumps_up_to_him())
	for gap: float in EDGE_GAPS:
		results.append(await _with_the_man_at_the_edge_on_its_side_it_never_jumps_at_his_legs(gap))
		results.append(await _with_its_leap_the_man_at_the_edge_on_its_side_dies_with_no_jump_first(gap))
	for gap: float in LUNGE_EDGE_GAPS:
		results.append(await _with_its_leap_the_man_near_the_edge_on_its_side_dies_never_falling_back_by_the_block(gap))
	results.append(await _by_a_wall_too_near_the_man_for_its_stand_off_it_paces_and_never_barks_in_place())
	results.append(await _once_he_moves_on_from_over_it_it_jumps_at_once())
	results.append(await _with_the_man_back_beside_it_it_lets_go_of_the_trail())
	results.append(await _in_level_1_it_goes_the_way_back_round_after_him())
	finish(results)


## The dog stands on a block after the man.
func _it_drops_onto_the_floor_where_the_man_stands() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var ledge: StaticBody2D = make_wall(LEDGE_LEFT, LEDGE_RIGHT, LEDGE_TOP)
	seed(SEED)
	var big: Demon = BIGGEST_SCENE.instantiate() as Demon
	big.stats = big.stats.duplicate() as DemonStats
	big.stats.pack_variation = 0.0
	big.stats.attacks = _copy_of_attacks(big.stats, false)
	big.position = Vector2(DOG_X, LEDGE_TOP - 2.0)
	big.faces_left = true
	root.add_child(big)
	await wait_until(big.is_on_floor)
	var player: Player = await spawn_on_floor(Vector2(MAN_ON_LEDGE_X, LEDGE_TOP - 2.0))
	player.god_mode = true
	await wait_until(big.has_target, NOTICE_FRAMES)
	await _land(player, UNDER_THE_DROP)
	var apart: float = big.get_half_size().x + KnockOff.box_of(player).size.x / 2.0
	var over_him: Array[bool] = [false]
	var down: bool = await wait_until(func() -> bool:
			if not big.is_on_floor() and big.global_position.y > LEDGE_TOP \
					and absf(big.global_position.x - player.global_position.x) < apart:
				over_him[0] = true
			return _stands_at(big, 0.0), FOLLOW_FRAMES)
	big.queue_free()
	ground.queue_free()
	ledge.queue_free()
	await remove_player(player)
	return report(down and over_him[0], ("Biggest dog: down off a block %.0f px high onto the floor where the man "
			+ "stands %s, coming down over him %s") % [-LEDGE_TOP, down, over_him[0]])


## The man lands on the dog's back, then goes up from there onto the narrow platform.
func _the_man_on_its_back_is_no_step_of_his_trail() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var narrow: StaticBody2D = _make_one_way(NARROW_LEFT, NARROW_RIGHT, NARROW_TOP)
	var wall: StaticBody2D = make_wall(HIDING_WALL_LEFT, HIDING_WALL_RIGHT, HIDING_WALL_TOP)
	var big: Demon = await _spawn_biggest(true)
	var player: Player = await _noticed_man(big)
	var back: float = big.global_position.y - big.get_half_size().y * 2.0
	await _land(player, Vector2(big.global_position.x, back))
	await wait_frames(ON_ITS_BACK_FRAMES)
	await _land(player, Vector2((NARROW_LEFT + NARROW_RIGHT) / 2.0, NARROW_TOP))
	await _land(player, HIDDEN)
	var up: bool = await wait_until(func() -> bool: return _stands_at(big, NARROW_TOP), FOLLOW_FRAMES)
	big.queue_free()
	for body: StaticBody2D in [ground, narrow, wall]:
		body.queue_free()
	await remove_player(player)
	return report(up, "Biggest dog: the man went up by its back onto a platform, and it jumped up onto it %s" % up)


## The man goes up two platforms, and on out of the dog's sight; once the dog is on the first.
func _thrown_back_it_takes_the_trail_again() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var narrow: StaticBody2D = _make_one_way(NARROW_LEFT, NARROW_RIGHT, NARROW_TOP)
	var higher: StaticBody2D = _make_one_way(HIGHER_LEFT, HIGHER_RIGHT, HIGHER_TOP)
	var wall: StaticBody2D = make_wall(HIDING_WALL_LEFT, HIDING_WALL_RIGHT, HIDING_WALL_TOP)
	var big: Demon = await _spawn_biggest(true)
	var player: Player = await _noticed_man(big)
	await _land(player, Vector2((NARROW_LEFT + NARROW_RIGHT) / 2.0, NARROW_TOP))
	await _land(player, Vector2((HIGHER_LEFT + HIGHER_RIGHT) / 2.0, HIGHER_TOP))
	await _land(player, HIDDEN)
	var on_first: bool = await wait_until(func() -> bool: return _stands_at(big, NARROW_TOP), FOLLOW_FRAMES)
	await wait_frames(ON_FIRST_FRAMES)
	big.global_position = THROWN_TO
	big.velocity = Vector2.ZERO
	var up: bool = await wait_until(func() -> bool: return _stands_at(big, HIGHER_TOP), FOLLOW_FRAMES)
	big.queue_free()
	for body: StaticBody2D in [ground, narrow, higher, wall]:
		body.queue_free()
	await remove_player(player)
	return report(on_first and up, ("Biggest dog: up on the first platform %s; put back on the floor, it took the "
			+ "trail again up onto the second %s") % [on_first, up])


## The man goes up onto a block higher than the dog's Jump Height.
func _at_a_step_too_high_it_barks() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var block: StaticBody2D = make_wall(TOO_HIGH_LEFT, TOO_HIGH_RIGHT, TOO_HIGH_TOP)
	var big: Demon = await _spawn_biggest(true)
	var player: Player = await _noticed_man(big)
	var barks: Array[int] = [0]
	big.barked.connect(func(_hops: bool) -> void: barks[0] += 1)
	await _land(player, Vector2((TOO_HIGH_LEFT + TOO_HIGH_RIGHT) / 2.0, TOO_HIGH_TOP))
	var barked: bool = await wait_until(func() -> bool: return barks[0] > 0, BARK_FRAMES)
	big.queue_free()
	ground.queue_free()
	block.queue_free()
	await remove_player(player)
	return report(barked, "Biggest dog: the man on a block %.0f px high, over its Jump Height; it barked %s"
			% [-TOO_HIGH_TOP, barked])


## The man goes up across a pit onto a block on its far side, too far for the dog's jump.
func _at_a_pit_too_wide_to_jump_up_across_it_stops_and_barks() -> bool:
	var near_side: StaticBody2D = make_wall(PIT_RIGHT, FLOOR_HALF_LENGTH, 0.0, PIT_BOTTOM)
	var far_side: StaticBody2D = make_wall(-FLOOR_HALF_LENGTH, PIT_LEFT, PIT_FAR_TOP, PIT_BOTTOM)
	var bottom: StaticBody2D = make_platform(PIT_LEFT, PIT_RIGHT, PIT_BOTTOM)
	var big: Demon = await _spawn_biggest(true)
	var player: Player = await _noticed_man(big)
	var barks: Array[int] = [0]
	big.barked.connect(func(_hops: bool) -> void: barks[0] += 1)
	await _land(player, ACROSS_THE_PIT)
	var fell_in: Array[bool] = [false]
	await wait_until(func() -> bool:
			fell_in[0] = fell_in[0] or big.global_position.y > IN_THE_PIT
			return fell_in[0], BARK_FRAMES)
	big.queue_free()
	for body: StaticBody2D in [near_side, far_side, bottom]:
		body.queue_free()
	await remove_player(player)
	return report(not fell_in[0] and barks[0] > 0, ("Biggest dog: the man across a pit %.0f px wide, %.0f px up; it "
			+ "fell into the pit %s (false), barked %s") % [PIT_RIGHT - PIT_LEFT, -PIT_FAR_TOP, fell_in[0], barks[0] > 0])


## The man goes up across a gap at the end of the dog's floor onto a higher block.
func _it_jumps_up_onto_the_near_end_of_a_floor_he_landed_far_along() -> bool:
	var near_side: StaticBody2D = make_wall(FLOOR_END, FLOOR_HALF_LENGTH, 0.0, PIT_BOTTOM)
	var far_side: StaticBody2D = make_wall(-FLOOR_HALF_LENGTH, FAR_BLOCK_RIGHT, FAR_BLOCK_TOP, PIT_BOTTOM)
	var bottom: StaticBody2D = make_platform(FAR_BLOCK_RIGHT, FLOOR_END, PIT_BOTTOM)
	var big: Demon = await _spawn_biggest(true)
	var player: Player = await _noticed_man(big)
	await _land(player, FAR_ALONG)
	var up: bool = await wait_until(func() -> bool: return _stands_at(big, FAR_BLOCK_TOP), FOLLOW_FRAMES)
	big.queue_free()
	for body: StaticBody2D in [near_side, far_side, bottom]:
		body.queue_free()
	await remove_player(player)
	return report(up, ("Biggest dog: the man %.0f px up across a gap of %.0f px, landed %.0f px past its near end; "
			+ "it jumped up onto that floor %s") % [-FAR_BLOCK_TOP, FLOOR_END - FAR_BLOCK_RIGHT,
			FAR_BLOCK_RIGHT - FAR_ALONG.x, up])


## The man goes up onto a narrow platform to the dog's side, top px over the floor.
func _with_the_man_on_a_narrow_platform_to_its_side_it_barks_below(top: float) -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var narrow: StaticBody2D = _make_one_way(NARROW_LEFT, NARROW_RIGHT, top)
	var big: Demon = await _spawn_biggest(true)
	var player: Player = await _noticed_man(big)
	var jumps: Array[int] = [0]
	var barks: Array[int] = [0]
	big.took_off.connect(func() -> void: jumps[0] += 1)
	big.barked.connect(func(_hops: bool) -> void: barks[0] += 1)
	var there: bool = await _land(player, Vector2((NARROW_LEFT + NARROW_RIGHT) / 2.0, top))
	await wait_frames(BARK_FRAMES)
	var still_there: bool = player.is_on_floor() and absf(player.global_position.y - top) <= ON_TOP
	big.queue_free()
	ground.queue_free()
	narrow.queue_free()
	await remove_player(player)
	return report(there and still_there and jumps[0] == 0 and barks[0] > 0, ("Biggest dog: the man on a platform "
			+ "%.0f px wide, %.0f px up, to its side %s, still there %s; it jumped %d time(s) (0) and barked %s")
			% [NARROW_RIGHT - NARROW_LEFT, -top, there, still_there, jumps[0], barks[0] > 0])


## With its own attacks, which Leap To Other Floors.
func _with_its_leap_the_man_on_a_narrow_platform_to_its_side_dies() -> bool:
	var outcomes: Array[String] = []
	var passed: bool = true
	for leap_seed: int in LEAP_SEEDS:
		var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
		var narrow: StaticBody2D = _make_one_way(NARROW_LEFT, NARROW_RIGHT, NARROW_TOP)
		var big: Demon = await _spawn_biggest(true, true, leap_seed)
		var player: Player = await _noticed_man(big)
		var there: bool = await _land(player, Vector2((NARROW_LEFT + NARROW_RIGHT) / 2.0, NARROW_TOP))
		player.god_mode = false
		var died: bool = await wait_until(player.is_dead, FOLLOW_FRAMES)
		var cause: StringName = player.get_death_cause()
		passed = passed and there and died and cause == &"biggest_demon"
		outcomes.append("seed %d: there %s, died %s (%s)" % [leap_seed, there, died, cause])
		big.queue_free()
		ground.queue_free()
		narrow.queue_free()
		await remove_player(player)
	return report(passed, "Biggest dog with its leap, the man on a platform %.0f px wide, %.0f px up, to its side: %s"
			% [NARROW_RIGHT - NARROW_LEFT, -NARROW_TOP, "; ".join(outcomes)])


## The man stands on a wide platform where he landed.
func _with_the_man_on_a_wide_platform_it_jumps_up_beside_him() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var wide: StaticBody2D = _make_one_way(WIDE_LEFT, WIDE_RIGHT, WIDE_TOP)
	var big: Demon = await _spawn_biggest(true)
	var player: Player = await _noticed_man(big)
	await _land(player, ON_THE_WIDE_ONE)
	var up: bool = await wait_until(func() -> bool: return _stands_at(big, WIDE_TOP), FOLLOW_FRAMES)
	var his_side: bool = signf(big.global_position.x - player.global_position.x) == signf(DOG_X - ON_THE_WIDE_ONE.x)
	var still_there: bool = player.is_on_floor() and absf(player.global_position.y - WIDE_TOP) <= ON_TOP
	big.queue_free()
	ground.queue_free()
	wide.queue_free()
	await remove_player(player)
	return report(up and his_side and still_there, ("Biggest dog: the man standing on a platform %.0f px wide, %.0f px "
			+ "up; it jumped up beside him %s, on its own side of him %s, with him still there %s")
			% [WIDE_RIGHT - WIDE_LEFT, -WIDE_TOP, up, his_side, still_there])


## The man lands on a solid block as wide as that platform.
func _with_the_man_near_the_edge_on_its_side_it_jumps_up_to_him() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var block: StaticBody2D = make_wall(WIDE_LEFT, WIDE_RIGHT, WIDE_TOP)
	var big: Demon = await _spawn_biggest(true)
	var player: Player = await _noticed_man(big)
	var jumps: Array[int] = [0]
	big.took_off.connect(func() -> void: jumps[0] += 1)
	var landed: bool = await _land(player, ON_THE_WIDE_ONE)
	var moved_on: bool = await _land(player, NEAR_ITS_EDGE)
	var up: bool = await wait_until(func() -> bool: return _stands_at(big, WIDE_TOP), BARK_FRAMES)
	big.queue_free()
	ground.queue_free()
	block.queue_free()
	await remove_player(player)
	return report(landed and moved_on and up and jumps[0] == 1, ("Biggest dog: the man landed on a block %.0f px "
			+ "up %s, then stood %.0f px from its edge on its side %s; it jumped up onto the block %s, in %d jump(s) "
			+ "(1)") % [-WIDE_TOP, landed, WIDE_RIGHT - NEAR_ITS_EDGE.x, moved_on, up, jumps[0]])


func _with_the_man_at_the_edge_on_its_side_it_never_jumps_at_his_legs(gap: float) -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var block: StaticBody2D = make_wall(WIDE_LEFT, WIDE_RIGHT, WIDE_TOP)
	var big: Demon = await _spawn_biggest(true)
	var player: Player = await _noticed_man(big)
	var jumps: Array[int] = [0]
	var barks: Array[int] = [0]
	big.took_off.connect(func() -> void: jumps[0] += 1)
	big.barked.connect(func(_hops: bool) -> void: barks[0] += 1)
	var landed: bool = await _land(player, ON_THE_WIDE_ONE)
	var moved_on: bool = await _land(player, _at_the_edge(player, gap))
	await wait_frames(AT_THE_EDGE_FRAMES)
	var still_there: bool = player.is_on_floor() and absf(player.global_position.y - WIDE_TOP) <= ON_TOP
	big.queue_free()
	ground.queue_free()
	block.queue_free()
	await remove_player(player)
	return report(landed and moved_on and still_there and jumps[0] == 0 and barks[0] > 0, ("Biggest dog with no "
			+ "leap: the man %.0f px from the edge of a block %.0f px up, on its side, %s, still there %s; in %d frames "
			+ "it jumped %d time(s) (0) and barked %d time(s) (1 or more)") % [gap, -WIDE_TOP, moved_on and landed,
			still_there, AT_THE_EDGE_FRAMES, jumps[0], barks[0]])


func _with_its_leap_the_man_at_the_edge_on_its_side_dies_with_no_jump_first(gap: float) -> bool:
	var outcomes: Array[String] = []
	var passed: bool = true
	for leap_seed: int in LEAP_SEEDS:
		var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
		var block: StaticBody2D = make_wall(WIDE_LEFT, WIDE_RIGHT, WIDE_TOP)
		var big: Demon = await _spawn_biggest(true, true, leap_seed)
		var player: Player = await _noticed_man(big)
		var jumps: Array[int] = [0]
		big.took_off.connect(func() -> void: jumps[0] += 1)
		var landed: bool = await _land(player, ON_THE_WIDE_ONE)
		var moved_on: bool = await _land(player, _at_the_edge(player, gap))
		player.god_mode = false
		var died: bool = await wait_until(player.is_dead, AT_THE_EDGE_FRAMES)
		var cause: StringName = player.get_death_cause()
		passed = passed and landed and moved_on and died and cause == &"biggest_demon" and jumps[0] == 0
		outcomes.append("seed %d: there %s, died %s (%s), %d jump(s)" % [leap_seed, landed and moved_on, died, cause,
				jumps[0]])
		big.queue_free()
		ground.queue_free()
		block.queue_free()
		await remove_player(player)
	return report(passed, ("Biggest dog with its leap, the man %.0f px from the edge of a block %.0f px up, on its "
			+ "side: dies within %d frames with no jump (0) first: %s") % [gap, -WIDE_TOP, AT_THE_EDGE_FRAMES,
			"; ".join(outcomes)])


func _with_its_leap_the_man_near_the_edge_on_its_side_dies_never_falling_back_by_the_block(gap: float) -> bool:
	var outcomes: Array[String] = []
	var passed: bool = true
	for leap_seed: int in LEAP_SEEDS:
		var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH, GROUND_TOP)
		var block: StaticBody2D = make_wall(WIDE_LEFT, WIDE_RIGHT, WIDE_TOP)
		var big: Demon = await _spawn_biggest(true, true, leap_seed)
		var player: Player = await _noticed_man(big)
		var jumps: Array[int] = [0]
		big.took_off.connect(func() -> void: jumps[0] += 1)
		var landed: bool = await _land(player, ON_THE_WIDE_ONE)
		var moved_on: bool = await _land(player, _at_the_edge(player, gap))
		player.god_mode = false
		var falls: int = 0
		var down: bool = false
		for _frame: int in AT_THE_EDGE_FRAMES:
			await physics_frame
			if player.is_dead():
				break
			var lunged_back_down: bool = big.get_state() == Demon.State.LUNGE and _stands_at(big, GROUND_TOP)
			if lunged_back_down and not down:
				falls += 1
			down = lunged_back_down
		var died: bool = player.is_dead()
		var cause: StringName = player.get_death_cause()
		passed = passed and landed and moved_on and died and cause == &"biggest_demon" and falls == 0 \
				and jumps[0] == 0
		outcomes.append("seed %d: there %s, died %s (%s), %d fall(s) back by the block, %d jump(s)" % [leap_seed,
				landed and moved_on, died, cause, falls, jumps[0]])
		big.queue_free()
		ground.queue_free()
		block.queue_free()
		await remove_player(player)
	return report(passed, ("Biggest dog with its leap, the man %.0f px from the edge of a block %.0f px up, on its "
			+ "side: dies within %d frames with no lunge falling back by the block (0) and no jump (0): %s") % [gap, -WIDE_TOP,
			AT_THE_EDGE_FRAMES, "; ".join(outcomes)])


func _at_the_edge(man: Player, gap: float) -> Vector2:
	return Vector2(WIDE_RIGHT - body_size(man).x / 2.0 - gap, WIDE_TOP)


func _by_a_wall_too_near_the_man_for_its_stand_off_it_paces_and_never_barks_in_place() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var shelf: StaticBody2D = _make_one_way(STAND_OFF_SHELF_LEFT, STAND_OFF_SHELF_RIGHT, STAND_OFF_SHELF_TOP)
	var big: Demon = await _spawn_biggest(false)
	var player: Player = await spawn_on_floor(Vector2(STAND_OFF_MAN_X, -2.0))
	player.god_mode = true
	var noticed: bool = await wait_until(big.has_target, NOTICE_FRAMES)
	var wall: StaticBody2D = make_wall(STAND_OFF_WALL_LEFT, STAND_OFF_WALL_RIGHT, STAND_OFF_WALL_TOP)
	var on_shelf: bool = await _land(player, ON_THE_SHELF_BY_THE_WALL)
	await wait_frames(STAND_OFF_SETTLE_FRAMES)
	var barked_at: Array[float] = []
	big.barked.connect(func(_hops: bool) -> void: barked_at.append(big.global_position.x))
	await wait_frames(STAND_OFF_WATCH_FRAMES)
	var in_place: int = 0
	for bark: int in range(1, barked_at.size()):
		if absf(barked_at[bark] - barked_at[bark - 1]) < BARKED_IN_PLACE:
			in_place += 1
	var stand_off: float = big.stats.out_of_reach_stand_off
	big.queue_free()
	ground.queue_free()
	wall.queue_free()
	shelf.queue_free()
	await remove_player(player)
	return report(noticed and on_shelf and stand_off > 0.0 and barked_at.size() >= 2 and in_place == 0,
			("Biggest dog, noticing the man %s, him on a shelf %.0f px up %s and a wall %.0f px from him on its "
			+ "side, inside its stand-off of %.0f px: %d barks in %d frames, at x %s, %d of them where it barked "
			+ "before (0)") % [noticed, -STAND_OFF_SHELF_TOP, on_shelf, STAND_OFF_WALL_LEFT - STAND_OFF_MAN_X, stand_off,
			barked_at.size(), STAND_OFF_WATCH_FRAMES, barked_at, in_place])


## The man stands on the narrow platform right over the dog until it barks at him.
func _once_he_moves_on_from_over_it_it_jumps_at_once() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var above: StaticBody2D = _make_one_way(DOG_X - ABOVE_IT_HALF_WIDTH, DOG_X + ABOVE_IT_HALF_WIDTH, ABOVE_IT_TOP)
	var wall: StaticBody2D = make_wall(HIDING_WALL_LEFT, HIDING_WALL_RIGHT, HIDING_WALL_TOP)
	var big: Demon = await _spawn_biggest(true)
	var player: Player = await _noticed_man(big)
	var barks: Array[int] = [0]
	var jumps: Array[int] = [0]
	big.barked.connect(func(_hops: bool) -> void: barks[0] += 1)
	big.took_off.connect(func() -> void: jumps[0] += 1)
	await _land(player, Vector2(DOG_X, ABOVE_IT_TOP))
	var barked: bool = await wait_until(func() -> bool: return barks[0] > 0, BARK_FRAMES)
	var gone: bool = await _land(player, HIDDEN)
	var jumped: bool = await wait_until(func() -> bool: return jumps[0] > 0, MOVED_ON_FRAMES)
	big.queue_free()
	for body: StaticBody2D in [ground, above, wall]:
		body.queue_free()
	await remove_player(player)
	return report(barked and gone and jumped, ("Biggest dog: barked at the man over it %s; he moved on out of its "
			+ "sight %s; it jumped up after him within %d frames %s") % [barked, gone, MOVED_ON_FRAMES, jumped])


## The man goes up onto the narrow platform and at once comes back down beside the dog.
func _with_the_man_back_beside_it_it_lets_go_of_the_trail() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var narrow: StaticBody2D = _make_one_way(NARROW_LEFT, NARROW_RIGHT, NARROW_TOP)
	var wall: StaticBody2D = make_wall(HIDING_WALL_LEFT, HIDING_WALL_RIGHT, HIDING_WALL_TOP)
	var big: Demon = await _spawn_biggest(true)
	var player: Player = await _noticed_man(big)
	await _land(player, Vector2((NARROW_LEFT + NARROW_RIGHT) / 2.0, NARROW_TOP))
	await _land(player, BACK_BESIDE_IT)
	await wait_frames(BESIDE_IT_FRAMES)
	var hidden: bool = await _land(player, HIDDEN)
	var eastmost: Array[float] = [big.global_position.x]
	var went_up: bool = await wait_until(func() -> bool:
			eastmost[0] = maxf(eastmost[0], big.global_position.x)
			return _stands_at(big, NARROW_TOP), HIDDEN_FRAMES)
	var to_the_wall: bool = eastmost[0] >= HIDING_WALL_LEFT - big.get_half_size().x - NEAR_THE_WALL
	big.queue_free()
	for body: StaticBody2D in [ground, narrow, wall]:
		body.queue_free()
	await remove_player(player)
	return report(hidden and not went_up and to_the_wall, ("Biggest dog: the man back beside it from the platform, "
			+ "then hidden behind a wall on its floor %s; it went up onto the platform %s (false), and went after him "
			+ "to the wall %s (x %.0f)") % [hidden, went_up, to_the_wall, eastmost[0]])


func _it_jumps_up_onto_a_narrow_platform_after_the_man() -> bool:
	var up: bool = await _up_onto_the_narrow_platform(true)
	return report(up, "Biggest dog: up onto a one-way platform %.0f px wide, %.0f px up, after the man %s"
			% [NARROW_RIGHT - NARROW_LEFT, -NARROW_TOP, up])


func _without_follows_trail_it_stays_below() -> bool:
	var up: bool = await _up_onto_the_narrow_platform(false)
	return report(not up, "Biggest dog without Follows Trail: up onto the same platform %s (false)" % up)


func _only_the_biggest_dog_follows_trail() -> bool:
	var others: Array[String] = []
	if DemonStats.new().follows_trail:
		others.append("DemonStats.new()")
	for path: String in STATS_PATHS:
		if (load(path) as DemonStats).follows_trail:
			others.append(path.get_file())
	var biggest: bool = (load(BIGGEST_STATS_PATH) as DemonStats).follows_trail
	return report(biggest and others.is_empty(), "Follows Trail: biggest dog %s (true), others with it: %s"
			% [biggest, others if not others.is_empty() else "none"])


func _only_the_biggest_dog_stands_off() -> bool:
	var others: Array[String] = []
	if DemonStats.new().out_of_reach_stand_off != 0.0:
		others.append("DemonStats.new()")
	for path: String in STATS_PATHS:
		if (load(path) as DemonStats).out_of_reach_stand_off != 0.0:
			others.append(path.get_file())
	var biggest: float = (load(BIGGEST_STATS_PATH) as DemonStats).out_of_reach_stand_off
	return report(biggest > 0.0 and others.is_empty(), ("Out Of Reach Stand Off: biggest dog %.0f px (above 0), "
			+ "others with one: %s") % [biggest, others if not others.is_empty() else "none"])


## The biggest dog, with Follows Trail as given, notices the man on the floor.
func _up_onto_the_narrow_platform(follows_trail: bool) -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var narrow: StaticBody2D = _make_one_way(NARROW_LEFT, NARROW_RIGHT, NARROW_TOP)
	var wall: StaticBody2D = make_wall(HIDING_WALL_LEFT, HIDING_WALL_RIGHT, HIDING_WALL_TOP)
	var big: Demon = await _spawn_biggest(follows_trail)
	var player: Player = await _noticed_man(big)
	await _land(player, Vector2((NARROW_LEFT + NARROW_RIGHT) / 2.0, NARROW_TOP))
	await _land(player, HIDDEN)
	var up: bool = await wait_until(func() -> bool: return _stands_at(big, NARROW_TOP), FOLLOW_FRAMES)
	big.queue_free()
	for body: StaticBody2D in [ground, narrow, wall]:
		body.queue_free()
	await remove_player(player)
	return up


## The man goes up onto a narrow platform right over the dog, out of its reach, and stands there.
func _with_the_man_standing_right_above_it_it_barks_below() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var above: StaticBody2D = _make_one_way(DOG_X - ABOVE_IT_HALF_WIDTH, DOG_X + ABOVE_IT_HALF_WIDTH, ABOVE_IT_TOP)
	var big: Demon = await _spawn_biggest(true)
	var player: Player = await _noticed_man(big)
	var jumps: Array[int] = [0]
	var barks: Array[int] = [0]
	big.took_off.connect(func() -> void: jumps[0] += 1)
	big.barked.connect(func(_hops: bool) -> void: barks[0] += 1)
	var there: bool = await _land(player, Vector2(DOG_X, ABOVE_IT_TOP))
	await wait_frames(BARK_FRAMES)
	big.queue_free()
	ground.queue_free()
	above.queue_free()
	await remove_player(player)
	return report(there and jumps[0] == 0 and barks[0] > 0, ("Biggest dog: the man standing on a platform %.0f px "
			+ "over it %s; it jumped %d time(s) (0) and barked %s") % [-ABOVE_IT_TOP, there, jumps[0], barks[0] > 0])


func _it_goes_his_way_not_straight_to_him() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_LENGTH, FLOOR_HALF_LENGTH)
	var left: StaticBody2D = _make_one_way(LEFT_PLATFORM_LEFT, LEFT_PLATFORM_RIGHT, LEFT_PLATFORM_TOP)
	var shelf: StaticBody2D = _make_one_way(SHELF_LEFT, SHELF_RIGHT, SHELF_TOP)
	var big: Demon = await _spawn_biggest(true)
	var player: Player = await _noticed_man(big)
	for spot: Vector2 in [ON_LEFT_PLATFORM, ON_SHELF_LEFT, ON_SHELF_ABOVE_THE_DOG]:
		await _land(player, spot)
	var westmost: Array[float] = [big.global_position.x]
	var up: bool = await wait_until(func() -> bool:
			westmost[0] = minf(westmost[0], big.global_position.x)
			return _stands_at(big, SHELF_TOP), FOLLOW_FRAMES)
	big.queue_free()
	for body: StaticBody2D in [ground, left, shelf]:
		body.queue_free()
	await remove_player(player)
	return report(up and westmost[0] <= WENT_LEFT_X,
			("Biggest dog: the man went up by a platform to its left and along a shelf to right above it; it "
			+ "went as far west as x %.0f (%.0f or less) and up onto the shelf %s") % [westmost[0], WENT_LEFT_X, up])


## Level 1: the man, out of harm's way with god mode, is noticed by the biggest dog at its post.
func _in_level_1_it_goes_the_way_back_round_after_him() -> bool:
	seed(SEED)
	var level: Node = (load(LEVEL_PATH) as PackedScene).instantiate()
	root.add_child(level)
	await wait_frames(LEVEL_SETTLE_FRAMES)
	var big: Demon = level.get_node(^"Dogs/P3BiggestDog") as Demon
	var man: Player = level.get_node(^"Player") as Player
	man.god_mode = true
	# Its statue was used: gate 3 is open and the dog awake.
	(big as BiggestDemon).wake()
	(level.get_node(^"Gates/P3Gate3") as Gate).open_now()
	man.global_position = LEVEL_MAN_START + Vector2(0.0, -DROP_IN)
	man.velocity = Vector2.ZERO
	var noticed: bool = await wait_until(big.has_target, LEVEL_NOTICE_FRAMES)
	var landed_all: bool = true
	for spot: Vector2 in WAY_BACK:
		landed_all = await _land(man, spot) and landed_all
		await wait_frames(WAYPOINT_FRAMES)
	var in_corridor: Array[bool] = [false]
	var back: bool = await wait_until(func() -> bool:
			var at: Vector2 = big.global_position
			if big.is_on_floor() and absf(at.y - CORRIDOR_FLOOR) <= ON_TOP \
					and at.x >= CORRIDOR_LEFT and at.x <= CORRIDOR_RIGHT:
				in_corridor[0] = true
			return in_corridor[0] and _stands_at(big, HALL_FLOOR), LOOP_FRAMES)
	var dog_at: Vector2 = big.global_position
	level.queue_free()
	await wait_frames(2)
	return report(noticed and landed_all and back,
			("Level 1: noticed %s; the man landed on every spot of the way back %s; the dog went through the "
			+ "corridor behind gate 3 %s and back down into the hall %s within %d frames (at %.0f, %.0f)")
			% [noticed, landed_all, in_corridor[0], back, LOOP_FRAMES, dog_at.x, dog_at.y])


## The biggest dog at DOG_X on the floor, facing left, with its own copy of Stats.
func _spawn_biggest(follows_trail: bool, leaps: bool = false, a_seed: int = SEED) -> Demon:
	seed(a_seed)
	var big: Demon = BIGGEST_SCENE.instantiate() as Demon
	big.stats = big.stats.duplicate() as DemonStats
	big.stats.follows_trail = follows_trail
	big.stats.pack_variation = 0.0
	big.stats.attacks = _copy_of_attacks(big.stats, leaps)
	big.position = Vector2(DOG_X, -2.0)
	big.faces_left = true
	root.add_child(big)
	await wait_until(big.is_on_floor)
	return big


## A copy of each of the attacks in stats.
func _copy_of_attacks(stats: DemonStats, leaps: bool) -> Array[DemonAttack]:
	var attacks: Array[DemonAttack] = []
	for attack: DemonAttack in stats.attacks:
		var copy: DemonAttack = attack.duplicate() as DemonAttack
		copy.leaps_to_other_floors = leaps and attack.leaps_to_other_floors
		attacks.append(copy)
	return attacks


## The man on the floor at MAN_NOTICED_X, once the dog has noticed him.
func _noticed_man(big: Demon) -> Player:
	var player: Player = await spawn_on_floor(Vector2(MAN_NOTICED_X, -2.0))
	player.god_mode = true
	await wait_until(big.has_target, NOTICE_FRAMES)
	return player


## Puts the man DROP_IN px over spot, and waits for him to land there.
func _land(man: Player, spot: Vector2) -> bool:
	man.global_position = spot + Vector2(0.0, -DROP_IN)
	man.velocity = Vector2.ZERO
	return await wait_until(func() -> bool:
			return man.is_on_floor() and absf(man.global_position.y - spot.y) <= ON_TOP, LAND_FRAMES)


## True when the dog stands on a floor whose top is at y.
func _stands_at(dog: Demon, y: float) -> bool:
	return dog.is_on_floor() and absf(dog.global_position.y - y) <= ON_TOP


## A one-way platform from x = left to x = right, with its top edge at y = top.
func _make_one_way(left: float, right: float, top: float) -> StaticBody2D:
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(right - left, PLATFORM_DEPTH)
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = shape
	collision.one_way_collision = true
	var platform: StaticBody2D = StaticBody2D.new()
	platform.position = Vector2((left + right) / 2.0, top + PLATFORM_DEPTH / 2.0)
	platform.add_child(collision)
	root.add_child(platform)
	return platform
