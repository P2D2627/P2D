class_name OptionsMenu
extends VBoxContainer

## The options screen, the same in the main menu and in the pause, titled Settings as the button that
## opens it. A row of tabs (Audio, Display, Effects, Controls, Accessibility) shows one page at a
## time, so the player never sees every option at once: Audio a volume slider for each audio bus,
## Mono and Sound in background; Display the display mode, the window's size, V-Sync, the frame rate
## limit and Pause when unfocused; Effects the screen shake, the flashes, Motion blur, Reduce motion,
## Cinematic bars, Background motion and Fewer particles; Controls the crucifix's Hold or Toggle,
## Hold To Escape, the vibration and the constant vibration, over the controls (ControlsMenu);
## Accessibility Show Hidden. It opens on Audio with its tab selected; left and right on the tabs
## scroll through them, round from the last to the first, and the page follows at once; down or Enter
## go into the page, and up from its first row goes back to the tabs. The selection, a row, a tab or a
## button, has a still shadow of the menu's smoke behind it (menu_row_shadow.gdshader), and the
## menu's two crosses, one on each side of its row; on a tab, on each side of the row of tabs, as
## the selected tab, white among grey ones, is the one with the focus. Both jump to it at once. The
## screen draws them itself, in place of the menu's own crosses, and no white line: the band's line
## and the tab's underline are off (Band Line Shown, Tab Underline Shown). The line under the pages
## (Description) says what the selected option does. The mouse over a tab does not select it, so a
## pointer on its way to the page leaves the page alone; a click selects it and keeps the focus on
## it, as the arrows do, and Enter or A go on into the page. With the mouse, the
## band marks the row under the pointer, any part of it or the gap to the next, and that row takes
## the focus, unseen, so the keys go on from it; off the rows, or out of the window, the band goes,
## and the first key after only brings it back onto the focus, so no key acts on a row the player
## cannot see. A mouse button held down keeps the band where it is, as a slider is dragged. A click
## on a switch's name or word switches it, as a click on the switch does.
## Under everything sits a bar of prompts: on the left the tab's Reset, which names the tab (RESET
## AUDIO), after R's key or Y's button; on the right Back, after Esc's key or B's button. Reset, R or
## Y, from anywhere on the screen, asks first (MenuDialog), with Cancel selected and no time limit,
## so a press too many never resets, and offers the tab's RESET and RESET ALL, in that order away
## from Cancel: the tab's brings back the options its page shows, and RESET ALL every option, the
## controls' profile, the gamepad's buttons and the custom bindings too. The focus then goes back to
## where it was when the question was asked. The grids' titles all take
## the widest one's width, so the pages' sliders and switches sit in the same column. Each switch
## says its state in the value's column, On or Off, or Hold or Toggle for the crucifix's, so it reads
## at a glance. Each change of the Vibration
## slider plays a hit's pulse on the controller in use, so the player feels the strength they pick; a
## drag with the mouse plays it once, as it ends. It shows what the autoload Settings holds and hands
## every change straight to it; Settings applies and saves. Back, Esc or B close the screen from any
## tab and say so with closed, and the menu it is in shows its own panel again.
## A display mode or a window size picked from its list shows at once, and a question (MenuDialog)
## asks whether to keep it, with Go back selected, so a press too many never keeps a screen the
## player cannot see. Go back, Esc or B bring back the one kept before, and so does the question
## when no key comes for Keep Seconds; each key starts those seconds again. Settings saves the mode
## or size only once kept. A reset that changes the mode or the size asks the same question next.
## The window's size is disabled in full screen, and its line says why.

signal closed

## Where the autoload Settings is in the tree. The screen looks it up there once it is ready instead
## of naming it in the code: a script that names an autoload only compiles once the autoload exists,
## and a test, or any script that compiles before the autoloads, would break every menu with it.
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
const VOLUME_STEP: float = 0.05
## The width of a volume slider, in px: the longest title, a slider and a value fit the menu's half
## of a 1920 px screen.
const SLIDER_WIDTH: float = 400.0
## The theme's look for the rows' text: smaller than the menu's, so every row fits a 1080 px screen.
const ROW_TEXT: StringName = &"OptionsLabel"
## What the frame rate list shows for no cap, for the display's rate with its frames a second, and
## for a fixed cap.
const NO_CAP_TEXT: String = "No limit"
const DISPLAY_RATE_TEXT: String = "Display rate (%d FPS)"
const FPS_CAP_TEXT: String = "%s FPS"
## What the display mode list shows for each mode, in the order of GameSettings.WINDOW_MODES:
## exclusive full screen is the one players know as full screen.
const WINDOW_MODE_TITLES: Dictionary[StringName, String] = {
	GameSettings.WINDOW_EXCLUSIVE: "Fullscreen",
	GameSettings.WINDOW_BORDERLESS: "Borderless",
	GameSettings.WINDOW_WINDOWED: "Windowed",
}
## How a window size reads in its list.
const WINDOW_SIZE_TEXT: String = "%d × %d"
## What the question says, with the seconds left before it goes back.
const KEEP_TEXT: String = "Keep these display settings?\nGoing back in %d s."
## What a switch's value says. Both read the same: a dimmer Off would read as disabled.
const ON_TEXT: String = "On"
const OFF_TEXT: String = "Off"
## How a switch shows its word: between arrows, as a choice left or right switches.
const SWITCH_TEXT: String = "‹ %s ›"
## Every picture a CheckButton draws its toggle with, all hidden: the On or Off beside it says it.
const SWITCH_ICONS: Array[StringName] = [&"checked", &"unchecked", &"checked_disabled",
		&"unchecked_disabled", &"checked_mirrored", &"unchecked_mirrored",
		&"checked_disabled_mirrored", &"unchecked_disabled_mirrored"]
const SCREEN_SHAKE_TITLE: String = "Screen shake"
## How much one press of the left or right arrow moves the screen shake.
const SCREEN_SHAKE_STEP: float = 0.1
const FLASHES_TITLE: String = "Flashes"
## How much one press of the left or right arrow moves the flashes.
const FLASHES_STEP: float = 0.1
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
const VIBRATION_STEP: float = 0.1
const CONSTANT_VIBRATION_TITLE: String = "Constant vibration"
const HOLD_TO_ESCAPE_TITLE: String = "Hold to escape"
## The crucifix's row says Hold or Toggle, as a switch says On or Off.
const CRUCIFIX_TITLE: String = "Crucifix"
const HOLD_TEXT: String = "Hold"
const TOGGLE_TEXT: String = "Toggle"
const SHOW_HIDDEN_TITLE: String = "Show hidden dangers"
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
## What the tab's Reset and the question's answer for the tab say, with the tab's name, and what
## the question's answer for every tab says.
const RESET_TAB_TEXT: String = "RESET %s"
const RESET_ALL_TEXT: String = "RESET ALL"
## R on the keyboard and Y on the controller ask to reset, from anywhere on the screen.
const RESET_ACTION: StringName = &"menu_reset"
## The actions that move the focus or act on what holds it: after the mouse left the band nowhere,
## the first of them only shows where the focus is.
const FOCUS_ACTIONS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right",
		&"ui_accept", &"ui_focus_next", &"ui_focus_prev"]
## What the question's RESET ALL answers with (custom_action).
const RESET_ALL_ANSWER: StringName = &"reset_all"
## What the question before a reset asks, with the tab's name. A second line names the custom
## bindings: RESET ALL always takes them, and on the Controls tab its own RESET does too.
const RESET_QUESTION: String = "Reset the %s tab, or every tab, to its defaults?"
const CUSTOM_CONTROLS_EITHER: String = "\nEither one resets your custom controls too."
const CUSTOM_CONTROLS_WITH_ALL: String = "\nRESET ALL resets your custom controls too."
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
const REDUCE_MOTION_DESCRIPTION: String = ("The camera cuts instead of travelling and keeps still "
		+ "in conversations. The smoke behind the answers stops.")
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
## How far the band reaches past its row, each way, across (x) and up and down (y), in px: across,
## the room its ends fade out in; up and down, more than the shader's Ragged and Softness together,
## so its torn edges never bite into the row. The shader takes it as its Margin.
@export var highlight_margin: Vector2 = Vector2(44.0, 8.0)
## How far above and below its row the mouse still picks it, in px: half the widest gap between two
## of a page's rows (20 px), so the rows' areas meet and the band never drops out between them.
## Across, the band's own width picks it.
@export_range(0.0, 40.0, 1.0, "suffix:px") var pointer_reach: float = 10.0
## How far the mouse must travel, in px, to take the band from the keys or the controller, so a
## knock on the desk never moves the selection; a click takes it at once.
@export_range(0.0, 64.0, 1.0, "suffix:px") var pointer_wake: float = 8.0
## How tall each of the two crosses beside the selected row is, in px: three quarters of the rows'
## text (32 px), the main menu's share; the same beside the tabs and the prompts, so they never
## change size as they jump.
@export_range(8.0, 64.0, 1.0, "suffix:px") var cross_height: float = 24.0
## The gap between each cross and its row, in px.
@export_range(0.0, 64.0, 1.0, "suffix:px") var cross_gap: float = 8.0
## The thin bone line along the band's foot, under a row or a button. Off since 2026-12-01: with the
## tab's underline, two white lines weighed too much on the screen, and the crosses mark the
## selection instead; kept to bring it back.
@export var band_line_shown: bool = false
## The selected tab's white underline, thicker on the tab with the focus. Off since 2026-12-01, as
## the band's line: the selected tab stands apart by its white text, and the crosses mark the focus.
@export var tab_underline_shown: bool = false:
	set(shown):
		tab_underline_shown = shown
		if is_node_ready():
			_style_the_tabs()

@export_group("Keep display")
## How long the question waits for a key before it brings back the mode or size kept before, in
## seconds; each key starts them again.
@export_range(3, 30, 1, "suffix:s") var keep_seconds: int = 10

var _sliders: Dictionary[StringName, HSlider] = {}
var _volume_texts: Dictionary[StringName, Label] = {}
var _screen_shake_slider: HSlider
var _screen_shake_text: Label
var _flashes_slider: HSlider
var _flashes_text: Label
var _vibration_slider: HSlider
var _vibration_text: Label
## The last switch of the Effects, Audio, Display and Accessibility pages, over Reset and Back, and
## the Controls page's first, the crucifix's.
var _fewer_particles_check: CheckButton
var _crucifix_check: CheckButton
var _background_sound_check: CheckButton
var _pause_unfocused_check: CheckButton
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
## Each page's last control, over Reset and Back.
var _last_controls: Dictionary[Control, Control] = {}
## Each page's section of Settings, whose options it shows.
var _sections: Dictionary[Control, String] = {}
## The tab whose page shows.
var _selected_tab: Button
## The control whose row the band is on; null while it is hidden.
var _highlighted: Control
## Where the band is drawn now, in global coordinates; empty while it is hidden.
var _highlight_rect: Rect2 = Rect2()
## The crosses beside the selected row, left and right, shown with the band.
var _left_cross: TextureRect
var _right_cross: TextureRect
## The switch whose name or word the left mouse button went down on; null otherwise.
var _clicked_switch: CheckButton
## True while the mouse was the last to move or click, after any key or button: the band then marks
## the row under the pointer, or none, rather than wherever the focus is.
var _pointing: bool = false
## How far the mouse has travelled since the keys last had the band, against Pointer Wake.
var _pointer_travel: float = 0.0
## Where the pointer was last, in global coordinates.
var _pointer_at: Vector2 = Vector2.ZERO
## Whether a mouse button was down at the pointer's last move or click.
var _pointer_held: bool = false
## Whether the pointer is in the window: once it leaves, it is on no row.
var _pointer_in_window: bool = true
## Each page and the rows the pointer picks from on it (_pointable_in).
var _pointer_rows: Dictionary[Control, Array] = {}
## The window sizes the size list holds, in its order: those that fit the screen.
var _window_sizes: Array[Vector2i] = []
## The control the focus was on when a question was asked, where it goes back once it is answered.
var _asked_from: Control
## The seconds the question has left before it goes back.
var _keep_seconds_left: int = 0
## Ticks each second of the question, in the pause too and whatever the engine's time scale.
var _keep_timer: Timer

@onready var _settings: GameSettings = get_node(SETTINGS_PATH) as GameSettings
@onready var _volumes: GridContainer = %Volumes
@onready var _window_mode_option: OptionButton = %WindowModeOption
@onready var _window_size_option: OptionButton = %WindowSizeOption
@onready var _keep_dialog: ConfirmationDialog = %KeepDisplayDialog
@onready var _vsync_check: CheckButton = %VSyncCheck
@onready var _vsync_text: Label = %VSyncValue
@onready var _fps_cap_option: OptionButton = %FpsCapOption
@onready var _display: GridContainer = %Display
@onready var _effects: GridContainer = %Effects
@onready var _accessibility: GridContainer = %Accessibility
@onready var _reset_button: Button = %ResetButton
@onready var _reset_dialog: ConfirmationDialog = %ResetDialog
@onready var _back_button: Button = %BackButton
@onready var _tabs: Container = %Tabs
@onready var _audio_tab: Button = %AudioTab
@onready var _display_tab: Button = %DisplayTab
@onready var _effects_tab: Button = %EffectsTab
@onready var _controls_tab: Button = %ControlsTab
@onready var _accessibility_tab: Button = %AccessibilityTab
@onready var _pages_box: Control = %Pages
@onready var _audio_page: Control = %AudioPage
@onready var _display_page: Control = %DisplayPage
@onready var _effects_page: Control = %EffectsPage
@onready var _accessibility_page: Control = %AccessibilityPage
## The band's look, this screen's own: the pause and the main menu each have one.
@onready var _shadow: ShaderMaterial = material as ShaderMaterial
@onready var _controls_menu: ControlsMenu = %ControlsMenu
@onready var _description: Label = %Description


func _ready() -> void:
	for bus: StringName in GameSettings.BUSES:
		_add_volume_row(bus)
	for mode: StringName in GameSettings.WINDOW_MODES:
		_window_mode_option.add_item(WINDOW_MODE_TITLES[mode])
	for fps_cap: StringName in GameSettings.FPS_CAPS:
		_fps_cap_option.add_item(_fps_cap_text(fps_cap))
	_add_switch_row(_volumes, MONO_TITLE, MONO_DESCRIPTION, _settings.is_mono_on, _settings.set_mono)
	_background_sound_check = _add_switch_row(_volumes, BACKGROUND_SOUND_TITLE,
			BACKGROUND_SOUND_DESCRIPTION, _settings.is_background_sound_on,
			_settings.set_background_sound)
	_add_effects_rows()
	var control_options: GridContainer = _controls_menu.options_grid()
	_crucifix_check = _add_switch_row(control_options, CRUCIFIX_TITLE, CRUCIFIX_DESCRIPTION,
			_settings.is_crucifix_toggle_on, _settings.set_crucifix_toggle, TOGGLE_TEXT, HOLD_TEXT)
	_add_switch_row(control_options, HOLD_TO_ESCAPE_TITLE, HOLD_TO_ESCAPE_DESCRIPTION,
			_settings.is_hold_to_escape_on, _settings.set_hold_to_escape)
	_add_vibration_row(control_options)
	_add_switch_row(control_options, CONSTANT_VIBRATION_TITLE, CONSTANT_VIBRATION_DESCRIPTION,
			_settings.is_constant_vibration_on, _settings.set_constant_vibration)
	_controls_menu.link_options()
	_show_hidden_check = _add_switch_row(_accessibility, SHOW_HIDDEN_TITLE, SHOW_HIDDEN_DESCRIPTION,
			_settings.is_show_hidden_on, _settings.set_show_hidden)
	_say_on_or_off(_vsync_check, _vsync_text)
	_switch_getters[_vsync_check] = _settings.is_vsync_on
	# As wide as a slider, so the display grid's values line up with the other grids' values.
	for list: OptionButton in [_window_mode_option, _window_size_option, _fps_cap_option]:
		list.custom_minimum_size.x = SLIDER_WIDTH
	# The display grid's rows are in the scene: its titles are the first of each row.
	for index: int in range(0, _display.get_child_count(), _display.columns):
		_titles.append(_display.get_child(index) as Label)
	_pause_unfocused_check = _add_switch_row(_display, PAUSE_UNFOCUSED_TITLE,
			PAUSE_UNFOCUSED_DESCRIPTION, _settings.is_pause_on_focus_loss_on,
			_settings.set_pause_on_focus_loss)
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
	# RESET ALL goes on the side away from Cancel, so the answers run Cancel, the tab's RESET, RESET
	# ALL: the further from Cancel, the more it resets. Cancel's side is read off the dialog itself,
	# as it follows the platform or the project's setting.
	var cancel_on_the_left: bool = (_reset_dialog.get_cancel_button().get_index()
			< _reset_dialog.get_ok_button().get_index())
	_reset_dialog.add_button(RESET_ALL_TEXT, cancel_on_the_left, RESET_ALL_ANSWER)
	_reset_dialog.custom_action.connect(_on_reset_answer)
	_reset_dialog.confirmed.connect(_on_reset_confirmed)
	_reset_dialog.canceled.connect(_end_question)
	_back_button.pressed.connect(_close)
	_descriptions[_window_mode_option] = WINDOW_MODE_DESCRIPTION
	_descriptions[_window_size_option] = WINDOW_SIZE_DESCRIPTION
	_descriptions[_vsync_check] = VSYNC_DESCRIPTION
	_descriptions[_fps_cap_option] = FPS_CAP_DESCRIPTION
	_pages = {_audio_tab: _audio_page, _display_tab: _display_page, _effects_tab: _effects_page,
			_controls_tab: _controls_menu, _accessibility_tab: _accessibility_page}
	_first_controls = {_audio_page: _sliders[GameSettings.BUSES[0]],
			_display_page: _window_mode_option, _effects_page: _screen_shake_slider,
			_controls_menu: _crucifix_check, _accessibility_page: _show_hidden_check}
	_last_controls = {_audio_page: _background_sound_check, _display_page: _pause_unfocused_check,
			_effects_page: _fewer_particles_check, _controls_menu: _controls_menu.last_control(),
			_accessibility_page: _show_hidden_check}
	_sections = {_audio_page: GameSettings.SECTION_AUDIO, _display_page: GameSettings.SECTION_DISPLAY,
			_effects_page: GameSettings.SECTION_EFFECTS, _controls_menu: GameSettings.SECTION_CONTROLS,
			_accessibility_page: GameSettings.SECTION_ACCESSIBILITY}
	for tab: Button in _pages:
		tab.focus_entered.connect(_select_tab.bind(tab))
		# No mouse button presses a tab: a click only gives it the focus, which selects it, as the
		# arrows do, and Enter or A press it to go into the page.
		tab.button_mask = 0
		tab.pressed.connect(_enter_page)
	_link_the_tabs()
	_style_the_tabs()
	_left_cross = MenuCrosses.new_cross(false)
	_right_cross = MenuCrosses.new_cross(true)
	add_child(_left_cross)
	add_child(_right_cross)
	# Across the bar's gap, Godot's pick by position misses the other prompt.
	_reset_button.focus_neighbor_right = _reset_button.get_path_to(_back_button)
	_back_button.focus_neighbor_left = _back_button.get_path_to(_reset_button)
	_description.custom_minimum_size.y = _description_room()
	_size_the_pages()
	for tab: Button in _pages:
		_pointer_rows[_pages[tab]] = _pointable_in(_pages[tab])
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	get_window().mouse_exited.connect(_on_pointer_left_window)


## The band behind the selected row follows it, also as the layout moves, in place at once: it
## disappears from the row the selection leaves and appears on the one it reaches. With the mouse,
## the row under the pointer is the selected one, checked each frame, as a page can change under a
## pointer that stands still.
func _process(_delta: float) -> void:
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


## The band, drawn by the screen itself: a container draws before its children, so the band sits
## behind the rows' text. The screen's material (menu_row_shadow.gdshader) gives it its look, and
## only to it: children do not take their parent's material. The shader is told the band's size and
## margin, in px, to cut its edges and fade its ends the same however wide the row is, and whether
## to draw the line at its foot: only with Band Line Shown on, and never under a tab.
func _draw() -> void:
	if _highlighted == null:
		return
	var band: Rect2 = get_global_transform().affine_inverse() * _highlight_rect
	_shadow.set_shader_parameter(&"size", band.size)
	_shadow.set_shader_parameter(&"margin", highlight_margin)
	var on_a_tab: bool = _highlighted is Button and _pages.has(_highlighted as Button)
	_shadow.set_shader_parameter(&"line_shown", band_line_shown and not on_a_tab)
	draw_rect(band, Color.WHITE)


## The mouse and the keys take turns at the band: a click, or a move of Pointer Wake px, hands it to
## the pointer (_row_under), and any key or button press hands it back to the focus. If the mouse
## had left the band nowhere, an arrow, Enter, A or the D-pad only brings it back, and stops there.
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


## Esc or B close the screen from any tab while it shows, and the event stops here: in the pause,
## that Esc goes back to the pause instead of resuming the game. L1 and R1 go to the tab before or
## after, from anywhere on the screen, round from the last to the first, with the focus on that tab.
## R and Y ask to reset the tab from anywhere on the screen, as its Reset does; with no focus, the
## focus comes back to Reset after. An action waiting
## for a key in the Controls tab takes every key and button first.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(&"ui_cancel"):
		_close()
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


## Shows the screen with what Settings holds, on Audio with its tab selected. The pages are measured
## again, as what they show may have grown since the screen was last open.
func open() -> void:
	_show_settings()
	_select_tab(_audio_tab)
	_size_the_pages()
	_hand_band_to_keys()
	show()
	_audio_tab.grab_focus()


## Where the band is drawn now, in global coordinates; empty while it is hidden.
func highlight_rect() -> Rect2:
	return _highlight_rect if _highlighted != null else Rect2()


## Where the crosses beside the selected row are, in global coordinates, the left one first; none
## while they are hidden.
func cross_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if _left_cross.visible:
		rects.append_array([_left_cross.get_global_rect(), _right_cross.get_global_rect()])
	return rects


func _close() -> void:
	_controls_menu.close()
	_hand_band_to_keys()
	_hide_highlight()
	hide()
	closed.emit()


## With Tab Underline Shown off, every tab takes the plain tab's look in each of its states, so the
## theme's underlines never draw and only the text's colour tells the selected tab; on, the theme's
## own looks come back. The plain look keeps the same room around the text, so nothing moves.
func _style_the_tabs() -> void:
	var plain: StyleBox = get_theme_stylebox(&"normal", TAB)
	for tab: Button in _pages:
		for style: StringName in TAB_STYLES:
			if tab_underline_shown:
				tab.remove_theme_stylebox_override(style)
			else:
				tab.add_theme_stylebox_override(style, plain)


## Shows tab's page, and only it, marks tab as the selected one, names it on the Reset, and points
## the way down from the tabs into the page, the way up from its first row back to tab, and the way
## up from Reset and Back to its last row.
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
	for prompt: Button in [_reset_button, _back_button]:
		prompt.focus_neighbor_top = prompt.get_path_to(last)
	_reset_button.text = RESET_TAB_TEXT % tab.text
	_description.text = ""


## Enter or A on a tab goes into its page, onto its first control.
func _enter_page() -> void:
	_first_controls[_pages[_selected_tab]].grab_focus()


## Left and right on a tab go to the tab beside it, and round from the last to the first. Each way is
## set: where none is, Godot picks the nearest control that way, and from Controls that is the
## profile list under the tabs.
func _link_the_tabs() -> void:
	var count: int = _tabs.get_child_count()
	for index: int in count:
		var tab: Control = _tabs.get_child(index) as Control
		tab.focus_neighbor_left = tab.get_path_to(_tabs.get_child((index - 1 + count) % count))
		tab.focus_neighbor_right = tab.get_path_to(_tabs.get_child((index + 1) % count))


## The pages take the tallest one's height, so the screen never moves as the tabs change.
func _size_the_pages() -> void:
	var tallest: float = 0.0
	for tab: Button in _pages:
		tallest = maxf(tallest, _pages[tab].get_combined_minimum_size().y)
	_pages_box.custom_minimum_size.y = tallest


## The height of Description Lines lines of the description, so the screen never moves as it changes:
## the lines, the theme's spacing between wrapped lines and the label's own margins.
func _description_room() -> float:
	return (_description.get_line_height() * DESCRIPTION_LINES
			+ _description.get_theme_constant(&"line_spacing") * (DESCRIPTION_LINES - 1)
			+ _description.get_theme_stylebox(&"normal").get_minimum_size().y)


## The selected control's description, and the band behind it with the screen's own crosses, the
## screen's mark of the selection (the menu's crosses stay out of it). With the mouse, the pointer
## places them instead (_mark_pointed).
func _on_focus_changed(control: Control) -> void:
	if not is_ancestor_of(control) or _pointing:
		return
	_description.text = _descriptions.get(control, "")
	_highlighted = control


## The band back on the focus, with the control's own focus look, once the mouse left it nowhere;
## with no focus on the screen, on the selected tab.
func _show_the_focus() -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == null or not is_ancestor_of(focused):
		focused = _selected_tab
	focused.grab_focus()
	_highlighted = focused
	_description.text = _descriptions.get(focused, "")


## The band onto control's row, the row under the pointer, or away with null, and the description
## with it. control takes the focus with its focus look hidden, so the keys go on from it while the
## band is the only mark.
func _mark_pointed(control: Control) -> void:
	if control == _highlighted:
		return
	if control == null:
		_hide_highlight()
		_description.text = ""
		return
	if not control.has_focus():
		control.grab_focus(true)
	_highlighted = control
	_description.text = _descriptions.get(control, "")


## Whether the pointer may move the band now: not while a mouse button is down (a slider being
## dragged), nor when it may not act on the rows at all.
func _picks_by_pointer() -> bool:
	return not _pointer_held and _pointer_acts_on_rows()


## Whether the pointer may act on the rows now: not while the screen is hidden, a question or a list
## is open, or an action waits for a key.
func _pointer_acts_on_rows() -> bool:
	if (not is_visible_in_tree() or _keep_dialog.visible or _reset_dialog.visible
			or _controls_menu.is_waiting_for_a_key()):
		return false
	var list: OptionButton = get_viewport().gui_get_focus_owner() as OptionButton
	return list == null or not list.get_popup().visible


## A click on a switch's name or word switches it, as a click on the switch does: the left button
## goes down there and comes up on the same switch's name or word. The switch is pressed as by a
## click too, so it sounds as a switch (MenuFeedback listens to pressed). A half of a click on a
## switch's name or word goes no further. A click that comes up elsewhere, on another switch's
## name, or between two rows, switches nothing.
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


## The switch on the shown page whose name or word is at at, in global coordinates; null if none, or
## while the pointer may not act on the rows. A switch's name is the cell before it in its
## grid's row.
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


## The control whose row is at at, in global coordinates, among the shown page's rows: within the
## band's width across, or only the control's own for the tabs, Reset and Back, which sit side by
## side, and Pointer Reach up and down; the nearest where two reach; null on no row. A tab counts
## only while it holds the focus, so pointing at one never selects it.
func _row_under(at: Vector2) -> Control:
	var nearest: Control = null
	var nearest_distance: float = INF
	var focused: Control = get_viewport().gui_get_focus_owner()
	for control: Control in _pointer_rows[_pages[_selected_tab]]:
		if not control.is_visible_in_tree() or control.focus_mode == Control.FOCUS_NONE:
			continue
		if control is Button and _pages.has(control) and control != focused:
			continue
		var row: Rect2 = _row_rect(control)
		var across: float = highlight_margin.x if _pages_box.is_ancestor_of(control) else 0.0
		var reach: Rect2 = row.grow_individual(across, pointer_reach, across, pointer_reach)
		if not reach.has_point(at):
			continue
		var distance: float = at.distance_to(at.clamp(row.position, row.end))
		if distance < nearest_distance:
			nearest = control
			nearest_distance = distance
	return nearest


## The rows the pointer picks from on page: its controls that can take the focus, then the tabs,
## Reset and Back.
func _pointable_in(page: Control) -> Array[Control]:
	var rows: Array[Control] = []
	for node: Node in page.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if control.focus_mode != Control.FOCUS_NONE:
			rows.append(control)
	for tab: Button in _pages:
		rows.append(tab)
	rows.append(_reset_button)
	rows.append(_back_button)
	return rows


## Out of the window, the pointer is on no row, and the band goes.
func _on_pointer_left_window() -> void:
	_pointer_in_window = false


## The keys and the controller have the band again: it marks the focus until the mouse is clicked or
## travels Pointer Wake px.
func _hand_band_to_keys() -> void:
	_pointing = false
	_pointer_travel = 0.0


func _hide_highlight() -> void:
	_highlighted = null
	_highlight_rect = Rect2()
	_left_cross.hide()
	_right_cross.hide()
	queue_redraw()


## The crosses on each side of the selected row, level with its middle, Cross Gap px off it and
## Cross Height px tall, the right one mirrored, as the main menu marks an option; they jump with
## the band.
func _place_crosses() -> void:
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


## What the crosses stand beside for control, in global coordinates: on a tab, all the tabs, from
## the first to the last, as the selected tab, the white one, is the one with the focus; on Reset or
## Back, its prompt, the key and the word, so no cross covers the key; otherwise the band's row.
## The tabs' own rects count, not their box's, which may be wider than they are.
func _cross_row(control: Control) -> Rect2:
	var parts: Array[Control] = []
	if control is Button and _pages.has(control as Button):
		parts.assign(_pages.keys())
	elif control == _reset_button or control == _back_button:
		for part: Node in control.get_parent().get_children():
			if part is Control and (part as Control).visible:
				parts.append(part as Control)
	else:
		return _row_rect(control)
	var row: Rect2 = control.get_global_rect()
	for part: Control in parts:
		row = row.merge(part.get_global_rect())
	return row


## The rect the band covers for control, in global coordinates: a grid's whole row, the Controls
## tab's profile row, or the control alone, as a tab, Reset or Back.
func _row_rect(control: Control) -> Rect2:
	var row_box: Control = control.get_parent() as Control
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


## The effects' rows: the screen shake's and the flashes', each a slider and its strength in %, then
## the switches.
func _add_effects_rows() -> void:
	_screen_shake_slider = _new_slider(SCREEN_SHAKE_STEP)
	_screen_shake_slider.value_changed.connect(_on_screen_shake_changed)
	_screen_shake_text = _new_row_text()
	_add_row(_effects, SCREEN_SHAKE_TITLE, SCREEN_SHAKE_DESCRIPTION, _screen_shake_slider,
			_screen_shake_text)
	_flashes_slider = _new_slider(FLASHES_STEP)
	_flashes_slider.value_changed.connect(_on_flashes_changed)
	_flashes_text = _new_row_text()
	_add_row(_effects, FLASHES_TITLE, FLASHES_DESCRIPTION, _flashes_slider, _flashes_text)
	_add_switch_row(_effects, MOTION_BLUR_TITLE, MOTION_BLUR_DESCRIPTION, _settings.is_motion_blur_on,
			_settings.set_motion_blur)
	_add_switch_row(_effects, REDUCE_MOTION_TITLE, REDUCE_MOTION_DESCRIPTION,
			_settings.is_reduce_motion_on, _settings.set_reduce_motion)
	_add_switch_row(_effects, CINEMATIC_BARS_TITLE, CINEMATIC_BARS_DESCRIPTION,
			_settings.is_cinematic_bars_on, _settings.set_cinematic_bars)
	_add_switch_row(_effects, BACKGROUND_MOTION_TITLE, BACKGROUND_MOTION_DESCRIPTION,
			_settings.is_background_motion_on, _settings.set_background_motion)
	_fewer_particles_check = _add_switch_row(_effects, FEWER_PARTICLES_TITLE,
			FEWER_PARTICLES_DESCRIPTION, _settings.is_reduced_particles_on,
			_settings.set_reduced_particles)


## The vibration's row of grid, the Controls tab's options: its name, its slider and its strength
## in %.
func _add_vibration_row(grid: GridContainer) -> void:
	_vibration_slider = _new_slider(VIBRATION_STEP)
	_vibration_slider.value_changed.connect(_on_vibration_changed)
	_vibration_slider.drag_started.connect(_on_vibration_drag_started)
	_vibration_slider.drag_ended.connect(_on_vibration_drag_ended)
	_vibration_slider.visibility_changed.connect(_on_vibration_visibility_changed)
	_vibration_text = _new_row_text()
	_add_row(grid, VIBRATION_TITLE, VIBRATION_DESCRIPTION, _vibration_slider, _vibration_text)


## A switch's row of grid: its name, the switch and On or Off, or on_text or off_text where the
## words say more, as the crucifix's Toggle and Hold. The switch hands each change to setter, and
## shows what getter returns whenever the screen shows what Settings holds.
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


## From now on, value_text says whether switch is on, as the player switches it. The On or Off is
## the switch's only look: its toggle picture is hidden, and the switch is as wide as a slider, so
## the words line up with the other rows' values and a click where a slider would be switches it, as
## A or Enter on the row does. The word sits between arrows, as a choice, and left or right on the
## row switches it too. on_text and off_text are the words, On and Off unless the row says more.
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


## A row of grid: a title with title_text, then control and value_text; while control is selected,
## the page's line shows description.
func _add_row(grid: GridContainer, title_text: String, description: String, control: Control,
		value_text: Label) -> void:
	var title: Label = _new_row_text()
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


## Each grid sizes its own columns, so the titles all take the widest one's width, and the sliders
## and switches of the volumes, the display and the accessibility options line up.
func _line_up_titles() -> void:
	var widest: float = 0.0
	for title: Label in _titles:
		widest = maxf(widest, title.get_minimum_size().x)
	for title: Label in _titles:
		title.custom_minimum_size.x = widest


## A slider from 0 to 1, as wide as the others and as tall as its row, so a click anywhere up the
## row takes it; Godot still draws its track across its middle.
func _new_slider(step: float) -> HSlider:
	var slider: HSlider = HSlider.new()
	slider.max_value = 1.0
	slider.step = step
	slider.custom_minimum_size.x = SLIDER_WIDTH
	slider.size_flags_vertical = Control.SIZE_FILL
	return slider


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
	_vibration_slider.set_value_no_signal(_settings.get_vibration())
	_show_vibration()
	for switch: CheckButton in _switch_getters:
		switch.set_pressed_no_signal(_switch_getters[switch].call())
		_show_switch(switch)


## Sets the display page's lists to what Settings holds: the mode; the window sizes that fit the
## screen the game is on, with the one the window takes selected, disabled in full screen, where the
## line says so; and the frame rate cap, with this screen's rate in its item.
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


## Hands the strength to Settings, shows it and, unless the mouse is still dragging, plays a hit's
## pulse at it on the controller in use: a press of a direction on the controller plays it at once.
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


## Hidden mid-drag, as when the screen closes, the slider drops the drag without ending it, so the
## drag is over here too, and the next change plays the sample.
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


## Any key or button on the question starts its seconds again: a player who is there to press one
## can see the screen.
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


## Cancel, Esc or B on a reset's question, or a question about the window answered: the page shows
## what the window has now, and the focus is back where it was when the question was asked.
func _end_question() -> void:
	_keep_timer.stop()
	_show_display()
	# The answer may have come from the keys, which the question's window takes, and the window may
	# have changed size, so the pointer's last spot no longer says anything: the band goes back to
	# the focus.
	_hand_band_to_keys()
	if _asked_from != null:
		_asked_from.grab_focus()


## Asks whether to reset the selected tab, its RESET, or every tab, RESET ALL, with Cancel selected;
## the question has no time limit. from, where the focus was, gets it back once it is answered.
func _ask_to_reset(from: Control) -> void:
	_asked_from = from
	var custom_controls: String = (CUSTOM_CONTROLS_EITHER if _pages[_selected_tab] == _controls_menu
			else CUSTOM_CONTROLS_WITH_ALL)
	_reset_dialog.dialog_text = RESET_QUESTION % _selected_tab.text.capitalize() + custom_controls
	_reset_dialog.ok_button_text = RESET_TAB_TEXT % _selected_tab.text
	_reset_dialog.popup_centered()
	_reset_dialog.get_cancel_button().grab_focus()


## The question's RESET ALL: it shuts the question, as its other answers do, and resets every tab.
func _on_reset_answer(answer: StringName) -> void:
	if answer != RESET_ALL_ANSWER:
		return
	_reset_dialog.hide()
	_reset(true)


## The question's RESET for the tab.
func _on_reset_confirmed() -> void:
	_reset(false)


## The selected tab's options, or every tab's, back to their defaults, the custom bindings too with
## the controls, and shown. A display mode or window size it changes is only tried, and asked about
## next, as one picked from its list is; one the screen does not show, as the size in full screen,
## is kept at once, as no player could answer for it.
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


## Whether the window shows something new since it had mode_before and, fitted to the screen,
## size_before: a new mode or, in a window, a new size.
func _window_looks_new(mode_before: StringName, size_before: Vector2i) -> bool:
	return (_settings.get_window_mode() != mode_before
			or (not _settings.is_fullscreen() and _settings.get_fitted_window_size() != size_before))


## The options page shows, by Settings' section and key: every one of its section, as each tab
## shows its section's options and only them.
func _options_on(page: Control) -> Dictionary[String, PackedStringArray]:
	var section: String = _sections[page]
	var shown: Dictionary[String, PackedStringArray] = {}
	shown[section] = PackedStringArray(GameSettings.OPTIONS[section].keys())
	return shown
