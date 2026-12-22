extends Node2D

const LevelMap := preload("res://scenes/screens/level_map/level_map.gd")
const MapView := preload("res://scenes/screens/level_map/map_view.gd")

@export_group("Look")
@export var color: Color = Color(1.0, 0.31, 0.25)
@export var edge_color: Color = Color.BLACK
@export_range(0.05, 0.5, 0.01) var dot_radius: float = 0.2
@export_range(0.0, 0.5, 0.01) var edge: float = 0.09
@export_range(0.0, 200.0, 1.0, "suffix:px") var rim_fade: float = 16.0
@export_range(0.0, 200.0, 1.0, "suffix:px") var big_rim_fade: float = 60.0
@export_group("Feel")
@export_range(0.0, 2.0, 0.01, "suffix:s") var screen_fade_time: float = 0.2

var _map: LevelMap = null
var _sightings: Array[Sighting] = []
var _dots: Array[Vector3] = []
var _icon_size: float = 1.0


func _physics_process(_delta: float) -> void:
	for sighting: Sighting in _sightings:
		sighting.look()


func _draw() -> void:
	for dot: Vector3 in _dots:
		_draw_a_dot(self, Vector2(dot.x, dot.y), _icon_size, dot.z)


func follow(map: LevelMap, nodes: Array[Node]) -> void:
	let_go()
	_map = map
	for node: Node in nodes:
		if node is SightReveal and node.get_parent() is Demon:
			_sightings.append(Sighting.new(node.get_parent() as Demon, node as SightReveal))


func let_go() -> void:
	_map = null
	_sightings.clear()
	_dots.clear()
	queue_redraw()


func show_in(view: MapView, delta: float) -> void:
	var had_dots: bool = not _dots.is_empty()
	_dots.clear()
	_icon_size = view.icon_size
	var rim: float = lerpf(rim_fade, big_rim_fade, view.growth)
	for sighting: Sighting in _sightings:
		var alpha: float = sighting.advance(delta / screen_fade_time if screen_fade_time > 0.0 else 1.0)
		if alpha <= 0.0:
			continue
		var at: Vector2 = view.spot_of(_map.place_of(sighting.point_at(_map.get_fraction())))
		alpha *= view.nearness(at, rim)
		if alpha > 0.0:
			_dots.append(Vector3(at.x, at.y, alpha))
	if had_dots or not _dots.is_empty():
		queue_redraw()


func get_dots() -> Array[Vector3]:
	return _dots


func has_any_in_sight() -> bool:
	return _sightings.any(func(sighting: Sighting) -> bool: return sighting.is_in_sight())


func draw_on(canvas: CanvasItem, icon_size: float) -> void:
	_draw_a_dot(canvas, Vector2.ZERO, icon_size, 1.0)


func _draw_a_dot(canvas: CanvasItem, at: Vector2, icon_size: float, alpha: float) -> void:
	canvas.draw_circle(at, (dot_radius + edge) * icon_size, Color(edge_color, alpha), true, -1.0, true)
	canvas.draw_circle(at, dot_radius * icon_size, Color(color, alpha), true, -1.0, true)


class Sighting:
	extends RefCounted

	var _demon: Demon = null
	var _reveal: SightReveal = null
	var _before: Vector2 = Vector2.ZERO
	var _now: Vector2 = Vector2.ZERO
	var _is_seen: bool = false
	var _is_on_screen: bool = false
	var _on_screen: float = 0.0


	func _init(demon: Demon, reveal: SightReveal) -> void:
		_demon = demon
		_reveal = reveal


	func look() -> void:
		if not is_instance_valid(_demon) or _reveal.get_opacity() <= 0.0:
			_is_seen = false
			_is_on_screen = false
			return
		var at: Vector2 = _demon.get_box_center()
		_before = _now if _is_seen else at
		_now = at
		_is_seen = true
		_is_on_screen = _demon.is_on_screen()


	func advance(share: float) -> float:
		_on_screen = move_toward(_on_screen, 1.0 if _is_on_screen else 0.0, share)
		return _on_screen * _reveal.get_opacity() if _is_seen and is_instance_valid(_reveal) else 0.0


	func is_in_sight() -> bool:
		return _is_seen and _is_on_screen


	func point_at(fraction: float) -> Vector2:
		return _before.lerp(_now, fraction)
