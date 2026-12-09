extends VBoxContainer

signal closed
signal tab_changed

const CreditsText = preload("res://scenes/screens/credits/credits_text.gd")
const CreditsData = preload("res://scenes/screens/credits/credits_data.gd")
const CreditEntry = preload("res://scenes/screens/credits/credit_entry.gd")
const MOVED_ELSEWHERE_PX: float = 1.0
const TAB: StringName = &"OptionsTab"
const SELECTED_TAB: StringName = &"OptionsTabSelected"
const TAB_STYLES: Array[StringName] = [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]
const NAME_LOOK: StringName = &"OptionsLabel"
const DETAIL_LOOK: StringName = &"OptionsDescription"
const SECTION_LOOK: StringName = &"OptionsSection"
const SCROLL_BAR_LOOK: StringName = &"CreditsScrollBar"
const PREVIOUS_TAB_ACTION: StringName = &"menu_previous_tab"
const NEXT_TAB_ACTION: StringName = &"menu_next_tab"

@export var data: CreditsData
@export var align_with: Control
@export var tab_underline_shown: bool = false:
	set(shown):
		tab_underline_shown = shown
		if is_node_ready():
			_style_the_tabs()

@export_group("Layout")
@export_range(120.0, 800.0, 10.0, "suffix:px") var title_width: float = 380.0
@export_range(0, 24, 1, "suffix:px") var detail_gap: int = 0

@export_group("Scrolling")
@export_range(50.0, 2000.0, 10.0, "suffix:px/s") var scroll_start_speed: float = 300.0
@export_range(500.0, 20000.0, 100.0, "suffix:px/s") var scroll_max_speed: float = 5000.0
@export_range(0.1, 5.0, 0.1, "suffix:s") var scroll_ramp_time: float = 2.0

var _held_time: float = 0.0
var _position: float = 0.0
var _licenses_built: bool = false
var _selected: int = 0
var _held_step: int = 0
var _tabs: Array[Button] = []
var _pages: Array[Control] = []
var _bars: Array[ScrollBar] = []

@onready var _team_list: Container = %TeamList
@onready var _third_party_grid: GridContainer = %ThirdPartyGrid
@onready var _licenses_text: RichTextLabel = %LicensesText
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	var team_tab: Button = %TeamTab as Button
	var third_party_tab: Button = %ThirdPartyTab as Button
	team_tab.text = CreditsText.TEAM_HEADING
	third_party_tab.text = CreditsText.THIRD_PARTY_HEADING
	_tabs = [team_tab, third_party_tab, %LicensesTab as Button]
	_pages = [%TeamPage as Control, %ThirdPartyPage as Control, _licenses_text]
	_bars = [(%TeamPage as ScrollContainer).get_v_scroll_bar(),
			(%ThirdPartyPage as ScrollContainer).get_v_scroll_bar(), _licenses_text.get_v_scroll_bar()]
	for index: int in _tabs.size():
		_tabs[index].gui_input.connect(_on_tab_input.bind(index))
	_style_the_tabs()
	for bar: ScrollBar in _bars:
		bar.theme_type_variation = SCROLL_BAR_LOOK
	_back_button.pressed.connect(_go_back)
	if data != null:
		_fill_team()
		_fill_third_party()
	if get_parent() == get_tree().root:
		open.call_deferred()


func _process(delta: float) -> void:
	var direction: float = Input.get_axis(&"ui_up", &"ui_down")
	if not is_visible_in_tree() or not has_focus() or is_zero_approx(direction):
		_held_time = 0.0
		return
	var bar: ScrollBar = _bars[_selected]
	if absf(bar.value - _position) >= MOVED_ELSEWHERE_PX:
		_position = bar.value
	_held_time += delta
	var ramp: float = clampf(_held_time / scroll_ramp_time, 0.0, 1.0)
	var speed: float = lerpf(scroll_start_speed, scroll_max_speed, ramp * ramp)
	_position = clampf(_position + direction * speed * delta, bar.min_value,
			maxf(bar.max_value - bar.page, bar.min_value))
	bar.value = _position


func _gui_input(event: InputEvent) -> void:
	var bar: ScrollBar = _bars[_selected]
	var step: int = _tab_step_of(event)
	if step != 0:
		if step != _held_step:
			_step_tab(step)
		_held_step = step
	elif (event.is_action_released(&"ui_left") or event.is_action_released(&"ui_right")
			or event.is_action_released(PREVIOUS_TAB_ACTION) or event.is_action_released(NEXT_TAB_ACTION)):
		_held_step = 0
	elif event.is_action_pressed(&"ui_page_down", true):
		bar.value += bar.page
	elif event.is_action_pressed(&"ui_page_up", true):
		bar.value -= bar.page
	elif event.is_action_pressed(&"ui_home"):
		bar.value = bar.min_value
	elif event.is_action_pressed(&"ui_end"):
		bar.value = bar.max_value
	elif not (event.is_action(&"ui_up") or event.is_action(&"ui_down") or event.is_action(&"ui_left")
			or event.is_action(&"ui_right") or event.is_action(PREVIOUS_TAB_ACTION)
			or event.is_action(NEXT_TAB_ACTION)):
		return
	accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		_back_button.pressed.emit()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_held_step = 0


func open() -> void:
	if align_with != null:
		custom_minimum_size = align_with.get_combined_minimum_size()
	for bar: ScrollBar in _bars:
		bar.value = bar.min_value
	_held_step = 0
	_select(0)
	show()
	grab_focus()


func _select(index: int) -> void:
	_selected = index
	for other: int in _tabs.size():
		_tabs[other].theme_type_variation = SELECTED_TAB if other == index else TAB
		_pages[other].visible = other == index
	if _pages[index] == _licenses_text and not _licenses_built and data != null:
		_fill_licenses()
	_held_time = 0.0
	_position = _bars[index].value


func _style_the_tabs() -> void:
	var plain: StyleBox = get_theme_stylebox(&"normal", TAB)
	for tab: Button in _tabs:
		for style: StringName in TAB_STYLES:
			if tab_underline_shown:
				tab.remove_theme_stylebox_override(style)
			else:
				tab.add_theme_stylebox_override(style, plain)


func _tab_step_of(event: InputEvent) -> int:
	if event.is_action_pressed(&"ui_left") or event.is_action_pressed(PREVIOUS_TAB_ACTION):
		return -1
	if event.is_action_pressed(&"ui_right") or event.is_action_pressed(NEXT_TAB_ACTION):
		return 1
	return 0


func _step_tab(steps: int) -> void:
	_select(posmod(_selected + steps, _tabs.size()))
	tab_changed.emit()


func _on_tab_input(event: InputEvent, index: int) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT
			and index != _selected):
		_select(index)
		tab_changed.emit()


func _fill_team() -> void:
	for member: String in data.team:
		var name_label: Label = _label(member, NAME_LOOK)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_team_list.add_child(name_label)


func _fill_third_party() -> void:
	var sections: Dictionary[String, Array] = {}
	for entry: CreditEntry in data.third_party:
		if not sections.has(entry.section):
			sections[entry.section] = []
		sections[entry.section].append(entry)
	for section: String in sections:
		_third_party_grid.add_child(_label(section, SECTION_LOOK))
		_third_party_grid.add_child(Control.new())
		for entry: CreditEntry in sections[section]:
			var title: Label = _label(entry.title, NAME_LOOK)
			title.custom_minimum_size.x = title_width
			title.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			_third_party_grid.add_child(title)
			var details: VBoxContainer = VBoxContainer.new()
			details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			details.add_theme_constant_override(&"separation", detail_gap)
			for line: String in [CreditsText.AUTHOR_LINE % entry.author, entry.license, entry.source]:
				details.add_child(_label(line, DETAIL_LOOK))
			_third_party_grid.add_child(details)


func _fill_licenses() -> void:
	var heading_color: Color = get_theme_color(&"font_color", SECTION_LOOK)
	var heading_size: int = get_theme_font_size(&"font_size", SECTION_LOOK)
	var sections: Array[PackedStringArray] = CreditsText.license_sections(data, true)
	_licenses_text.clear()
	for index: int in sections.size():
		if index > 0:
			_licenses_text.add_text(CreditsText.SECTION_GAP)
		_licenses_text.push_color(heading_color)
		_licenses_text.push_font_size(heading_size)
		_licenses_text.add_text(sections[index][0])
		_licenses_text.pop()
		_licenses_text.pop()
		_licenses_text.add_text(CreditsText.ENTRY_GAP + sections[index][1])
	_licenses_built = true


func _label(text: String, look: StringName) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.theme_type_variation = look
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _go_back() -> void:
	hide()
	closed.emit()
