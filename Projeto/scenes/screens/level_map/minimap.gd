extends CanvasLayer

const LevelMap := preload("res://scenes/screens/level_map/level_map.gd")
const MapEnemies := preload("res://scenes/screens/level_map/map_enemies.gd")
const MapMan := preload("res://scenes/screens/level_map/map_man.gd")
const MapMarks := preload("res://scenes/screens/level_map/map_marks.gd")
const MapView := preload("res://scenes/screens/level_map/map_view.gd")
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const HUD_GROUP: StringName = &"hidden_during_dialogue"
const LOOK: Array[StringName] = [&"cell_size", &"line_width", &"fill_alpha", &"radius", &"radius_fade", &"blur",
		&"blur_level", &"brightness", &"veil", &"clear_until", &"clear_from", &"smoke", &"hollow", &"ragged",
		&"curl_size"]
const BLUR_UNTIL: StringName = &"blur_until"
const BLUR_FROM: StringName = &"blur_from"
const RAGGED_REACH: float = 1.05

@export var level_map: LevelMap
@export_range(0.1, 5.0, 0.1, "suffix:s") var arrive_time: float = 1.2
@export_group("Smoke")
@export_range(0.0, 2.0, 0.01, "suffix:curls/s") var smoke_speed: float = 0.6
@export_range(0.0, 5.0, 0.05, "suffix:curls") var opening_swirl: float = 0.8
@export_group("Big map")
@export var big_look: ShaderMaterial
@export_range(6.0, 80.0, 0.5, "suffix:px") var big_icon_size: float = 34.0
@export_range(1.0, 2000.0, 1.0, "suffix:px") var big_blur_fade: float = 500.0
@export_range(0.0, 2.0, 0.01, "suffix:curls/s") var big_smoke_speed: float = 0.4
@export_range(0, 9) var big_layer: int = 8

var _hud: SoulHud = null
var _phase: float = 0.0
var _swirl: float = 0.0
var _material: ShaderMaterial = null
var _view: MapView = MapView.new()
var _small: Dictionary[StringName, float] = {}
var _small_icon_size: float = 0.0
var _small_layer: int = 0
var _small_mode: ProcessMode = Node.PROCESS_MODE_PAUSABLE
var _middle: Vector2 = Vector2.ZERO
var _pan: Vector2 = Vector2.ZERO
var _growth: float = 0.0
var _drawn_growth: float = 0.0
var _clarity: float = 1.0
var _withheld: bool = false
var _arrival: float = 1.0

@onready var _disc: Control = %Disc
@onready var _cave: ColorRect = %Cave
@onready var _marks: MapMarks = %Marks
@onready var _enemies: MapEnemies = %Enemies
@onready var _man: MapMan = %Man
@onready var _settings: GameSettings = get_node_or_null(SETTINGS_PATH) as GameSettings


func _ready() -> void:
	_material = _cave.material as ShaderMaterial
	if level_map == null:
		push_warning("Minimap: no Level Map, so it draws no caves; Main's scene gives it one.")
		set_process(false)
		return
	_disc.hide()
	_view.cell_size = _material.get_shader_parameter(&"cell_size")
	_view.radius = _material.get_shader_parameter(&"radius")
	_view.fade = _material.get_shader_parameter(&"radius_fade")
	_view.icon_size = _man.icon_size
	_small_icon_size = _man.icon_size
	_small_layer = layer
	_small_mode = process_mode
	_put_the_middle_at(_disc.size / 2.0)
	level_map.opened.connect(_on_map_opened)
	level_map.closed.connect(_on_map_closed)
	if level_map.is_open():
		_on_map_opened()


func _process(delta: float) -> void:
	if not _disc.visible or not level_map.is_open():
		return
	if not _withheld and _arrival < 1.0:
		_arrive(delta)
	if _growth > 0.0 or _drawn_growth > 0.0:
		_grow_the_look()
	var man: Vector2 = level_map.man_place()
	_view.centre = man + _pan
	_show_at(lerpf(get_opacity(), 1.0, _growth) * _clarity, _view.spot_of(man))
	_material.set_shader_parameter(&"place", _view.centre)
	_marks.show_in(_view, delta)
	_enemies.show_in(_view, delta)
	if not _holds_still():
		_phase += delta * lerpf(smoke_speed, big_smoke_speed, _growth) + _swirl
		_material.set_shader_parameter(&"phase", _phase)
	_swirl = 0.0


func is_shown() -> bool:
	return visible and _disc.visible and get_opacity() > 0.0


func get_opacity() -> float:
	var hud_opacity: float = _hud.get_opacity() if is_instance_valid(_hud) else 1.0
	return hud_opacity * MapView.smootherstep(_arrival)


func withhold() -> void:
	_withheld = true
	_arrival = 0.0


func hand_over() -> void:
	_withheld = false


func hold_over_the_game() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = big_layer


func give_back() -> void:
	process_mode = _small_mode
	layer = _small_layer
	grow_to(0.0, Vector2.ZERO)
	_process(0.0)


func grow_to(growth: float, pan: Vector2, clarity: float = 1.0) -> void:
	_swirl += absf(growth - _growth) * opening_swirl
	_growth = growth
	_pan = pan
	_clarity = clarity


func get_view() -> MapView:
	return _view


func get_marks() -> MapMarks:
	return _marks


func get_enemies() -> MapEnemies:
	return _enemies


func _arrive(delta: float) -> void:
	var before: float = _arrival
	_arrival = move_toward(_arrival, 1.0, delta / arrive_time)
	_swirl += (_arrival - before) * opening_swirl


func _show_at(opacity: float, man_spot: Vector2) -> void:
	_cave.visible = opacity > 0.0
	_material.set_shader_parameter(&"opacity", opacity)
	_marks.modulate.a = opacity
	_enemies.modulate.a = opacity
	_man.modulate.a = opacity * _view.nearness(man_spot, _view.fade)
	_man.moved_by = _middle - _disc.size / 2.0 + man_spot


func _grow_the_look() -> void:
	if _drawn_growth == 0.0:
		_remember_the_small_look()
	_drawn_growth = _growth
	var screen: Vector2 = _disc.get_viewport_rect().size
	var big_ragged: float = float(big_look.get_shader_parameter(&"ragged")) * RAGGED_REACH
	var big_blur_until: float = screen.length() / 2.0 + big_ragged
	for part: StringName in LOOK:
		_tell(part, lerpf(_small[part], big_look.get_shader_parameter(part), _growth))
	_tell(BLUR_UNTIL, lerpf(_small[BLUR_UNTIL], big_blur_until, _growth))
	_tell(BLUR_FROM, lerpf(_small[BLUR_FROM], big_blur_until + big_blur_fade, _growth))
	_view.growth = _growth
	_view.cell_size = _material.get_shader_parameter(&"cell_size")
	_view.radius = _material.get_shader_parameter(&"radius")
	_view.fade = _material.get_shader_parameter(&"radius_fade")
	_view.icon_size = lerpf(_small_icon_size, big_icon_size, _growth)
	_man.icon_size = _view.icon_size
	var big_side: float = 2.0 * (big_blur_until + big_blur_fade + big_ragged)
	_cave.size = Vector2.ONE * ceilf(lerpf(_disc.size.x, big_side, _growth))
	_put_the_middle_at((_disc.size / 2.0).lerp(screen / 2.0 - _disc.position, _growth))


func _put_the_middle_at(middle: Vector2) -> void:
	_middle = middle
	_marks.position = middle
	_enemies.position = middle
	_cave.position = (middle - _cave.size / 2.0).floor()
	_material.set_shader_parameter(&"rect_size", _cave.size)
	_material.set_shader_parameter(&"shift", middle - _cave.position - _cave.size / 2.0)


func _remember_the_small_look() -> void:
	for part: StringName in LOOK + [BLUR_UNTIL, BLUR_FROM]:
		_small[part] = _material.get_shader_parameter(part)


func _tell(part: StringName, value: float) -> void:
	_material.set_shader_parameter(part, value)


func _on_map_opened() -> void:
	_hud = _find_the_hud(level_map.get_level())
	_material.set_shader_parameter(&"cells", level_map.get_painted().texture)
	var nodes: Array[Node] = level_map.get_level().find_children("*", "", true, false)
	_marks.follow(level_map, nodes)
	_enemies.follow(level_map, nodes)
	_disc.show()
	_process(0.0)


func _on_map_closed() -> void:
	_hud = null
	_marks.let_go()
	_enemies.let_go()
	_disc.hide()
	_withheld = false
	_arrival = 1.0


func _find_the_hud(level: Level) -> SoulHud:
	for node: Node in get_tree().get_nodes_in_group(HUD_GROUP):
		if node is SoulHud and level.is_ancestor_of(node):
			return node as SoulHud
	return null


func _holds_still() -> bool:
	return _settings != null and (_settings.is_reduce_motion_on() or not _settings.is_background_motion_on())
