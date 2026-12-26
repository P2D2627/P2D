class_name OptionsMenu
extends VBoxContainer

## The options screen, the same in the main menu and in the pause.

signal closed
signal resume_requested

## Where the autoload Settings is in the tree.
const SETTINGS_PATH: NodePath = ^"/root/Settings"
## The name shown for each bus; a bus missing here shows its own name.
const BUS_TITLES: Dictionary[StringName, String] = {
	&"Master": "Master",
	&"Music": "Music",
	&"SFX": "Effects",
	&"Ambience": "Ambience",
	&"UI": "Interface",
}
## How much one press of the left or right arrow moves a volume.
const VOLUME_STEP: float = 0.01
## The width of a volume slider, in px: the longest title.
const SLIDER_WIDTH: float = 400.0
const HoldRepeat = preload("res://scenes/screens/hold_repeat.gd")
const HOLD_SWEEP_STEPS: int = roundi(1.0 / VOLUME_STEP)
const SECTION_LOOK: StringName = &"OptionsSection"
const VOLUME_HEADING: String = "VOLUME"
const SOUND_HEADING: String = "SOUND"
const WINDOW_HEADING: String = "WINDOW"
const FRAMES_HEADING: String = "FRAMES"
const PICTURE_HEADING: String = "PICTURE"
const PLAYING_HEADING: String = "PLAYING"
const VIBRATION_HEADING: String = "VIBRATION"
const MOTION_HEADING: String = "MOTION"
const SCREEN_HEADING: String = "SCREEN"
const HELP_HEADING: String = "HELP"
## The theme's look for the rows' text: smaller than the menu's, so every row fits a 1080 px screen.
const ROW_TEXT: StringName = &"OptionsLabel"
const ROW_TITLE: StringName = &"OptionsRowTitle"
## What the frame rate list shows for no cap, for the display's rate with its frames a second.
const NO_CAP_TEXT: String = "No limit"
const DISPLAY_RATE_TEXT: String = "Display rate (%d FPS)"
const FPS_CAP_TEXT: String = "%s FPS"
## What the display mode list shows for each mode, in the order of GameSettings.WINDOW_MODES.
const WINDOW_MODE_TITLES: Dictionary[StringName, String] = {
	GameSettings.WINDOW_EXCLUSIVE: "Fullscreen",
	GameSettings.WINDOW_BORDERLESS: "Borderless",
	GameSettings.WINDOW_WINDOWED: "Windowed",
}
## How a window size reads in its list.
const WINDOW_SIZE_TEXT: String = "%d × %d"
## What the question says, with the seconds left before it goes back.
const KEEP_TEXT: String = "Keep these display settings?\nGoing back in %d s."
## What a switch's value says.
const ON_TEXT: String = "On"
const OFF_TEXT: String = "Off"
## How a switch shows its word: between arrows, as a choice left or right switches.
const SWITCH_TEXT: String = "‹ %s ›"
## Every picture a CheckButton draws its toggle with, all hidden: the On or Off beside it says it.
const SWITCH_ICONS: Array[StringName] = [&"checked", &"unchecked", &"checked_disabled",
		&"unchecked_disabled", &"checked_mirrored", &"unchecked_mirrored",
		&"checked_disabled_mirrored", &"unchecked_disabled_mirrored"]
const Calibration = preload("res://scenes/screens/brightness_calibration.gd")
const BRIGHTNESS_TITLE: String = "Brightness"
const BRIGHTNESS_STEP: float = 0.01
const BRIGHTNESS_DESCRIPTION: String = ("How much the dark of the levels lets through. Raise it until the "
		+ "left cross is barely seen; the right one should stay hidden.")
const TEXT_SIZE_TITLE: String = "Text size"
const TEXT_SIZE_STEP: float = 1.0
const TEXT_SIZE_DESCRIPTION: String = ("How big the texts read while playing are: the lines, the answers and "
		+ "the prompts. The menus keep their size.")
const SCREEN_SHAKE_TITLE: String = "Screen shake"
## How much one press of the left or right arrow moves the screen shake.
const SCREEN_SHAKE_STEP: float = 0.01
const FLASHES_TITLE: String = "Flashes"
## How much one press of the left or right arrow moves the flashes.
const FLASHES_STEP: float = 0.01
const MOTION_BLUR_TITLE: String = "Motion blur"
const REDUCE_MOTION_TITLE: String = "Reduce motion"
const CINEMATIC_BARS_TITLE: String = "Cinematic bars"
const BACKGROUND_MOTION_TITLE: String = "Background motion"
const FEWER_PARTICLES_TITLE: String = "Fewer particles"
const MONO_TITLE: String = "Mono"
const BACKGROUND_SOUND_TITLE: String = "Sound in background"
const PAUSE_UNFOCUSED_TITLE: String = "Pause when unfocused"
const VIBRATION_TITLE: String = "Vibration"
## How much one press of the left or right arrow moves the vibration.
const VIBRATION_STEP: float = 0.01
const CONSTANT_VIBRATION_TITLE: String = "Constant vibration"
const HOLD_TO_ESCAPE_TITLE: String = "Hold to escape"
## The crucifix's row says Hold or Toggle, as a switch says On or Off.
const CRUCIFIX_TITLE: String = "Crucifix"
const HOLD_TEXT: String = "Hold"
const TOGGLE_TEXT: String = "Toggle"
const SHOW_HIDDEN_TITLE: String = "Show hidden dangers"
const DISPLAY_EFFECTS: PackedStringArray = ["motion_blur", "reduced_particles"]
const ACCESSIBILITY_EFFECTS: PackedStringArray = ["screen_shake", "flashes", "reduce_motion",
		"background_motion", "cinematic_bars"]
## The game's pulses: the Vibration slider plays a hit's, the blow the player feels most often.
const RUMBLE_STATS: RumbleStats = preload("res://scenes/others/feedback/rumble_stats.tres")
## How many lines the description keeps room for, so the screen never moves as the text changes.
const DESCRIPTION_LINES: int = 2
## The theme's looks for a tab and for the selected one.
const TAB: StringName = &"OptionsTab"
const SELECTED_TAB: StringName = &"OptionsTabSelected"
## The looks of a tab the selected one's underline is drawn in, and the focus's thicker one.
const TAB_STYLES: Array[StringName] = [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]
## The pad's shoulder buttons step through the tabs, L1 back and R1 on.
const PREVIOUS_TAB_ACTION: StringName = &"menu_previous_tab"
const NEXT_TAB_ACTION: StringName = &"menu_next_tab"
## What the tab's Reset and the question's answer for the tab say, with the tab's name.
const RESET_TAB_TEXT: String = "RESET %s"
const RESET_ALL_TEXT: String = "RESET ALL"
## R on the keyboard and Y on the controller ask to reset, from anywhere on the screen.
const RESET_ACTION: StringName = &"menu_reset"
const APPLY_ACTION: StringName = &"menu_apply"
const PAUSE_ACTION: StringName = &"pause"
const DISCARD_TEXT: String = "DISCARD"
const DISCARD_ANSWER: StringName = &"discard"
## The actions that move the focus or act on what holds it: after the mouse left the band nowhere.
const FOCUS_ACTIONS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right",
		&"ui_accept", &"ui_focus_next", &"ui_focus_prev"]
## What the question's RESET ALL answers with (custom_action).
const RESET_ALL_ANSWER: StringName = &"reset_all"
## What the question before a reset asks, with the tab's name.
const RESET_QUESTION: String = "Reset the %s tab, or every tab, to its defaults?"
const CUSTOM_CONTROLS_EITHER: String = "\nEither one resets your custom controls too."
const CUSTOM_CONTROLS_WITH_ALL: String = "\nRESET ALL resets your custom controls too."
const REPLACE_CUSTOM_TEXT: String = ("Replace your custom controls with a copy of %s?\n"
		+ "To change your own instead, pick Custom in Profile.")
## What each volume does, by bus; a bus missing here shows no line.
const BUS_DESCRIPTIONS: Dictionary[StringName, String] = {
	&"Master": "The volume of the whole game.",
	&"Music": "The volume of the music.",
	&"SFX": "The volume of the game's sound effects.",
	&"Ambience": "The volume of each place's background sound.",
	&"UI": "The volume of the menus' sounds.",
}
const WINDOW_MODE_DESCRIPTION: String = ("Fullscreen is the smoothest. Borderless switches away "
		+ "faster. Windowed plays in a window.")
const WINDOW_SIZE_DESCRIPTION: String = "The window's size. Only sizes that fit your screen are listed."
const WINDOW_SIZE_IN_FULLSCREEN_DESCRIPTION: String = ("The window's size. Choose Windowed above "
		+ "to change it.")
const VSYNC_DESCRIPTION: String = "Draws each frame in step with the screen, so the picture never tears."
const FPS_CAP_DESCRIPTION: String = "The most frames drawn each second. The game keeps its pace."
const SCREEN_SHAKE_DESCRIPTION: String = "How strong the screen shake is. 0% turns it off."
const FLASHES_DESCRIPTION: String = ("How bright the lightning and the flash on death are. 0% "
		+ "turns them off.")
const MOTION_BLUR_DESCRIPTION: String = "Blurs the camera's fast moves in the cutscenes."
const REDUCE_MOTION_DESCRIPTION: String = ("The camera cuts, never travels, and holds in talks. "
		+ "The smoke behind the answers, the menus' crosses, the tutorial hints and the lines keep still.")
const CINEMATIC_BARS_DESCRIPTION: String = "Black bars above and below the screen in conversations."
const BACKGROUND_MOTION_DESCRIPTION: String = ("Embers, dust, smoke and the menus' figure move on "
		+ "their own. Off stills or hides them.")
const FEWER_PARTICLES_DESCRIPTION: String = "Halves the dust and the embers in the levels."
const MONO_DESCRIPTION: String = "Plays every sound alike in both ears."
const BACKGROUND_SOUND_DESCRIPTION: String = "Keeps the sound on when you switch to another window."
const PAUSE_UNFOCUSED_DESCRIPTION: String = "Pauses the game when you switch to another window."
const VIBRATION_DESCRIPTION: String = "How strong the controller's vibration is. 0% turns it off."
const CONSTANT_VIBRATION_DESCRIPTION: String = ("The controller also vibrates while a state lasts, "
		+ "such as a grab or the crucifix held up.")
const HOLD_TO_ESCAPE_DESCRIPTION: String = ("Hold Jump to break free of a grab, instead of pressing "
		+ "it again and again.")
const CRUCIFIX_DESCRIPTION: String = ("Hold keeps the crucifix up while you hold its button. Toggle "
		+ "raises it with a press and lowers it with the next.")
const SHOW_HIDDEN_DESCRIPTION: String = "Demons and spikes show even out of sight."

@export_group("Row highlight")
## How far the band reaches past its row, each way, across (x) and up and down (y), in px: across.
@export var highlight_margin: Vector2 = Vector2(44.0, 8.0)
## How far above and below its row the mouse still picks it, in px.
@export_range(0.0, 40.0, 1.0, "suffix:px") var pointer_reach: float = 10.0
## How far the mouse must travel, in px, to take the band from the keys or the controller.
@export_range(0.0, 64.0, 1.0, "suffix:px") var pointer_wake: float = 8.0
## How tall each of the two crosses beside the selected row is, in px.
@export_range(8.0, 64.0, 1.0, "suffix:px") var cross_height: float = 24.0
## The gap between each cross and its row, in px.
@export_range(0.0, 64.0, 1.0, "suffix:px") var cross_gap: float = 8.0
@export var crosses_shown: bool = false:
	set(shown):
		crosses_shown = shown
		if is_node_ready() and not shown:
			_left_cross.hide()
			_right_cross.hide()
## The thin bone line along the band's foot, under a row or a button.
@export var band_line_shown: bool = false
## The selected tab's white underline, thicker on the tab with the focus.
@export var tab_underline_shown: bool = false:
	set(shown):
		tab_underline_shown = shown
		if is_node_ready():
			_style_the_tabs()

@export_group("Rows")
@export var motion_blur_shown: bool = false:
	set(shown):
		motion_blur_shown = shown
		if is_node_ready():
			_show_motion_blur_row()

@export_group("Keep display")
## How long the question waits for a key before it brings back the mode or size kept before.
@export_range(3, 30, 1, "suffix:s") var keep_seconds: int = 10

@export_group("Slider hold")
@export_range(0.1, 1.0, 0.05, "suffix:s") var hold_delay: float = 0.35
@export_range(1.0, 40.0, 1.0, "suffix:steps/s") var hold_start_rate: float = 10.0
@export_range(0.5, 10.0, 0.1, "suffix:s") var hold_sweep_time: float = 2.5

var _sliders: Dictionary[StringName, HSlider] = {}
var _volume_texts: Dictionary[StringName, Label] = {}
var _screen_shake_slider: HSlider
var _screen_shake_text: Label
var _text_size_slider: HSlider
var _text_size_text: Label
var _brightness_slider: HSlider
var _brightness_text: Label
var _calibration: Control
var _flashes_slider: HSlider
var _flashes_text: Label
var _vibration_slider: HSlider
var _vibration_text: Label
var _crucifix_check: CheckButton
## The last switch of the Audio, Display and Accessibility pages, over Reset, Apply and Back.
var _background_sound_check: CheckButton
var _fewer_particles_check: CheckButton
var _motion_blur_check: CheckButton
var _show_hidden_check: CheckButton
## Each switch with the Settings getter it shows.
var _switch_getters: Dictionary[CheckButton, Callable] = {}
## Plays the Vibration slider's sample, also in the pause.
var _sample_rumble: ControllerRumble
## True while the mouse drags the Vibration slider: the sample waits for the drag to end.
var _dragging_vibration: bool = false
## The titles of every slider's, switch's and display list's row, so they can take the same width.
var _titles: Array[Label] = []
## Each switch's value text, which says On or Off, and the words it says on and off.
var _switch_texts: Dictionary[CheckButton, Label] = {}
var _switch_words: Dictionary[CheckButton, PackedStringArray] = {}
## A picture of nothing, for the switches' toggle.
var _no_icon: ImageTexture = ImageTexture.create_from_image(
		Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
## What each control does, shown on the description line while it is selected.
var _descriptions: Dictionary[Control, String] = {}
## Each tab and the page it shows, in the tabs' order.
var _pages: Dictionary[Button, Control] = {}
## Each page's first control, where the focus goes into the page.
var _first_controls: Dictionary[Control, Control] = {}
## Each page's last control, over Reset, Apply and Back.
var _last_controls: Dictionary[Control, Control] = {}
## Each page's section of Settings, whose options it shows.
var _sections: Dictionary[Control, String] = {}
## The tab whose page shows.
var _selected_tab: Button
## The control whose row the band is on; null while it is hidden.
var _highlighted: Control
## Where the band is drawn now, in global coordinates; empty while it is hidden.
var _highlight_rect: Rect2 = Rect2()
## The crosses beside the selected row, left and right, shown with the band while Crosses Shown is on.
var _left_cross: TextureRect
var _right_cross: TextureRect
## The switch whose name or word the left mouse button went down on; null otherwise.
var _clicked_switch: CheckButton
## True while the mouse was the last to move or click, after any key or button.
var _pointing: bool = false
## How far the mouse has travelled since the keys last had the band, against Pointer Wake.
var _pointer_travel: float = 0.0
## Where the pointer was last, in global coordinates.
var _pointer_at: Vector2 = Vector2.ZERO
## Whether a mouse button was down at the pointer's last move or click.
var _pointer_held: bool = false
## Whether the pointer is in the window: once it leaves, it is on no row.
var _pointer_in_window: bool = true
var _left_by_pointer: Control
## Each page and the rows the pointer picks from on it (_pointable_in).
var _pointer_rows: Dictionary[Control, Array] = {}
## The window sizes the size list holds, in its order: those that fit the screen.
var _window_sizes: Array[Vector2i] = []
## The control the focus was on when a question was asked, where it goes back once it is answered.
var _asked_from: Control
var _resume_after_leaving: bool = false
## The seconds the question has left before it goes back.
var _keep_seconds_left: int = 0
## Ticks each second of the question, in the pause too and whatever the engine's time scale.
var _keep_timer: Timer
var _hold: HoldRepeat
var _held_slider: HSlider
var _held_direction: int = 0
var _owns_draft: bool = false

@onready var _settings: GameSettings = get_node(SETTINGS_PATH) as GameSettings
@onready var _volumes: GridContainer = %Volumes
@onready var _window_mode_option: OptionButton = %WindowModeOption
@onready var _window_size_option: OptionButton = %WindowSizeOption
@onready var _keep_dialog: ConfirmationDialog = %KeepDisplayDialog
@onready var _vsync_check: CheckButton = %VSyncCheck
@onready var _vsync_text: Label = %VSyncValue
@onready var _fps_cap_option: OptionButton = %FpsCapOption
@onready var _display: GridContainer = %Display
@onready var _accessibility: GridContainer = %Accessibility
@onready var _reset_button: Button = %ResetButton
@onready var _reset_dialog: ConfirmationDialog = %ResetDialog
@onready var _replace_custom_dialog: ConfirmationDialog = %ReplaceCustomDialog
@onready var _leave_dialog: ConfirmationDialog = %LeaveDialog
@onready var _apply_button: Button = %ApplyButton
@onready var _apply_row: Control = _apply_button.get_parent() as Control
@onready var _back_button: Button = %BackButton
@onready var _tabs: Container = %Tabs
@onready var _audio_tab: Button = %AudioTab
@onready var _display_tab: Button = %DisplayTab
@onready var _controls_tab: Button = %ControlsTab
@onready var _accessibility_tab: Button = %AccessibilityTab
@onready var _pages_box: Control = %Pages
@onready var _audio_page: Control = %AudioPage
@onready var _display_page: Control = %DisplayPage
@onready var _accessibility_page: Control = %AccessibilityPage
## The band's look, this screen's own: the pause and the main menu each have one.
@onready var _shadow: ShaderMaterial = material as ShaderMaterial
@onready var _controls_menu: ControlsMenu = %ControlsMenu
@onready var _description: Label = %Description


func _ready() -> void:
	_hold = _new_hold()
	for bus: StringName in GameSettings.BUSES:
		_add_volume_row(bus)
	for mode: StringName in GameSettings.WINDOW_MODES:
		_window_mode_option.add_item(WINDOW_MODE_TITLES[mode])
	for fps_cap: StringName in GameSettings.FPS_CAPS:
		_fps_cap_option.add_item(_fps_cap_text(fps_cap))
	var mono_check: CheckButton = _add_switch_row(_volumes, MONO_TITLE, MONO_DESCRIPTION,
			_settings.is_mono_on, _settings.set_mono)
	_background_sound_check = _add_switch_row(_volumes, BACKGROUND_SOUND_TITLE,
			BACKGROUND_SOUND_DESCRIPTION, _settings.is_background_sound_on,
			_settings.set_background_sound)
	var audio_rows: Array = [VOLUME_HEADING]
	for bus: StringName in GameSettings.BUSES:
		audio_rows.append(_sliders[bus])
	audio_rows.append_array([SOUND_HEADING, mono_check, _background_sound_check])
	_arrange(_volumes, audio_rows)
	var control_options: GridContainer = _controls_menu.options_grid()
	_crucifix_check = _add_switch_row(control_options, CRUCIFIX_TITLE, CRUCIFIX_DESCRIPTION,
			_settings.is_crucifix_toggle_on, _settings.set_crucifix_toggle, TOGGLE_TEXT, HOLD_TEXT)
	var hold_to_escape_check: CheckButton = _add_switch_row(control_options, HOLD_TO_ESCAPE_TITLE,
			HOLD_TO_ESCAPE_DESCRIPTION, _settings.is_hold_to_escape_on, _settings.set_hold_to_escape)
	_add_vibration_row(control_options)
	var constant_vibration_check: CheckButton = _add_switch_row(control_options,
			CONSTANT_VIBRATION_TITLE, CONSTANT_VIBRATION_DESCRIPTION,
			_settings.is_constant_vibration_on, _settings.set_constant_vibration)
	_arrange(control_options, [PLAYING_HEADING, _crucifix_check, hold_to_escape_check,
			VIBRATION_HEADING, _vibration_slider, constant_vibration_check])
	_controls_menu.link_options()
	_titles.append_array(_controls_menu.row_titles())
	_add_accessibility_rows()
	_say_on_or_off(_vsync_check, _vsync_text)
	_switch_getters[_vsync_check] = _settings.is_vsync_on
	# As wide as a slider, so the display grid's values line up with the other grids' values.
	for list: OptionButton in [_window_mode_option, _window_size_option, _fps_cap_option]:
		list.custom_minimum_size.x = SLIDER_WIDTH
	# The display grid's rows are in the scene: its titles are the first of each row.
	for index: int in range(0, _display.get_child_count(), _display.columns):
		_titles.append(_display.get_child(index) as Label)
	_brightness_slider = _new_slider(BRIGHTNESS_STEP)
	_brightness_slider.value_changed.connect(_on_brightness_changed)
	_brightness_text = _new_row_text()
	_add_row(_display, BRIGHTNESS_TITLE, BRIGHTNESS_DESCRIPTION, _brightness_slider, _brightness_text)
	_calibration = Calibration.new()
	_calibration.hide()
	_display.get_parent().add_child(_calibration)
	_brightness_slider.focus_entered.connect(_calibration.show)
	_brightness_slider.focus_exited.connect(_calibration.hide)
	_motion_blur_check = _add_switch_row(_display, MOTION_BLUR_TITLE, MOTION_BLUR_DESCRIPTION,
			_settings.is_motion_blur_on, _settings.set_motion_blur)
	_fewer_particles_check = _add_switch_row(_display, FEWER_PARTICLES_TITLE,
			FEWER_PARTICLES_DESCRIPTION, _settings.is_reduced_particles_on, _settings.set_reduced_particles)
	var pause_unfocused_check: CheckButton = _add_switch_row(_display, PAUSE_UNFOCUSED_TITLE,
			PAUSE_UNFOCUSED_DESCRIPTION, _settings.is_pause_on_focus_loss_on,
			_settings.set_pause_on_focus_loss)
	_arrange(_display, [WINDOW_HEADING, _window_mode_option, _window_size_option, pause_unfocused_check,
			FRAMES_HEADING, _vsync_check, _fps_cap_option,
			PICTURE_HEADING, _brightness_slider, _motion_blur_check, _fewer_particles_check])
	_show_motion_blur_row()
	_line_up_titles()
	_sample_rumble = ControllerRumble.new()
	_sample_rumble.process_mode = Node.PROCESS_MODE_ALWAYS
	_sample_rumble.keeps_last_controller = true
	add_child(_sample_rumble)
	_keep_timer = Timer.new()
	_keep_timer.wait_time = 1.0
	_keep_timer.ignore_time_scale = true
	_keep_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_keep_timer.timeout.connect(_on_keep_second)
	add_child(_keep_timer)
	_window_mode_option.item_selected.connect(_on_window_mode_selected)
	_window_size_option.item_selected.connect(_on_window_size_selected)
	_keep_dialog.confirmed.connect(_on_keep_confirmed)
	_keep_dialog.canceled.connect(_go_back)
	_keep_dialog.window_input.connect(_on_keep_dialog_input)
	_vsync_check.toggled.connect(_settings.set_vsync)
	_fps_cap_option.item_selected.connect(_on_fps_cap_selected)
	_reset_button.pressed.connect(_ask_to_reset.bind(_reset_button))
	# RESET ALL goes on the side away from Cancel, so the answers run Cancel, the tab's RESET.
	var cancel_on_the_left: bool = (_reset_dialog.get_cancel_button().get_index()
			< _reset_dialog.get_ok_button().get_index())
	_reset_dialog.add_button(RESET_ALL_TEXT, cancel_on_the_left, RESET_ALL_ANSWER)
	_reset_dialog.custom_action.connect(_on_reset_answer)
	_reset_dialog.confirmed.connect(_on_reset_confirmed)
	_reset_dialog.canceled.connect(_end_question)
	_controls_menu.replace_custom_asked.connect(_ask_to_replace_custom)
	_replace_custom_dialog.confirmed.connect(_on_replace_custom_confirmed)
	_replace_custom_dialog.canceled.connect(_end_question)
	var discard_on_the_right: bool = (_leave_dialog.get_cancel_button().get_index()
			> _leave_dialog.get_ok_button().get_index())
	_leave_dialog.get_cancel_button().hide()
	_leave_dialog.add_button(DISCARD_TEXT, discard_on_the_right, DISCARD_ANSWER)
	_leave_dialog.custom_action.connect(_on_leave_answer)
	_leave_dialog.confirmed.connect(_on_leave_confirmed)
	_leave_dialog.canceled.connect(_end_question)
	_apply_button.pressed.connect(_apply)
	_settings.draft_changed.connect(_show_apply)
	_back_button.pressed.connect(_leave.bind(_back_button))
	_descriptions[_window_mode_option] = WINDOW_MODE_DESCRIPTION
	_descriptions[_window_size_option] = WINDOW_SIZE_DESCRIPTION
	_descriptions[_vsync_check] = VSYNC_DESCRIPTION
	_descriptions[_fps_cap_option] = FPS_CAP_DESCRIPTION
	_descriptions.merge(_controls_menu.cell_descriptions())
	_controls_menu.status_changed.connect(_on_controls_status_changed)
	_pages = {_audio_tab: _audio_page, _display_tab: _display_page, _controls_tab: _controls_menu,
			_accessibility_tab: _accessibility_page}
	_first_controls = {_audio_page: _sliders[GameSettings.BUSES[0]],
			_display_page: _window_mode_option, _controls_menu: _crucifix_check,
			_accessibility_page: _screen_shake_slider}
	_last_controls = {_audio_page: _background_sound_check, _display_page: _fewer_particles_check,
			_controls_menu: _controls_menu.last_control(), _accessibility_page: _show_hidden_check}
	_sections = {_audio_page: GameSettings.SECTION_AUDIO, _display_page: GameSettings.SECTION_DISPLAY,
			_controls_menu: GameSettings.SECTION_CONTROLS,
			_accessibility_page: GameSettings.SECTION_ACCESSIBILITY}
	for tab: Button in _pages:
		tab.focus_entered.connect(_select_tab.bind(tab))
		# No mouse button presses a tab: a click only gives it the focus, which selects it.
		tab.button_mask = 0
		tab.pressed.connect(_enter_page)
	_link_the_tabs()
	_style_the_tabs()
	_left_cross = MenuCrosses.new_cross(false)
	_right_cross = MenuCrosses.new_cross(true)
	add_child(_left_cross)
	add_child(_right_cross)
	_show_apply()
	_description.custom_minimum_size.y = _description_room()
	_size_the_pages()
	for tab: Button in _pages:
		_pointer_rows[_pages[tab]] = _pointable_in(_pages[tab])
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	get_window().mouse_exited.connect(_on_pointer_left_window)


## The band behind the selected row follows it, also as the layout moves, in place at once.
func _process(delta: float) -> void:
	_advance_hold(delta)
	if _pointing and _picks_by_pointer():
		_mark_pointed(_row_under(_pointer_at) if _pointer_in_window else null)
	if _highlighted == null:
		return
	if not is_instance_valid(_highlighted) or not _highlighted.is_visible_in_tree():
		_hide_highlight()
		return
	_highlight_rect = _row_rect(_highlighted).grow_individual(highlight_margin.x,
			highlight_margin.y, highlight_margin.x, highlight_margin.y)
	_place_crosses()
	queue_redraw()


## The band, drawn by the screen itself: a container draws before its children.
func _draw() -> void:
	if _highlighted == null:
		return
	var band: Rect2 = get_global_transform().affine_inverse() * _highlight_rect
	_shadow.set_shader_parameter(&"size", band.size)
	_shadow.set_shader_parameter(&"margin", highlight_margin)
	var on_a_tab: bool = _highlighted is Button and _pages.has(_highlighted as Button)
	_shadow.set_shader_parameter(&"line_shown", band_line_shown and not on_a_tab)
	draw_rect(band, Color.WHITE)


## The mouse and the keys take turns at the band: a click, or a move of Pointer Wake px.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var mouse: InputEventMouse = event as InputEventMouse
	if mouse != null:
		var motion: InputEventMouseMotion = mouse as InputEventMouseMotion
		if not _pointing and motion != null:
			_pointer_travel += motion.relative.length()
			if _pointer_travel < pointer_wake:
				return
		_pointing = true
		_pointer_at = get_canvas_transform().affine_inverse() * mouse.position
		_pointer_held = mouse.button_mask != 0
		_pointer_in_window = true
		_click_a_switch_by_its_name(mouse as InputEventMouseButton)
		return
	if not (event is InputEventKey or event is InputEventJoypadButton
			or event is InputEventJoypadMotion) or not event.is_pressed():
		return
	var band_was_away: bool = _pointing and _highlighted == null
	_hand_band_to_keys()
	if not band_was_away:
		return
	_show_the_focus()
	for action: StringName in FOCUS_ACTIONS:
		if event.is_action_pressed(action, true):
			get_viewport().set_input_as_handled()
			return


## Esc or B leave the screen from any tab while it shows, as Start does in the pause with changes to
## apply, and then the game resumes; F, X or Square apply. The event stops here: in the pause.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var going_back: bool = event.is_action_pressed(&"ui_cancel")
	var start_with_changes: bool = (not going_back and event.is_action_pressed(PAUSE_ACTION)
			and get_tree().paused and _settings.has_draft_changes())
	if going_back or start_with_changes:
		var focused: Control = get_viewport().gui_get_focus_owner()
		_leave(focused if focused != null else _back_button, start_with_changes)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(APPLY_ACTION):
		if not _apply_button.disabled:
			_apply_button.pressed.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(PREVIOUS_TAB_ACTION):
		_step_tab(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(NEXT_TAB_ACTION):
		_step_tab(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(RESET_ACTION):
		var focused: Control = get_viewport().gui_get_focus_owner()
		_ask_to_reset(focused if focused != null else _reset_button)
		get_viewport().set_input_as_handled()


## Selects the tab steps away from the selected one, round the ends, and puts the focus on it.
func _step_tab(steps: int) -> void:
	var count: int = _tabs.get_child_count()
	var tab: Button = _tabs.get_child(posmod(_selected_tab.get_index() + steps, count)) as Button
	_select_tab(tab)
	tab.grab_focus()


## Shows the screen with what Settings holds, on Audio with its tab selected.
func open() -> void:
	_settings.open_draft()
	_owns_draft = true
	_show_apply()
	_left_by_pointer = null
	_show_settings()
	_select_tab(_audio_tab)
	_size_the_pages()
	_hand_band_to_keys()
	show()
	_audio_tab.grab_focus()


## Where the band is drawn now, in global coordinates; empty while it is hidden.
func highlight_rect() -> Rect2:
	return _highlight_rect if _highlighted != null else Rect2()


## Where the crosses beside the selected row are, in global coordinates, the left one first.
func cross_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if _left_cross.visible:
		rects.append_array([_left_cross.get_global_rect(), _right_cross.get_global_rect()])
	return rects


func _close() -> void:
	_drop_draft()
	_controls_menu.close()
	_hand_band_to_keys()
	_hide_highlight()
	hide()
	closed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE or (what == NOTIFICATION_VISIBILITY_CHANGED
			and not is_visible_in_tree()):
		_drop_draft()


func _drop_draft() -> void:
	if not _owns_draft:
		return
	_owns_draft = false
	if is_instance_valid(_settings):
		_settings.close_draft()


func _leave(from: Control, then_resume: bool = false) -> void:
	if not _settings.has_draft_changes():
		_close()
		return
	_asked_from = from
	_resume_after_leaving = then_resume
	_leave_dialog.popup_centered()
	_leave_dialog.get_ok_button().grab_focus()


func _on_leave_confirmed() -> void:
	_settings.apply_draft()
	_close()
	_resume_if_asked()


func _on_leave_answer(answer: StringName) -> void:
	if answer != DISCARD_ANSWER:
		return
	_leave_dialog.hide()
	_close()
	_resume_if_asked()


func _resume_if_asked() -> void:
	if _resume_after_leaving:
		_resume_after_leaving = false
		resume_requested.emit()


func _apply() -> void:
	if _settings.has_draft_changes():
		_settings.apply_draft()


func _show_apply() -> void:
	var changed: bool = _settings.has_draft_changes()
	_apply_row.modulate.a = 1.0 if changed else 0.0
	_apply_button.disabled = not changed
	if not changed and _apply_button.has_focus():
		_back_button.grab_focus(_pointing)
	_apply_button.focus_mode = Control.FOCUS_ALL if changed else Control.FOCUS_NONE
	# Across the bar's gap, Godot's pick by position misses the other prompt.
	_reset_button.focus_neighbor_right = _reset_button.get_path_to(_apply_button if changed else _back_button)
	_back_button.focus_neighbor_left = _back_button.get_path_to(_apply_button if changed else _reset_button)
	_apply_button.focus_neighbor_left = _apply_button.get_path_to(_reset_button)
	_apply_button.focus_neighbor_right = _apply_button.get_path_to(_back_button)


## With Tab Underline Shown off, every tab takes the plain tab's look in each of its states.
func _style_the_tabs() -> void:
	var plain: StyleBox = get_theme_stylebox(&"normal", TAB)
	for tab: Button in _pages:
		for style: StringName in TAB_STYLES:
			if tab_underline_shown:
				tab.remove_theme_stylebox_override(style)
			else:
				tab.add_theme_stylebox_override(style, plain)


## Shows tab's page, and only it, marks tab as the selected one, names it on the Reset.
func _select_tab(tab: Button) -> void:
	_selected_tab = tab
	for other: Button in _pages:
		var page: Control = _pages[other]
		other.theme_type_variation = SELECTED_TAB if other == tab else TAB
		if other == tab:
			if page == _controls_menu:
				_controls_menu.open()
			else:
				page.show()
		elif page == _controls_menu:
			_controls_menu.close()
		else:
			page.hide()
	var first: Control = _first_controls[_pages[tab]]
	var last: Control = _last_controls[_pages[tab]]
	for other: Button in _pages:
		other.focus_neighbor_bottom = other.get_path_to(first)
	first.focus_neighbor_top = first.get_path_to(tab)
	last.focus_neighbor_bottom = last.get_path_to(_reset_button)
	for prompt: Button in [_reset_button, _apply_button, _back_button]:
		prompt.focus_neighbor_top = prompt.get_path_to(last)
	_reset_button.text = RESET_TAB_TEXT % tab.text
	_description.text = ""


## Enter or A on a tab goes into its page, onto its first control.
func _enter_page() -> void:
	_first_controls[_pages[_selected_tab]].grab_focus()


## Left and right on a tab go to the tab beside it, and round from the last to the first.
func _link_the_tabs() -> void:
	var count: int = _tabs.get_child_count()
	for index: int in count:
		var tab: Control = _tabs.get_child(index) as Control
		tab.focus_neighbor_left = tab.get_path_to(_tabs.get_child((index - 1 + count) % count))
		tab.focus_neighbor_right = tab.get_path_to(_tabs.get_child((index + 1) % count))


## The pages take the widest one's width and the tallest one's height, so the screen never moves
## as the tabs change.
func _size_the_pages() -> void:
	var biggest: Vector2 = Vector2.ZERO
	for tab: Button in _pages:
		biggest = biggest.max(_pages[tab].get_combined_minimum_size())
	_pages_box.custom_minimum_size = biggest


## The height of Description Lines lines of the description.
func _description_room() -> float:
	return (_description.get_line_height() * DESCRIPTION_LINES
			+ _description.get_theme_constant(&"line_spacing") * (DESCRIPTION_LINES - 1)
			+ _description.get_theme_stylebox(&"normal").get_minimum_size().y)


## The selected control's description, and the band behind it.
func _on_focus_changed(control: Control) -> void:
	if not is_ancestor_of(control) or _pointing:
		return
	_description.text = _descriptions.get(control, "")
	_highlighted = control


func _on_controls_status_changed(status: String) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	_description.text = status if not status.is_empty() else _descriptions.get(focused, "")


## The band and the focus back on the row the mouse left, once it left the rows.
func _show_the_focus() -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == null or not is_ancestor_of(focused):
		var left: bool = is_instance_valid(_left_by_pointer) and _left_by_pointer.is_visible_in_tree()
		focused = _left_by_pointer if left else _selected_tab
	focused.grab_focus()
	_highlighted = focused
	_description.text = _descriptions.get(focused, "")


## The band onto control's row, the row under the pointer, or away with null, and the focus with it.
func _mark_pointed(control: Control) -> void:
	if control == _highlighted:
		return
	if control == null:
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused != null and is_ancestor_of(focused):
			_left_by_pointer = focused
			focused.release_focus()
		_hide_highlight()
		_description.text = ""
		return
	if not control.has_focus():
		control.grab_focus(true)
	_highlighted = control
	_description.text = _descriptions.get(control, "")


## Whether the pointer may move the band now: not while a mouse button is down.
func _picks_by_pointer() -> bool:
	return not _pointer_held and _pointer_acts_on_rows()


## Whether the pointer may act on the rows now: not while the screen is hidden.
func _pointer_acts_on_rows() -> bool:
	if not is_visible_in_tree() or _asks_a_question() or _controls_menu.is_waiting_for_a_key():
		return false
	var list: OptionButton = get_viewport().gui_get_focus_owner() as OptionButton
	return list == null or not list.get_popup().visible


func _asks_a_question() -> bool:
	return (_keep_dialog.visible or _reset_dialog.visible or _replace_custom_dialog.visible
			or _leave_dialog.visible)


## A click on a switch's name or word switches it, as a click on the switch does.
func _click_a_switch_by_its_name(button: InputEventMouseButton) -> void:
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	var switch: CheckButton = _switch_named_at(_pointer_at)
	if button.pressed:
		_clicked_switch = switch
	else:
		var clicked: CheckButton = _clicked_switch
		_clicked_switch = null
		if switch != null and switch == clicked:
			switch.button_pressed = not switch.button_pressed
			switch.pressed.emit()
	if switch != null:
		get_viewport().set_input_as_handled()


## The switch on the shown page whose name or word is at at, in global coordinates; null if none.
func _switch_named_at(at: Vector2) -> CheckButton:
	if not _pointer_acts_on_rows():
		return null
	for switch: CheckButton in _switch_texts:
		if not switch.is_visible_in_tree():
			continue
		var name_text: Control = switch.get_parent().get_child(switch.get_index() - 1) as Control
		if (name_text.get_global_rect().has_point(at)
				or _switch_texts[switch].get_global_rect().has_point(at)):
			return switch
	return null


## The control whose row is at at, in global coordinates, among the shown page's rows.
func _row_under(at: Vector2) -> Control:
	var nearest: Control = null
	var nearest_distance: float = INF
	var nearest_own: float = INF
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == null:
		focused = _left_by_pointer
	for control: Control in _pointer_rows[_pages[_selected_tab]]:
		if not control.is_visible_in_tree() or control.focus_mode == Control.FOCUS_NONE:
			continue
		if control is Button and _pages.has(control) and control != focused:
			continue
		var row: Rect2 = _row_rect(control)
		var across: float = highlight_margin.x if _pages_box.is_ancestor_of(control) else 0.0
		var reach: Rect2 = row.grow_individual(across, pointer_reach, across, pointer_reach)
		if not reach.has_point(at) or _is_scrolled_away_at(control, at):
			continue
		var distance: float = at.distance_to(at.clamp(row.position, row.end))
		var own: Rect2 = control.get_global_rect()
		var own_distance: float = at.distance_to(at.clamp(own.position, own.end))
		if distance < nearest_distance or (distance == nearest_distance and own_distance < nearest_own):
			nearest = control
			nearest_distance = distance
			nearest_own = own_distance
	return nearest


## True when control sits in a scroll whose view does not show at: its row is hidden there.
func _is_scrolled_away_at(control: Control, at: Vector2) -> bool:
	var parent: Node = control.get_parent()
	while parent != null and parent != _pages_box:
		if parent is ScrollContainer:
			return not (parent as Control).get_global_rect().has_point(at)
		parent = parent.get_parent()
	return false


## The rows the pointer picks from on page: its controls that can take the focus, then the tabs.
func _pointable_in(page: Control) -> Array[Control]:
	var rows: Array[Control] = []
	for node: Node in page.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if control.focus_mode != Control.FOCUS_NONE:
			rows.append(control)
	for tab: Button in _pages:
		rows.append(tab)
	rows.append(_reset_button)
	rows.append(_apply_button)
	rows.append(_back_button)
	return rows


## Out of the window, the pointer is on no row, and the band goes.
func _on_pointer_left_window() -> void:
	_pointer_in_window = false


## The keys and the controller have the band again.
func _hand_band_to_keys() -> void:
	_pointing = false
	_pointer_travel = 0.0


func _hide_highlight() -> void:
	_highlighted = null
	_highlight_rect = Rect2()
	_left_cross.hide()
	_right_cross.hide()
	queue_redraw()


## The crosses on each side of the selected row, level with its middle.
func _place_crosses() -> void:
	if not crosses_shown:
		return
	var row: Rect2 = _cross_row(_highlighted)
	var texture: Texture2D = MenuCrosses.CROSS
	var cross_size: Vector2 = Vector2(texture.get_width(), texture.get_height()) \
			* (cross_height / texture.get_height())
	var top: float = row.get_center().y - cross_size.y / 2.0
	_left_cross.size = cross_size
	_right_cross.size = cross_size
	_left_cross.global_position = Vector2(row.position.x - cross_gap - cross_size.x, top)
	_right_cross.global_position = Vector2(row.end.x + cross_gap, top)
	_left_cross.show()
	_right_cross.show()


## What the crosses stand beside for control, in global coordinates: on a tab, all the tabs.
func _cross_row(control: Control) -> Rect2:
	var parts: Array[Control] = []
	if control is Button and _pages.has(control as Button):
		parts.assign(_pages.keys())
	elif control in [_reset_button, _apply_button, _back_button]:
		for part: Node in control.get_parent().get_children():
			if part is Control and (part as Control).visible:
				parts.append(part as Control)
	else:
		return _row_rect(control)
	var row: Rect2 = control.get_global_rect()
	for part: Control in parts:
		row = row.merge(part.get_global_rect())
	return row


## The rect the band covers for control, in global coordinates: a grid's whole row.
func _row_rect(control: Control) -> Rect2:
	var row_box: Control = control.get_parent() as Control
	if row_box is HBoxContainer and row_box.get_parent() is GridContainer:
		control = row_box
		row_box = row_box.get_parent() as Control
	if row_box is HBoxContainer and _pages_box.is_ancestor_of(control):
		return row_box.get_global_rect()
	if not row_box is GridContainer:
		return control.get_global_rect()
	var grid: GridContainer = row_box as GridContainer
	var first: int = control.get_index() - control.get_index() % grid.columns
	var top: float = INF
	var bottom: float = -INF
	for cell: int in range(first, mini(first + grid.columns, grid.get_child_count())):
		var cell_rect: Rect2 = (grid.get_child(cell) as Control).get_global_rect()
		top = minf(top, cell_rect.position.y)
		bottom = maxf(bottom, cell_rect.end.y)
	return Rect2(grid.global_position.x, top, grid.size.x, bottom - top)


## A row of the volumes grid: the bus's name, its slider and its volume in %.
func _add_volume_row(bus: StringName) -> void:
	var title: Label = _new_row_text()
	title.theme_type_variation = ROW_TITLE
	title.text = BUS_TITLES.get(bus, String(bus))
	var slider: HSlider = _new_slider(VOLUME_STEP)
	slider.value_changed.connect(_on_volume_changed.bind(bus))
	var volume_text: Label = _new_row_text()
	_volumes.add_child(title)
	_volumes.add_child(slider)
	_volumes.add_child(volume_text)
	_sliders[bus] = slider
	_volume_texts[bus] = volume_text
	_titles.append(title)
	_descriptions[slider] = BUS_DESCRIPTIONS.get(bus, "")


## The accessibility rows: the screen shake's and the flashes', each a slider and its strength in %.
func _add_accessibility_rows() -> void:
	_screen_shake_slider = _new_slider(SCREEN_SHAKE_STEP)
	_screen_shake_slider.value_changed.connect(_on_screen_shake_changed)
	_screen_shake_text = _new_row_text()
	_add_row(_accessibility, SCREEN_SHAKE_TITLE, SCREEN_SHAKE_DESCRIPTION, _screen_shake_slider,
			_screen_shake_text)
	_flashes_slider = _new_slider(FLASHES_STEP)
	_flashes_slider.value_changed.connect(_on_flashes_changed)
	_flashes_text = _new_row_text()
	_add_row(_accessibility, FLASHES_TITLE, FLASHES_DESCRIPTION, _flashes_slider, _flashes_text)
	var reduce_motion_check: CheckButton = _add_switch_row(_accessibility, REDUCE_MOTION_TITLE,
			REDUCE_MOTION_DESCRIPTION, _settings.is_reduce_motion_on, _settings.set_reduce_motion)
	var background_motion_check: CheckButton = _add_switch_row(_accessibility, BACKGROUND_MOTION_TITLE,
			BACKGROUND_MOTION_DESCRIPTION, _settings.is_background_motion_on,
			_settings.set_background_motion)
	var cinematic_bars_check: CheckButton = _add_switch_row(_accessibility, CINEMATIC_BARS_TITLE,
			CINEMATIC_BARS_DESCRIPTION, _settings.is_cinematic_bars_on, _settings.set_cinematic_bars)
	_text_size_slider = _new_slider(TEXT_SIZE_STEP)
	_text_size_slider.max_value = GameSettings.TEXT_SIZES.size() - 1
	_text_size_slider.value_changed.connect(_on_text_size_changed)
	_text_size_text = _new_row_text()
	_add_row(_accessibility, TEXT_SIZE_TITLE, TEXT_SIZE_DESCRIPTION, _text_size_slider, _text_size_text)
	_show_hidden_check = _add_switch_row(_accessibility, SHOW_HIDDEN_TITLE, SHOW_HIDDEN_DESCRIPTION,
			_settings.is_show_hidden_on, _settings.set_show_hidden)
	_arrange(_accessibility, [MOTION_HEADING, _screen_shake_slider, reduce_motion_check,
			background_motion_check, SCREEN_HEADING, _flashes_slider, cinematic_bars_check, _text_size_slider,
			HELP_HEADING, _show_hidden_check])


func _arrange(grid: GridContainer, rows: Array) -> void:
	var cells: Array[Node] = []
	for row: Variant in rows:
		if row is String:
			cells.append_array(_new_heading_cells(row as String, grid.columns))
		else:
			cells.append_array(_row_cells(row as Control, grid))
	for index: int in cells.size():
		if cells[index].get_parent() == null:
			grid.add_child(cells[index])
		grid.move_child(cells[index], index)


func _new_heading_cells(text: String, columns: int) -> Array[Node]:
	var heading: Label = Label.new()
	heading.theme_type_variation = SECTION_LOOK
	heading.text = text
	var cells: Array[Node] = [heading]
	for _cell: int in columns - 1:
		var blank: Control = Control.new()
		blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cells.append(blank)
	return cells


func _row_cells(control: Control, grid: GridContainer) -> Array[Node]:
	var cell: Node = control
	while cell.get_parent() != grid:
		cell = cell.get_parent()
	var first: int = cell.get_index() - cell.get_index() % grid.columns
	return grid.get_children().slice(first, first + grid.columns)


func _show_motion_blur_row() -> void:
	for cell: Node in _row_cells(_motion_blur_check, _display):
		(cell as Control).visible = motion_blur_shown


## The vibration's row of grid, the Controls tab's options: its name.
func _add_vibration_row(grid: GridContainer) -> void:
	_vibration_slider = _new_slider(VIBRATION_STEP)
	_vibration_slider.value_changed.connect(_on_vibration_changed)
	_vibration_slider.drag_started.connect(_on_vibration_drag_started)
	_vibration_slider.drag_ended.connect(_on_vibration_drag_ended)
	_vibration_slider.visibility_changed.connect(_on_vibration_visibility_changed)
	_vibration_text = _new_row_text()
	_add_row(grid, VIBRATION_TITLE, VIBRATION_DESCRIPTION, _vibration_slider, _vibration_text)


## A switch's row of grid: its name, the switch and On or Off.
func _add_switch_row(grid: GridContainer, title_text: String, description: String, getter: Callable,
		setter: Callable, on_text: String = ON_TEXT, off_text: String = OFF_TEXT) -> CheckButton:
	var switch: CheckButton = CheckButton.new()
	switch.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	switch.toggled.connect(setter)
	var value_text: Label = _new_row_text()
	_add_row(grid, title_text, description, switch, value_text)
	_say_on_or_off(switch, value_text, on_text, off_text)
	_switch_getters[switch] = getter
	return switch


## From now on, value_text says whether switch is on, as the player switches it.
func _say_on_or_off(switch: CheckButton, value_text: Label, on_text: String = ON_TEXT,
		off_text: String = OFF_TEXT) -> void:
	for icon: StringName in SWITCH_ICONS:
		switch.add_theme_icon_override(icon, _no_icon)
	switch.custom_minimum_size.x = SLIDER_WIDTH
	_switch_texts[switch] = value_text
	_switch_words[switch] = PackedStringArray([on_text, off_text])
	switch.toggled.connect(_show_switch.bind(switch).unbind(1))
	switch.gui_input.connect(_on_switch_input.bind(switch))


func _show_switch(switch: CheckButton) -> void:
	var value_text: Label = _switch_texts[switch]
	var words: PackedStringArray = _switch_words[switch]
	value_text.text = SWITCH_TEXT % (words[0] if switch.button_pressed else words[1])


## Left or right on a switch's row switches it, as on a choice between two words; the focus stays.
func _on_switch_input(event: InputEvent, switch: CheckButton) -> void:
	if event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right"):
		switch.button_pressed = not switch.button_pressed
		switch.accept_event()


## A row of grid: a title with title_text, then control and value_text; while control is selected.
func _add_row(grid: GridContainer, title_text: String, description: String, control: Control,
		value_text: Label) -> void:
	var title: Label = _new_row_text()
	title.theme_type_variation = ROW_TITLE
	title.text = title_text
	grid.add_child(title)
	grid.add_child(control)
	grid.add_child(value_text)
	_titles.append(title)
	_descriptions[control] = description


## A label in a row's look.
func _new_row_text() -> Label:
	var text: Label = Label.new()
	text.theme_type_variation = ROW_TEXT
	return text


## Each grid sizes its own columns, so the titles all take the widest one's width.
func _line_up_titles() -> void:
	var widest: float = 0.0
	for title: Label in _titles:
		widest = maxf(widest, title.get_minimum_size().x)
	for title: Label in _titles:
		title.custom_minimum_size.x = widest


## A slider from 0 to 1, as wide as the others and as tall as its row.
func _new_slider(step: float) -> HSlider:
	var slider: HSlider = HSlider.new()
	slider.max_value = 1.0
	slider.step = step
	slider.custom_minimum_size.x = SLIDER_WIDTH
	slider.size_flags_vertical = Control.SIZE_FILL
	slider.gui_input.connect(_on_slider_input.bind(slider))
	return slider


func _on_slider_input(event: InputEvent, slider: HSlider) -> void:
	var direction: int = 0
	if event.is_action_pressed(&"ui_right", true):
		direction = 1
	elif event.is_action_pressed(&"ui_left", true):
		direction = -1
	if direction == 0:
		return
	slider.accept_event()
	var already_held: bool = _hold.is_holding() and _held_slider == slider and _held_direction == direction
	if event.is_echo() or already_held:
		return
	slider.value += direction * slider.step
	_held_slider = slider
	_held_direction = direction
	_hold = _new_hold()
	_hold.press()


func _new_hold() -> HoldRepeat:
	return HoldRepeat.new(hold_delay, hold_start_rate, hold_sweep_time, HOLD_SWEEP_STEPS)


func _advance_hold(delta: float) -> void:
	if not _hold.is_holding():
		return
	var action: StringName = &"ui_right" if _held_direction > 0 else &"ui_left"
	if (not is_instance_valid(_held_slider) or not _held_slider.has_focus()
			or not Input.is_action_pressed(action) or _asks_a_question()):
		_hold.release()
		return
	var real_delta: float = delta / Engine.time_scale if Engine.time_scale > 0.0 else delta
	var steps: int = _hold.advance(real_delta)
	if steps > 0:
		_held_slider.value += _held_direction * steps * _held_slider.step


## Sets every control to what Settings holds, without the controls handing it back as a change.
func _show_settings() -> void:
	for bus: StringName in GameSettings.BUSES:
		_sliders[bus].set_value_no_signal(_settings.get_volume(bus))
		_show_volume(bus)
	_show_display()
	_screen_shake_slider.set_value_no_signal(_settings.get_screen_shake())
	_show_screen_shake()
	_flashes_slider.set_value_no_signal(_settings.get_flashes())
	_show_flashes()
	_text_size_slider.set_value_no_signal(GameSettings.TEXT_SIZES.find(_settings.get_text_size()))
	_show_text_size()
	_brightness_slider.set_value_no_signal(_settings.get_brightness())
	_show_brightness()
	_vibration_slider.set_value_no_signal(_settings.get_vibration())
	_show_vibration()
	for switch: CheckButton in _switch_getters:
		switch.set_pressed_no_signal(_switch_getters[switch].call())
		_show_switch(switch)


## Sets the display page's lists to what Settings holds: the mode.
func _show_display() -> void:
	_window_mode_option.select(GameSettings.WINDOW_MODES.keys().find(_settings.get_window_mode()))
	_window_sizes = _settings.get_window_sizes_on_offer()
	_window_size_option.clear()
	for offered: Vector2i in _window_sizes:
		_window_size_option.add_item(WINDOW_SIZE_TEXT % [offered.x, offered.y])
	_window_size_option.select(_window_sizes.find(_settings.get_fitted_window_size()))
	_window_size_option.disabled = _settings.is_fullscreen()
	_descriptions[_window_size_option] = (WINDOW_SIZE_IN_FULLSCREEN_DESCRIPTION
			if _settings.is_fullscreen() else WINDOW_SIZE_DESCRIPTION)
	var rate_item: int = GameSettings.FPS_CAPS.find(GameSettings.FPS_CAP_DISPLAY_RATE)
	_fps_cap_option.set_item_text(rate_item, _fps_cap_text(GameSettings.FPS_CAP_DISPLAY_RATE))
	_fps_cap_option.select(GameSettings.FPS_CAPS.find(_settings.get_fps_cap()))


## What the frame rate list shows for fps_cap.
func _fps_cap_text(fps_cap: StringName) -> String:
	match fps_cap:
		GameSettings.FPS_CAP_NONE:
			return NO_CAP_TEXT
		GameSettings.FPS_CAP_DISPLAY_RATE:
			return DISPLAY_RATE_TEXT % _settings.get_display_rate()
	return FPS_CAP_TEXT % fps_cap


func _show_volume(bus: StringName) -> void:
	_volume_texts[bus].text = _percent_text(_settings.get_volume(bus))


func _show_screen_shake() -> void:
	_screen_shake_text.text = _percent_text(_settings.get_screen_shake())


func _show_flashes() -> void:
	_flashes_text.text = _percent_text(_settings.get_flashes())


func _show_text_size() -> void:
	_text_size_text.text = _percent_text(_settings.get_text_size())


func _show_brightness() -> void:
	_brightness_text.text = _percent_text(_settings.get_brightness())


func _show_vibration() -> void:
	_vibration_text.text = _percent_text(_settings.get_vibration())


## A value from 0 to 1 as a whole percentage, such as "30%".
func _percent_text(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


func _on_volume_changed(volume: float, bus: StringName) -> void:
	_settings.set_volume(bus, volume)
	_show_volume(bus)


func _on_screen_shake_changed(strength: float) -> void:
	_settings.set_screen_shake(strength)
	_show_screen_shake()


func _on_flashes_changed(strength: float) -> void:
	_settings.set_flashes(strength)
	_show_flashes()


func _on_brightness_changed(brightness: float) -> void:
	_settings.set_brightness(brightness)
	_show_brightness()


func _on_text_size_changed(index: float) -> void:
	_settings.set_text_size(GameSettings.TEXT_SIZES[roundi(index)])
	_show_text_size()


## Hands the strength to Settings, shows it and, unless the mouse is still dragging.
func _on_vibration_changed(strength: float) -> void:
	_settings.set_vibration(strength)
	_show_vibration()
	if not _dragging_vibration:
		_sample_rumble.play(RUMBLE_STATS.hit)


func _on_vibration_drag_started() -> void:
	_dragging_vibration = true


## A drag plays the sample once, as it ends, at the strength it ended on.
func _on_vibration_drag_ended(_value_changed: bool) -> void:
	_dragging_vibration = false
	_sample_rumble.play(RUMBLE_STATS.hit)


## Hidden mid-drag, as when the screen closes, the slider drops the drag without ending it.
func _on_vibration_visibility_changed() -> void:
	_dragging_vibration = false


func _on_fps_cap_selected(index: int) -> void:
	_settings.set_fps_cap(GameSettings.FPS_CAPS[index])


## A mode picked from the list shows at once and is asked about; the one already shown is not.
func _on_window_mode_selected(index: int) -> void:
	var mode: StringName = GameSettings.WINDOW_MODES.keys()[index]
	if mode == _settings.get_window_mode():
		return
	_settings.preview_window_mode(mode)
	_ask_to_keep(_window_mode_option)


## A size picked from the list shows at once and is asked about; the one already chosen is not.
func _on_window_size_selected(index: int) -> void:
	var window_size: Vector2i = _window_sizes[index]
	if window_size == _settings.get_window_size():
		return
	_settings.preview_window_size(window_size)
	_ask_to_keep(_window_size_option)


## Asks whether to keep what row changed, with Go back selected, and starts the seconds.
func _ask_to_keep(row: Control) -> void:
	_asked_from = row
	_show_display()
	_keep_seconds_left = keep_seconds
	_show_keep_seconds()
	_keep_dialog.popup_centered()
	_keep_dialog.get_cancel_button().grab_focus()
	_keep_timer.start()


func _show_keep_seconds() -> void:
	_keep_dialog.dialog_text = KEEP_TEXT % _keep_seconds_left


## A second of the question gone: it says the seconds left, and with none left it goes back.
func _on_keep_second() -> void:
	_keep_seconds_left -= 1
	if _keep_seconds_left > 0:
		_show_keep_seconds()
		return
	_keep_dialog.hide()
	_go_back()


## Any key or button on the question starts its seconds again.
func _on_keep_dialog_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	_keep_seconds_left = keep_seconds
	_show_keep_seconds()
	_keep_timer.start()


func _on_keep_confirmed() -> void:
	_settings.keep_window()
	_end_question()


## Go back, Esc, B or the seconds run out: the mode and size kept before come back.
func _go_back() -> void:
	_settings.revert_window()
	_end_question()


## Cancel, Esc or B on a reset's, the custom controls' or the leaving question, or a question answered.
func _end_question() -> void:
	_resume_after_leaving = false
	_keep_timer.stop()
	_show_display()
	# The answer may have come from the keys, which the question's window takes.
	_hand_band_to_keys()
	if _asked_from != null:
		_asked_from.grab_focus()


## Asks whether to reset the selected tab, its RESET, or every tab, RESET ALL.
func _ask_to_reset(from: Control) -> void:
	_asked_from = from
	var custom_controls: String = (CUSTOM_CONTROLS_EITHER if _pages[_selected_tab] == _controls_menu
			else CUSTOM_CONTROLS_WITH_ALL)
	_reset_dialog.dialog_text = RESET_QUESTION % _selected_tab.text.capitalize() + custom_controls
	_reset_dialog.ok_button_text = RESET_TAB_TEXT % _selected_tab.text
	_reset_dialog.popup_centered()
	_reset_dialog.get_cancel_button().grab_focus()


func _ask_to_replace_custom(profile: StringName, from: Control) -> void:
	_asked_from = from
	_replace_custom_dialog.dialog_text = REPLACE_CUSTOM_TEXT % InputProfiles.PROFILES.get(profile, "")
	_replace_custom_dialog.popup_centered()
	_replace_custom_dialog.get_cancel_button().grab_focus()


func _on_replace_custom_confirmed() -> void:
	_end_question()
	_controls_menu.replace_custom()


## The question's RESET ALL: it shuts the question, as its other answers do, and resets every tab.
func _on_reset_answer(answer: StringName) -> void:
	if answer != RESET_ALL_ANSWER:
		return
	_reset_dialog.hide()
	_reset(true)


## The question's RESET for the tab.
func _on_reset_confirmed() -> void:
	_reset(false)


## The selected tab's options, or every tab's, back to their defaults.
func _reset(every_tab: bool) -> void:
	var mode_before: StringName = _settings.get_window_mode()
	var size_before: Vector2i = _settings.get_fitted_window_size()
	if every_tab:
		_settings.reset_options(GameSettings.all_options(), true)
	else:
		var page: Control = _pages[_selected_tab]
		_settings.reset_options(_options_on(page), page == _controls_menu)
	_show_settings()
	# The Controls tab reads Settings again as it opens or closes, and stays as it is.
	if _controls_menu.visible:
		_controls_menu.open()
	else:
		_controls_menu.close()
	if _window_looks_new(mode_before, size_before):
		_ask_to_keep(_asked_from)
		return
	if _settings.is_window_pending():
		_settings.keep_window()
	_end_question()


## Whether the window shows something new since it had mode_before and, fitted to the screen.
func _window_looks_new(mode_before: StringName, size_before: Vector2i) -> bool:
	return (_settings.get_window_mode() != mode_before
			or (not _settings.is_fullscreen() and _settings.get_fitted_window_size() != size_before))


## The options page shows, by Settings' section and key: every one of its section, and its effects.
func _options_on(page: Control) -> Dictionary[String, PackedStringArray]:
	var section: String = _sections[page]
	var shown: Dictionary[String, PackedStringArray] = {}
	shown[section] = PackedStringArray(GameSettings.OPTIONS[section].keys())
	if page == _display_page:
		shown[GameSettings.SECTION_EFFECTS] = DISPLAY_EFFECTS
	elif page == _accessibility_page:
		shown[GameSettings.SECTION_EFFECTS] = ACCESSIBILITY_EFFECTS
	return shown
