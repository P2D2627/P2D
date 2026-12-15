extends CanvasLayer

const LevelMap := preload("res://scenes/screens/level_map/level_map.gd")
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const HUD_GROUP: StringName = &"hidden_during_dialogue"

@export var level_map: LevelMap

var _hud: SoulHud = null
var _phase: float = 0.0
var _material: ShaderMaterial = null

@onready var _disc: Control = %Disc
@onready var _cave: ColorRect = %Cave
@onready var _man: Control = %Man
@onready var _settings: GameSettings = get_node_or_null(SETTINGS_PATH) as GameSettings


func _ready() -> void:
	_material = _cave.material as ShaderMaterial
	_material.set_shader_parameter(&"rect_size", _cave.size)
	if level_map == null:
		push_warning("Minimap: no Level Map, so it draws no caves; Main's scene gives it one.")
		set_process(false)
		return
	_disc.hide()
	level_map.opened.connect(_on_map_opened)
	level_map.closed.connect(_on_map_closed)
	if level_map.is_open():
		_on_map_opened()


func _process(delta: float) -> void:
	if not _disc.visible or not level_map.is_open():
		return
	var opacity: float = get_opacity()
	_cave.visible = opacity > 0.0
	_man.modulate.a = opacity
	_material.set_shader_parameter(&"opacity", opacity)
	_material.set_shader_parameter(&"place", level_map.man_place())
	if not _holds_still():
		_phase += delta
		_material.set_shader_parameter(&"phase", _phase)


func is_shown() -> bool:
	return visible and _disc.visible and get_opacity() > 0.0


func get_opacity() -> float:
	return _hud.get_opacity() if is_instance_valid(_hud) else 1.0


func _on_map_opened() -> void:
	_hud = _find_the_hud(level_map.get_level())
	_material.set_shader_parameter(&"cells", level_map.get_painted().texture)
	_disc.show()
	_process(0.0)


func _on_map_closed() -> void:
	_hud = null
	_disc.hide()


func _find_the_hud(level: Level) -> SoulHud:
	for node: Node in get_tree().get_nodes_in_group(HUD_GROUP):
		if node is SoulHud and level.is_ancestor_of(node):
			return node as SoulHud
	return null


func _holds_still() -> bool:
	return _settings != null and (_settings.is_reduce_motion_on() or not _settings.is_background_motion_on())
