class_name MenuCrosses
extends Control

## The two crosses that mark the selected option of a menu, one on each side of its text.

const CROSS: Texture2D = preload("res://assets/sprites/menu/menu_cross.png")
## The group of the nodes whose buttons, their own and those inside them, never get the crosses.
const NO_CROSSES: StringName = &"menu_no_crosses"
## The group of the buttons the mouse selects only with a click, not by pointing at them.
const NO_HOVER_FOCUS: StringName = &"menu_no_hover_focus"
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const STICK_IN_USE: float = 0.5

## The menu whose options get the crosses; only controls inside it count.
@export var menu: Node
## How tall a cross is, as a share of the option's font size.
@export_range(0.2, 2.0, 0.05) var height_share: float = 0.75
## The gap, in px, between a cross and the text.
@export_range(0.0, 200.0, 1.0, "suffix:px") var gap: float = 28.0
@export_range(0.0, 1.0, 0.01, "suffix:s") var glide_time: float = 0.15
@export_exp_easing("positive_only") var glide_easing: float = 0.5
@export_range(0.0, 1.0, 0.01, "suffix:s") var fade_time: float = 0.15
## How closely the crosses follow their option while it moves: higher is tighter.
@export_range(1.0, 60.0, 0.5) var glide_sharpness: float = 22.0

@export_group("Breathing")
@export_range(0.0, 30.0, 0.5, "suffix:px") var breath_distance: float = 5.0
@export_range(0.2, 6.0, 0.1, "suffix:s") var breath_period: float = 1.8

var _left: TextureRect
var _right: TextureRect
## The control the crosses stood by on the last frame.
var _last: Control
## The control last asked about, and whether it is one of the menu's options.
var _checked: Control
var _checked_is_option: bool = false
var _pointer: InputEventMouse = null
var _breath_time: float = 0.0
var _still: bool = false
var _settings: GameSettings
var _glide: float = 1.0
var _fade: float = 1.0
var _left_from: Vector2
var _right_from: Vector2
var _size_from: Vector2
var _left_ghost: TextureRect
var _right_ghost: TextureRect
var _ghost_fade: float = 1.0
var _ghost_alpha: float = 0.0


func _ready() -> void:
	assert(menu != null, "MenuCrosses: assign the Menu whose options get the crosses.")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left = _make_cross(false)
	_right = _make_cross(true)
	_left_ghost = _make_cross(false)
	_right_ghost = _make_cross(true)
	get_tree().node_added.connect(_on_node_added)
	_hook_buttons(menu)
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	if _settings != null:
		_settings.option_changed.connect(_on_option_changed.unbind(2))
		_on_option_changed()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_pointer = event as InputEventMouse
	elif event is InputEventKey or event is InputEventJoypadButton:
		_pointer = null
	elif (event is InputEventJoypadMotion
			and absf((event as InputEventJoypadMotion).axis_value) >= STICK_IN_USE):
		_pointer = null


func _process(delta: float) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != _checked:
		_checked = focused
		_checked_is_option = _is_option(focused) and menu.is_ancestor_of(focused)
	if not _checked_is_option or not focused.is_visible_in_tree() or not _is_pointed_at(focused):
		_left.hide()
		_right.hide()
		_left_ghost.hide()
		_right_ghost.hide()
		_last = null
		return
	var font_size: int = focused.get_theme_font_size(&"font_size")
	var text_width: float = _text_width(focused, font_size)
	var cross_size: Vector2 = Vector2(CROSS.get_width(), CROSS.get_height()) \
			* (font_size * height_share / CROSS.get_height())
	var box: Rect2 = focused.get_global_rect()
	var middle: Vector2 = box.get_center()
	_breath_time = fmod(_breath_time + delta, breath_period)
	var side: float = text_width / 2.0 + gap + _drift()
	var left: Vector2 = Vector2(middle.x - side - cross_size.x, middle.y - cross_size.y / 2.0)
	var right: Vector2 = Vector2(middle.x + side, middle.y - cross_size.y / 2.0)
	var changed: bool = focused != _last
	if changed:
		_set_off(middle.y, left, cross_size)
	_last = focused
	_fade = _advance(_fade, fade_time, delta)
	_fade_ghosts(delta)
	if _glide < 1.0:
		_glide = _advance(_glide, glide_time, delta)
		var share: float = ease(_glide, glide_easing)
		var size_now: Vector2 = _size_from.lerp(cross_size, share)
		_place(_left, _left_from.lerp(left, share), size_now)
		_place(_right, _right_from.lerp(right, share), size_now)
		return
	var weight: float = 1.0 if changed else 1.0 - exp(-glide_sharpness * delta)
	_place(_left, _left.global_position.lerp(left, weight), cross_size)
	_place(_right, _right.global_position.lerp(right, weight), cross_size)


func _set_off(row: float, left: Vector2, cross_size: Vector2) -> void:
	_glide = 1.0
	if not _left.visible:
		_fade = 0.0
	elif _still:
		return
	elif absf(_left.get_global_rect().get_center().y - row) < cross_size.y / 2.0:
		var back_where_they_fade: bool = _left_ghost.visible \
				and _left_ghost.global_position.distance_to(left) < cross_size.x / 2.0
		var fading_alpha: float = _ghost_alpha * (1.0 - _ghost_fade)
		_leave_ghost(_left_ghost, _left)
		_leave_ghost(_right_ghost, _right)
		_ghost_alpha = _fade
		_ghost_fade = 0.0
		_fade = fading_alpha if back_where_they_fade else 0.0
	else:
		_left_from = _left.global_position
		_right_from = _right.global_position
		_size_from = _left.size
		_glide = 0.0


func _leave_ghost(ghost: TextureRect, cross: TextureRect) -> void:
	ghost.size = cross.size
	ghost.global_position = cross.global_position
	ghost.show()


func _fade_ghosts(delta: float) -> void:
	if not _left_ghost.visible:
		return
	_ghost_fade = _advance(_ghost_fade, fade_time, delta)
	_dim_ghost(_left_ghost)
	_dim_ghost(_right_ghost)


func _dim_ghost(ghost: TextureRect) -> void:
	ghost.self_modulate.a = _ghost_alpha * (1.0 - _ghost_fade)
	ghost.visible = _ghost_fade < 1.0


static func _advance(progress: float, duration: float, delta: float) -> float:
	return 1.0 if duration <= 0.0 else minf(progress + delta / duration, 1.0)


## The width of what the option shows: its text for a button.
func _text_width(control: Control, font_size: int) -> float:
	var button: Button = control as Button
	if button == null or button.text.is_empty():
		return control.size.x
	var font: Font = control.get_theme_font(&"font")
	return font.get_multiline_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _drift() -> float:
	if _still:
		return 0.0
	return breath_distance * (0.5 - 0.5 * cos(TAU * _breath_time / breath_period))


func _on_option_changed() -> void:
	_still = _settings.is_reduce_motion_on()


func _is_pointed_at(option: Control) -> bool:
	if _pointer == null:
		return true
	var local: InputEventMouse = option.make_input_local(_pointer) as InputEventMouse
	return Rect2(Vector2.ZERO, option.size).has_point(local.position)


func _place(cross: TextureRect, at: Vector2, cross_size: Vector2) -> void:
	cross.size = cross_size
	cross.global_position = at
	cross.self_modulate.a = _fade
	cross.show()


## A cross as the menus draw it, mirrored for the right one: it takes no mouse.
static func new_cross(mirrored: bool) -> TextureRect:
	var cross: TextureRect = TextureRect.new()
	cross.texture = CROSS
	cross.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cross.flip_h = mirrored
	cross.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cross.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.top_level = true
	cross.hide()
	return cross


func _make_cross(mirrored: bool) -> TextureRect:
	var cross: TextureRect = new_cross(mirrored)
	add_child(cross)
	return cross


## Every button under node, the internal ones included (a dialog's OK and Cancel).
func _hook_buttons(node: Node) -> void:
	for child: Node in node.get_children(true):
		if child is BaseButton:
			_take_focus_on_hover(child as BaseButton)
		_hook_buttons(child)


## Buttons added later, as the level list's, take the focus on hover too.
func _on_node_added(node: Node) -> void:
	if node is BaseButton and menu.is_ancestor_of(node):
		_take_focus_on_hover(node as BaseButton)


func _take_focus_on_hover(button: BaseButton) -> void:
	if not button.mouse_entered.is_connected(_on_button_hovered.bind(button)):
		button.mouse_entered.connect(_on_button_hovered.bind(button))


func _on_button_hovered(button: BaseButton) -> void:
	if (button.focus_mode != Control.FOCUS_NONE and button.is_visible_in_tree()
			and not _takes_focus_only_by_click(button)):
		button.grab_focus()


## Whether button, or a node over it up to the menu, is in NO_HOVER_FOCUS.
func _takes_focus_only_by_click(button: BaseButton) -> bool:
	var node: Node = button
	while node != null:
		if node.is_in_group(NO_HOVER_FOCUS):
			return true
		if node == menu:
			return false
		node = node.get_parent()
	return false


## Whether control is one of the menu's options: a plain button, not a switch, a box or a list.
func _is_option(control: Control) -> bool:
	if not (control is Button and not control is CheckButton and not control is CheckBox
			and not control is OptionButton):
		return false
	var node: Node = control
	while node != null:
		if node.is_in_group(NO_CROSSES):
			return false
		if node == menu:
			return true
		node = node.get_parent()
	return true
