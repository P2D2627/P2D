class_name GreedLevel
extends Level

## Level 3, greed. Every number tuned by hand is here: they replace what each toll, coin and gate has.

## The colour of the gate that is the floor where phase 2's maze starts.
const PHASE_2_FLOOR: RouteGate.RouteColor = RouteGate.RouteColor.GREEN
## How the ledger's names of phase 3's coins and imps start, after the level's name.
const PHASE_3_NAMES: Array[String] = ["%s/Coins/Phase3", "%s/Imps/Phase3"]

@export_group("Tolls")
## What each phase's toll costs.
@export_range(0, 1000000, 500) var toll_1_price: int = 10000
@export_range(0, 1000000, 500) var toll_2_price: int = 12000
## Also what he must hold when phase 3's rotations run out.
@export_range(0, 1000000, 500) var toll_3_price: int = 15000

@export_group("Coins")
## What each coin of the level gives.
@export_range(1, 100000, 1) var coin_value: int = 1000

@export_group("Rotating Gates")
## Seconds each colour's gates stay open.
@export_range(0.5, 300.0, 0.5, "suffix:s") var rotation_time: float = 15.0
## The colours in the order they take turns, then from the first again.
@export var rotation_order: Array[RouteGate.RouteColor] = [RouteGate.RouteColor.GREEN,
		RouteGate.RouteColor.BLUE, RouteGate.RouteColor.YELLOW]

@export_group("Phase 3")
## Rotations he has from the maze's start, which no death stops; without Toll 3 Price by the last, he
## dies with no coins and phase 3 starts over.
@export_range(1, 500) var phase_3_rotations: int = 28

@export_group("Parts")
## The tolls, phase 1's first.
@export var tolls: Array[TollGate] = []
@export var route_rotation: RouteRotation
@export var rotation_limit: RotationLimit
## Where phase 2's maze starts, and the save point past its end.
@export var phase_2_maze: SavePoint
@export var phase_2_end: SavePoint


## Before any part's _ready, so each starts with the level's numbers.
func _enter_tree() -> void:
	super._enter_tree()
	var prices: Array[int] = [toll_1_price, toll_2_price, toll_3_price]
	for index: int in mini(tolls.size(), prices.size()):
		tolls[index].price = prices[index]
	(get_node(^"/root/GameState") as GameProgress).ledger.toll_prices = prices
	for node: Node in find_children("*", "Area2D"):
		var coin: Coin = node as Coin
		if coin != null:
			coin.value = coin_value
	route_rotation.rotation_time = rotation_time
	route_rotation.order = rotation_order
	rotation_limit.rotations = phase_3_rotations
	if _starts_in_phase_2_maze():
		route_rotation.first_turn = _turn_with_a_floor()


## A paid toll is saved at once: a death keeps his coins, so it must keep the gate it paid for too.
func _ready() -> void:
	super._ready()
	for toll: TollGate in tolls:
		toll.paid.connect(keep_requested.emit)


## In phase 3's maze a death keeps his coins and the clock; only the rotations running out takes both.
func _restart() -> void:
	if _jump_to > 0:
		rotation_limit.forget_clock()
	elif rotation_limit.is_in_maze():
		if rotation_limit.has_run_out():
			_start_phase_3_over()
		else:
			rotation_limit.keep_clock()
		keep_requested.emit()
	super._restart()


func _start_phase_3_over() -> void:
	var names: PackedStringArray = []
	for start: String in PHASE_3_NAMES:
		names.append(start % name)
	(get_node(^"/root/GameState") as GameProgress).ledger.start_over(names)
	rotation_limit.forget_clock()


## Phase 1 starts in its base room, not at its maze's save point, which starts no phase of its own.
func _save_points_behind(phase: int, save_points: Array[SavePoint]) -> int:
	return 0 if phase == first_phase else super._save_points_behind(phase, save_points)


func _starts_in_phase_2_maze() -> bool:
	var progress: GameProgress = get_node(^"/root/GameState") as GameProgress
	return progress.has_event(phase_2_maze.event) and not progress.has_event(phase_2_end.event)


## The first turn that leaves the gate under phase 2's maze's start closed, so he does not fall through it.
func _turn_with_a_floor() -> int:
	for turn: int in rotation_order.size():
		if rotation_order[turn] != PHASE_2_FLOOR:
			return turn
	return 0
