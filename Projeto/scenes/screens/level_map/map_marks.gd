extends Node2D

const LevelMap := preload("res://scenes/screens/level_map/level_map.gd")
const MapIcon := preload("res://scenes/screens/level_map/map_icon.gd")
const MapMark := preload("res://scenes/screens/level_map/map_mark.gd")
const MapView := preload("res://scenes/screens/level_map/map_view.gd")
const GateCheckpoint := preload("res://scenes/objects/gates/gate_checkpoint.gd")
const PROGRESS_PATH: NodePath = ^"/root/GameState"
## How far over a gate's top its checkpoint star sits, in px of the level.
const STAR_LIFT: float = 24.0
const ABOVE_THE_FLOOR: Vector2 = Vector2(0.0, -0.5)

@export_group("Icons")
@export var velvet: MapIcon
@export var gate_shut: MapIcon
@export var gate_open: MapIcon
@export var statue: MapIcon
@export var statue_lit: MapIcon
@export var saved: MapIcon
@export var tent: MapIcon
@export_group("Feel")
@export_range(0.0, 3.0, 0.05, "suffix:s") var turn_time: float = 0.5
@export_range(0.0, 1.0, 0.05) var named_from: float = 0.5

var _map: LevelMap = null
var _spots: Array[Spot] = []


func follow(map: LevelMap, nodes: Array[Node]) -> void:
	let_go()
	_map = map
	for node: Node in nodes:
		if node is Gate:
			_add_the_gate(node as Gate)
		elif node is GateUnlocker:
			_add_the_statue(node as GateUnlocker)
		elif node is SavePoint:
			_add_the_save(node as SavePoint)
		elif node is AsmodeusDirector:
			_add_the_tent(node as AsmodeusDirector)
		elif node is TutorialDemon:
			_add_the_friend(node as TutorialDemon)


func let_go() -> void:
	_map = null
	_spots.clear()
	for mark: Node in get_children():
		remove_child(mark)
		mark.queue_free()


func show_in(view: MapView, delta: float) -> void:
	for spot: Spot in _spots:
		if is_instance_valid(spot.node):
			spot.advance(delta / turn_time if turn_time > 0.0 else 1.0)
			_place(spot, view)
		else:
			spot.show_at(Vector2.ZERO, 0.0, view.icon_size)


func seen_icons() -> Array[MapIcon]:
	var icons: Array[MapIcon] = []
	for spot: Spot in _spots:
		var icon: MapIcon = spot.get_icon() if is_instance_valid(spot.node) else null
		if icon != null and icon not in icons and _map.shown_at(spot.seen_from) > named_from:
			icons.append(icon)
	return icons


func _place(spot: Spot, view: MapView) -> void:
	if is_instance_valid(spot.figure):
		spot.place.x = _map.place_of(spot.figure.global_position).x
	var at: Vector2 = view.spot_of(spot.place)
	var near: float = view.nearness(at, view.fade)
	spot.show_at(at, near * _map.shown_at(spot.seen_from) if near > 0.0 else 0.0, view.icon_size)


func _add_the_gate(gate: Gate) -> void:
	var shut: Rect2 = gate.shut_rect()
	_add(gate, shut.get_center(), Vector2.ZERO, gate_shut, gate_open, gate.is_unlocked)
	# Only Easy has gate checkpoints: the star shows once he has passed that gate.
	var progress: GameProgress = get_node_or_null(PROGRESS_PATH) as GameProgress
	if progress == null or progress.difficulty != GameProgress.Difficulty.EASY:
		return
	var id: StringName = GateCheckpoint.id_of(gate, _map.get_level())
	_add(gate, shut.get_center() - Vector2(0.0, shut.size.y / 2.0 + STAR_LIFT), Vector2.ZERO, null, saved,
			func() -> bool: return progress.has_event(id))


func _add_the_statue(unlocker: GateUnlocker) -> void:
	_add(unlocker, unlocker.global_position, ABOVE_THE_FLOOR, statue, statue_lit, unlocker.is_activated)


func _add_the_save(save: SavePoint) -> void:
	if save.respawn != null:
		_add(save, save.respawn.global_position, ABOVE_THE_FLOOR, null, saved, save.is_reached)


func _add_the_tent(director: AsmodeusDirector) -> void:
	if director.home != null:
		_add(director.home, director.home.global_position, ABOVE_THE_FLOOR, tent)


func _add_the_friend(friend: TutorialDemon) -> void:
	_add(friend, friend.global_position, ABOVE_THE_FLOOR, velvet).figure = friend.get_figure()


func _add(node: Node2D, point: Vector2, to_the_open: Vector2, first: MapIcon, then: MapIcon = null,
		has_turned: Callable = Callable()) -> Spot:
	var spot: Spot = Spot.new()
	spot.node = node
	spot.place = _map.place_of(point)
	spot.seen_from = spot.place + to_the_open
	spot.has_turned = has_turned
	spot.first = _new_mark(first)
	spot.then = _new_mark(then)
	spot.advance(1.0)
	_spots.append(spot)
	return spot


func _new_mark(icon: MapIcon) -> MapMark:
	if icon == null:
		return null
	var mark: MapMark = MapMark.new()
	mark.icon = icon
	mark.hide()
	add_child(mark)
	return mark


class Spot:
	extends RefCounted

	var node: Node2D = null
	var figure: Node2D = null
	var place: Vector2 = Vector2.ZERO
	var seen_from: Vector2 = Vector2.ZERO
	var has_turned: Callable = Callable()
	var first: MapMark = null
	var then: MapMark = null
	var turn: float = 0.0


	func advance(share: float) -> void:
		turn = move_toward(turn, 1.0 if has_turned.is_valid() and has_turned.call() else 0.0, share)


	func get_icon() -> MapIcon:
		var mark: MapMark = then if turn > 0.0 else first
		return mark.icon if mark != null else null


	func show_at(at: Vector2, alpha: float, icon_size: float) -> void:
		_show(first, at, alpha * minf(2.0 - turn * 2.0, 1.0), icon_size)
		_show(then, at, alpha * minf(turn * 2.0, 1.0), icon_size)


	func _show(mark: MapMark, at: Vector2, alpha: float, icon_size: float) -> void:
		if mark == null:
			return
		mark.visible = alpha > 0.0
		if not mark.visible:
			return
		mark.modulate.a = alpha
		mark.icon_size = icon_size
		mark.position = at + Vector2.UP * mark.icon.lift * icon_size
