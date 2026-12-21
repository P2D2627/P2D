class_name GameSettings
extends Node

## The player's options: the volume of each audio bus, the window's mode and size, V-Sync.

## An option's value changed, by its section and key in OPTIONS: from its setter, a reset or a discard.
signal option_changed(section: String, key: String)
signal draft_changed

## What an option accepts, from the file or from its setter: a bool, a number put into 0 to 1.
enum Accepts { BOOL, UNIT, ONE_OF }

## The audio buses with a volume option, in the order the options show them.
const BUSES: Array[StringName] = [&"Master", &"Music", &"SFX", &"Ambience", &"UI"]
## The bus every sound reaches last, which mono and the sound in the background act on.
const MASTER_BUS: StringName = &"Master"
## The name of the mono effect on the Master bus.
const MONO_EFFECT_NAME: String = "Mono"
## The frame rate caps on offer, by the id the file keeps, in the order the options list them.
const FPS_CAP_NONE: StringName = &"none"
const FPS_CAP_DISPLAY_RATE: StringName = &"display_rate"
const FPS_CAPS: Array[StringName] = [FPS_CAP_NONE, FPS_CAP_DISPLAY_RATE, &"30", &"60", &"120",
		&"240"]
## The display's rate when the screen does not say it (the DisplayServer gives -1).
const FALLBACK_DISPLAY_RATE: int = 60
## Written to the file.
const FILE_VERSION: int = 2
## The axis of an action no profile changes: Look Down always has the right stick, besides its remaps.
const FIXED_AXES: Dictionary[StringName, int] = {&"look_down": JOY_AXIS_RIGHT_Y}
## The action whose custom bindings an old file keeps under another name, by that name.
const RENAMED_ACTIONS: Dictionary[String, String] = {"move_down": "look_down"}
const DEFAULT_PATH: String = "user://settings.cfg"
## How the game fills the screen, by the id the file keeps: exclusive full screen.
const WINDOW_EXCLUSIVE: StringName = &"exclusive"
const WINDOW_BORDERLESS: StringName = &"borderless"
const WINDOW_WINDOWED: StringName = &"windowed"
const WINDOW_MODES: Dictionary[StringName, Window.Mode] = {
	WINDOW_EXCLUSIVE: Window.MODE_EXCLUSIVE_FULLSCREEN,
	WINDOW_BORDERLESS: Window.MODE_FULLSCREEN,
	WINDOW_WINDOWED: Window.MODE_WINDOWED,
}
const DEFAULT_WINDOW_MODE: StringName = WINDOW_EXCLUSIVE
## The window's sizes on offer, 16:9 like the 1920×1080 viewport, from the smallest up.
const WINDOW_SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900),
		Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3200, 1800), Vector2i(3840, 2160)]
## The biggest on offer, so that a window nobody chose is the biggest that fits the screen.
const DEFAULT_WINDOW_SIZE: Vector2i = Vector2i(3840, 2160)
## The frame Windows 11 draws round a window, its title bar and borders, at 96 dpi.
const FALLBACK_WINDOW_FRAME: Vector2i = Vector2i(16, 39)
const BASE_DPI: int = 96
## Linear volume: 0 is silent and 1 is the bus at its mix, the volume the bus layout gives it.
const DEFAULT_VOLUME: float = 1.0
## Where the mix is read from when the project does not name its own bus layout.
const DEFAULT_BUS_LAYOUT: String = "res://default_bus_layout.tres"
const DEFAULT_VSYNC: bool = true
const DEFAULT_FPS_CAP: StringName = FPS_CAP_NONE
## How strong the screen shake is: 0 turns it off and 1 is the full shake (CameraShake).
const DEFAULT_SCREEN_SHAKE: float = 1.0
## How bright the flashes are: the lightning's light on the sky and a death's white flash.
const DEFAULT_FLASHES: float = 1.0
## Whether the camera's moves in the cutscenes blur.
const DEFAULT_MOTION_BLUR: bool = true
## Whether the camera keeps still in a conversation and the bars fade in instead of sliding.
const DEFAULT_REDUCE_MOTION: bool = false
## Whether black bars frame a conversation.
const DEFAULT_CINEMATIC_BARS: bool = true
## Whether what moves on its own behind the play and the menus moves: the menus' figure, fire.
const DEFAULT_BACKGROUND_MOTION: bool = true
## Whether the particles' emitters give half as many.
const DEFAULT_REDUCED_PARTICLES: bool = false
## The share of its particles an emitter keeps with Fewer particles on.
const REDUCED_PARTICLES_SHARE: float = 0.5
## Whether the sound plays in mono, every bus mixed to one channel in both ears.
const DEFAULT_MONO: bool = false
## Whether the sound goes on while the window has lost the focus.
const DEFAULT_BACKGROUND_SOUND: bool = true
## Whether the game pauses when the window loses the focus.
const DEFAULT_PAUSE_ON_FOCUS_LOSS: bool = true
## How strong the controller's vibration is: 0 turns it off and 1 is the full vibration.
const DEFAULT_VIBRATION: float = 1.0
## Whether the controller also vibrates while a state lasts.
const DEFAULT_CONSTANT_VIBRATION: bool = true
## Whether holding Jump breaks the man free of a grab, instead of pressing it again and again.
const DEFAULT_HOLD_TO_ESCAPE: bool = false
## Whether a tap of Crucifix raises the crucifix and the next tap lowers it (Crucifix).
const DEFAULT_CRUCIFIX_TOGGLE: bool = false
## Whether the demons and the spikes are drawn even where the man does not see them (SightReveal).
const DEFAULT_SHOW_HIDDEN: bool = false
const BRIGHTNESS_KEY: String = "brightness"
const DEFAULT_BRIGHTNESS: float = 0.5
const DARKEST_AMBIENT: float = 0.2
const BRIGHTEST_AMBIENT: float = 0.5
const DEFAULT_AMBIENT: float = DARKEST_AMBIENT + (BRIGHTEST_AMBIENT - DARKEST_AMBIENT) * DEFAULT_BRIGHTNESS
const LEVEL_TINT: Color = Color(1.0, 0.68, 1.0)
const TEXT_SIZE_KEY: String = "text_size"
const TEXT_SIZES: Array[float] = [1.0, 1.25, 1.4]
const DEFAULT_TEXT_SIZE: float = 1.0
## How the prompts draw a gamepad's buttons: AUTO from the pad's own name (LastDevice).
const PAD_BUTTONS_AUTO: StringName = &"auto"
const PAD_BUTTONS_XBOX: StringName = &"xbox"
const PAD_BUTTONS_PLAYSTATION: StringName = &"playstation"
const PAD_BUTTONS_NINTENDO: StringName = &"nintendo"
const PAD_BUTTONS_STEAM_DECK: StringName = &"steam_deck"
const PAD_BUTTONS: Dictionary[StringName, String] = {
	PAD_BUTTONS_AUTO: "Automatic",
	PAD_BUTTONS_XBOX: "Xbox",
	PAD_BUTTONS_PLAYSTATION: "PlayStation",
	PAD_BUTTONS_NINTENDO: "Nintendo Switch",
	PAD_BUTTONS_STEAM_DECK: "Steam Deck",
}
const DEFAULT_PAD_BUTTONS: StringName = PAD_BUTTONS_AUTO

## The file's sections: one per tab of the options menu.
const SECTION_AUDIO: String = "audio"
const SECTION_DISPLAY: String = "display"
const SECTION_EFFECTS: String = "effects"
const SECTION_CONTROLS: String = "controls"
const SECTION_ACCESSIBILITY: String = "accessibility"
const SECTION_BINDINGS: String = "bindings"
const SECTION_META: String = "meta"
## Every option but the custom bindings, by section and key as the file keeps them.
const OPTIONS: Dictionary[String, Dictionary] = {
	SECTION_AUDIO: {
		"Master": {"default": DEFAULT_VOLUME, "accepts": Accepts.UNIT},
		"Music": {"default": DEFAULT_VOLUME, "accepts": Accepts.UNIT},
		"SFX": {"default": DEFAULT_VOLUME, "accepts": Accepts.UNIT},
		"Ambience": {"default": DEFAULT_VOLUME, "accepts": Accepts.UNIT},
		"UI": {"default": DEFAULT_VOLUME, "accepts": Accepts.UNIT},
		"mono": {"default": DEFAULT_MONO, "accepts": Accepts.BOOL},
		"background_sound": {"default": DEFAULT_BACKGROUND_SOUND, "accepts": Accepts.BOOL},
	},
	SECTION_DISPLAY: {
		"window_mode": {"default": DEFAULT_WINDOW_MODE, "accepts": Accepts.ONE_OF,
				"of": WINDOW_MODES},
		"window_size": {"default": DEFAULT_WINDOW_SIZE, "accepts": Accepts.ONE_OF,
				"of": WINDOW_SIZES},
		"vsync": {"default": DEFAULT_VSYNC, "accepts": Accepts.BOOL},
		"fps_cap": {"default": DEFAULT_FPS_CAP, "accepts": Accepts.ONE_OF, "of": FPS_CAPS},
		"pause_on_focus_loss": {"default": DEFAULT_PAUSE_ON_FOCUS_LOSS, "accepts": Accepts.BOOL},
		BRIGHTNESS_KEY: {"default": DEFAULT_BRIGHTNESS, "accepts": Accepts.UNIT},
	},
	SECTION_EFFECTS: {
		"screen_shake": {"default": DEFAULT_SCREEN_SHAKE, "accepts": Accepts.UNIT},
		"flashes": {"default": DEFAULT_FLASHES, "accepts": Accepts.UNIT},
		"motion_blur": {"default": DEFAULT_MOTION_BLUR, "accepts": Accepts.BOOL},
		"reduce_motion": {"default": DEFAULT_REDUCE_MOTION, "accepts": Accepts.BOOL},
		"cinematic_bars": {"default": DEFAULT_CINEMATIC_BARS, "accepts": Accepts.BOOL},
		"background_motion": {"default": DEFAULT_BACKGROUND_MOTION, "accepts": Accepts.BOOL},
		"reduced_particles": {"default": DEFAULT_REDUCED_PARTICLES, "accepts": Accepts.BOOL},
	},
	SECTION_CONTROLS: {
		"profile": {"default": InputProfiles.DEFAULT_PROFILE, "accepts": Accepts.ONE_OF,
				"of": InputProfiles.PROFILES},
		"pad_buttons": {"default": DEFAULT_PAD_BUTTONS, "accepts": Accepts.ONE_OF,
				"of": PAD_BUTTONS},
		"vibration": {"default": DEFAULT_VIBRATION, "accepts": Accepts.UNIT},
		"constant_vibration": {"default": DEFAULT_CONSTANT_VIBRATION, "accepts": Accepts.BOOL},
		"hold_to_escape": {"default": DEFAULT_HOLD_TO_ESCAPE, "accepts": Accepts.BOOL},
		"crucifix_toggle": {"default": DEFAULT_CRUCIFIX_TOGGLE, "accepts": Accepts.BOOL},
	},
	SECTION_ACCESSIBILITY: {
		TEXT_SIZE_KEY: {"default": DEFAULT_TEXT_SIZE, "accepts": Accepts.ONE_OF, "of": TEXT_SIZES},
		"show_hidden": {"default": DEFAULT_SHOW_HIDDEN, "accepts": Accepts.BOOL},
	},
}
## The options version 1 kept in another section, by key, with that section.
const MOVED_FROM_V1: Dictionary[String, String] = {
	"screen_shake": "accessibility",
	"vibration": "accessibility",
	"constant_vibration": "accessibility",
	"hold_to_escape": "accessibility",
	"profile": "input",
	"pad_buttons": "input",
}
## Version 1's section of the custom bindings, which version 2 calls bindings.
const V1_BINDINGS_SECTION: String = "input_custom"
const V1_FULLSCREEN_KEY: String = "fullscreen"
## Version 1 kept the frame rate cap as a number, 0 for no cap; version 2 keeps its id.
const FPS_CAP_KEY: String = "fps_cap"

## True only in the tests, set by tests/support/base_test.gd before the autoload is ready.
static var ignore_player_file: bool = false

## The file the options are kept in; empty keeps them in memory only.
var path: String = DEFAULT_PATH

## The options chosen, as the file keeps them: only those that differ from their default.
var _choices: ConfigFile = ConfigFile.new()
## The version the file is saved with: this one's, or a newer file's own.
var _file_version: int = FILE_VERSION
## What the window shows: the mode and size kept in _choices.
var _window_mode: StringName = DEFAULT_WINDOW_MODE
var _window_size: Vector2i = DEFAULT_WINDOW_SIZE
## Whether the window has lost the focus, as the engine last said.
var _unfocused: bool = false
## The default profile's bindings, by action.
var _default_bindings: Dictionary[StringName, PackedStringArray] = \
		InputProfiles.preset(InputProfiles.DEFAULT_PROFILE)
## Each bus's volume in the bus layout, in dB, by name: the mix the volume options scale.
var _mix_db: Dictionary[StringName, float] = {}
var _hushes_db: Dictionary[StringName, float] = {}
var _drafting: bool = false
var _saved: ConfigFile = null


func _ready() -> void:
	if ignore_player_file and path == DEFAULT_PATH:
		path = ""
	load_from_file()


## The engine tells every node when the window loses the focus and gets it back.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_unfocused = what == NOTIFICATION_APPLICATION_FOCUS_OUT
		_apply_background_sound()


func get_volume(bus: StringName) -> float:
	if bus not in BUSES:
		return DEFAULT_VOLUME
	return _value(SECTION_AUDIO, bus)


func set_volume(bus: StringName, volume: float) -> void:
	if bus not in BUSES:
		push_error("Settings: %s is not a bus with a volume option." % bus)
		return
	_choose(SECTION_AUDIO, bus, _valid_volume(volume))
	_apply_volume(bus)


func hush(bus: StringName, by_db: float) -> void:
	if _hushes_db.get(bus, 0.0) == by_db:
		return
	_hushes_db[bus] = by_db
	_apply_volume(bus)


## The window's mode, one of WINDOW_MODES: the kept one, or the one being tried.
func get_window_mode() -> StringName:
	return _window_mode


## The window's size as chosen, one of WINDOW_SIZES, kept or being tried.
func get_window_size() -> Vector2i:
	return _window_size


## Whether the game takes the whole screen, exclusive or borderless; a mode being tried counts.
func is_fullscreen() -> bool:
	return _window_mode != WINDOW_WINDOWED


## The window's sizes on offer for the screen the game is on: those that, with the window's frame.
func get_window_sizes_on_offer() -> Array[Vector2i]:
	return window_sizes_that_fit(_screen_room(), _window_frame())


## The size the window takes for the chosen one on the screen the game is on (fit_window_size).
func get_fitted_window_size() -> Vector2i:
	return fit_window_size(_window_size, _screen_room(), _window_frame())


## Shows the window in mode without saving it: keep_window keeps it, revert_window goes back.
func preview_window_mode(mode: StringName) -> void:
	if mode not in WINDOW_MODES:
		push_error("Settings: %s is not a window mode." % mode)
		return
	_window_mode = mode
	_apply_window()


## Shows the window at window_size, fitted to the screen, without saving it.
func preview_window_size(window_size: Vector2i) -> void:
	if window_size not in WINDOW_SIZES:
		push_error("Settings: %s is not a window size on offer." % window_size)
		return
	_window_size = window_size
	_apply_window()


## Whether the window shows a mode or a size not yet kept.
func is_window_pending() -> bool:
	return (_window_mode != StringName(_value(SECTION_DISPLAY, "window_mode"))
			or _window_size != _value(SECTION_DISPLAY, "window_size"))


## Keeps the mode and size being tried: saved, or in the draft while one is open.
func keep_window() -> void:
	_set_choice(SECTION_DISPLAY, "window_mode", String(_window_mode))
	_set_choice(SECTION_DISPLAY, "window_size", _window_size)
	_store()


## Brings back the mode and size kept before, and shows them.
func revert_window() -> void:
	_take_window_from_choices()
	_apply_window()


func is_vsync_on() -> bool:
	return _value(SECTION_DISPLAY, "vsync")


func set_vsync(vsync: bool) -> void:
	_choose(SECTION_DISPLAY, "vsync", vsync)
	_apply_vsync()


## The frame rate cap's id, one of FPS_CAPS.
func get_fps_cap() -> StringName:
	return StringName(_value(SECTION_DISPLAY, FPS_CAP_KEY))


## A cap not on offer gives the default, no cap.
func set_fps_cap(fps_cap: StringName) -> void:
	_choose(SECTION_DISPLAY, FPS_CAP_KEY, String(fps_cap) if fps_cap in FPS_CAPS else null)
	_apply_fps_cap()


## The refresh rate of the screen the game is on, in whole frames a second.
func get_display_rate() -> int:
	return fps_cap_frames(FPS_CAP_DISPLAY_RATE, _refresh_rate())


## The frames a second the cap lets the engine draw, 0 for no cap, as Engine.max_fps takes them.
func get_max_fps() -> int:
	return fps_cap_frames(get_fps_cap(), _refresh_rate())


func get_screen_shake() -> float:
	return _value(SECTION_EFFECTS, "screen_shake")


## Nothing to apply: the camera's shake reads the option each frame.
func set_screen_shake(strength: float) -> void:
	_choose(SECTION_EFFECTS, "screen_shake", _valid_strength(strength, DEFAULT_SCREEN_SHAKE))


func get_flashes() -> float:
	return _value(SECTION_EFFECTS, "flashes")


## Nothing to apply: the lightning's light and a death's flash read the option as they light.
func set_flashes(strength: float) -> void:
	_choose(SECTION_EFFECTS, "flashes", _valid_strength(strength, DEFAULT_FLASHES))


func is_motion_blur_on() -> bool:
	return _value(SECTION_EFFECTS, "motion_blur")


## Nothing to apply: the camera reads the option each time it blurs.
func set_motion_blur(on: bool) -> void:
	_choose(SECTION_EFFECTS, "motion_blur", on)


func is_reduce_motion_on() -> bool:
	return _value(SECTION_EFFECTS, "reduce_motion")


## Nothing to apply: the menus' marks and the answers' mist read the option as they move.
func set_reduce_motion(on: bool) -> void:
	_choose(SECTION_EFFECTS, "reduce_motion", on)


func is_cinematic_bars_on() -> bool:
	return _value(SECTION_EFFECTS, "cinematic_bars")


## Nothing to apply: a conversation reads the option as it begins.
func set_cinematic_bars(on: bool) -> void:
	_choose(SECTION_EFFECTS, "cinematic_bars", on)


func is_background_motion_on() -> bool:
	return _value(SECTION_EFFECTS, "background_motion")


## Nothing to apply: what moves in the background reads the option as it moves.
func set_background_motion(on: bool) -> void:
	_choose(SECTION_EFFECTS, "background_motion", on)


func is_reduced_particles_on() -> bool:
	return _value(SECTION_EFFECTS, "reduced_particles")


## Nothing to apply: the emitters ask particle_amount as they are made and as they emit.
func set_reduced_particles(on: bool) -> void:
	_choose(SECTION_EFFECTS, "reduced_particles", on)


## How many particles an emitter of full gives: all of them, or with Fewer particles on.
func particle_amount(full: int) -> int:
	if full <= 0 or not is_reduced_particles_on():
		return full
	return maxi(1, roundi(full * REDUCED_PARTICLES_SHARE))


func is_mono_on() -> bool:
	return _value(SECTION_AUDIO, "mono")


func set_mono(on: bool) -> void:
	_choose(SECTION_AUDIO, "mono", on)
	_apply_mono()


func is_background_sound_on() -> bool:
	return _value(SECTION_AUDIO, "background_sound")


func set_background_sound(on: bool) -> void:
	_choose(SECTION_AUDIO, "background_sound", on)
	_apply_background_sound()


func is_pause_on_focus_loss_on() -> bool:
	return _value(SECTION_DISPLAY, "pause_on_focus_loss")


## Nothing to apply: the main scene reads the option when the window loses the focus.
func set_pause_on_focus_loss(on: bool) -> void:
	_choose(SECTION_DISPLAY, "pause_on_focus_loss", on)


func get_vibration() -> float:
	return _value(SECTION_CONTROLS, "vibration")


## Nothing to apply: the controller's vibration reads the option on each frame it vibrates.
func set_vibration(strength: float) -> void:
	_choose(SECTION_CONTROLS, "vibration", _valid_strength(strength, DEFAULT_VIBRATION))


func is_constant_vibration_on() -> bool:
	return _value(SECTION_CONTROLS, "constant_vibration")


## Nothing to apply: the controller's vibration reads the option each time it asks the controller.
func set_constant_vibration(on: bool) -> void:
	_choose(SECTION_CONTROLS, "constant_vibration", on)


func is_hold_to_escape_on() -> bool:
	return _value(SECTION_CONTROLS, "hold_to_escape")


## Nothing to apply: the grab reads the option on each frame it holds the man.
func set_hold_to_escape(on: bool) -> void:
	_choose(SECTION_CONTROLS, "hold_to_escape", on)


func is_crucifix_toggle_on() -> bool:
	return _value(SECTION_CONTROLS, "crucifix_toggle")


## Nothing to apply: the crucifix reads the option on each physics frame.
func set_crucifix_toggle(on: bool) -> void:
	_choose(SECTION_CONTROLS, "crucifix_toggle", on)


func get_brightness() -> float:
	return _value(SECTION_DISPLAY, BRIGHTNESS_KEY)


func set_brightness(brightness: float) -> void:
	_choose(SECTION_DISPLAY, BRIGHTNESS_KEY, _valid_strength(brightness, DEFAULT_BRIGHTNESS))


func get_ambient() -> float:
	return lerpf(DARKEST_AMBIENT, BRIGHTEST_AMBIENT, get_brightness())


func get_darkness() -> Color:
	return darkness_at(get_ambient())


static func darkness_at(ambient: float) -> Color:
	return Color(LEVEL_TINT.r * ambient, LEVEL_TINT.g * ambient, LEVEL_TINT.b * ambient)


func get_text_size() -> float:
	return _value(SECTION_ACCESSIBILITY, TEXT_SIZE_KEY)


func set_text_size(size: float) -> void:
	_choose(SECTION_ACCESSIBILITY, TEXT_SIZE_KEY, size if size in TEXT_SIZES else null)


func is_show_hidden_on() -> bool:
	return _value(SECTION_ACCESSIBILITY, "show_hidden")


## Nothing to apply: what hides out of the man's sight reads the option on each frame.
func set_show_hidden(on: bool) -> void:
	_choose(SECTION_ACCESSIBILITY, "show_hidden", on)


## The id of the controls profile that is on, one of InputProfiles.PROFILES.
func get_input_profile() -> StringName:
	return StringName(_value(SECTION_CONTROLS, "profile"))


func set_input_profile(profile: StringName) -> void:
	if profile not in InputProfiles.PROFILES:
		push_error("Settings: %s is not an input profile." % profile)
		return
	_choose(SECTION_CONTROLS, "profile", String(profile))
	_apply_input()


## How the prompts draw a gamepad's buttons, one of PAD_BUTTONS.
func get_pad_buttons() -> StringName:
	return StringName(_value(SECTION_CONTROLS, "pad_buttons"))


## Nothing to apply: the prompts ask LastDevice each time they read their button.
func set_pad_buttons(style: StringName) -> void:
	if style not in PAD_BUTTONS:
		push_error("Settings: %s is not a way to draw the gamepad's buttons." % style)
		return
	_choose(SECTION_CONTROLS, "pad_buttons", String(style))


## The bindings of action in the profile that is on.
func get_bindings(action: StringName) -> PackedStringArray:
	var profile: StringName = get_input_profile()
	if profile == InputProfiles.CUSTOM:
		return _custom_bindings(action)
	return InputProfiles.preset(profile).get(action, PackedStringArray())


func can_bind(action: StringName, binding: String, slot: int = 0) -> bool:
	if (action not in InputProfiles.ACTIONS or not InputProfiles.is_valid(binding)
			or slot < 0 or slot >= InputProfiles.SLOTS):
		return false
	var column: InputProfiles.Column = InputProfiles.column_of(binding)
	var own: PackedStringArray = InputProfiles.in_column(_custom_bindings(action), column)
	if binding in own or slot < own.size():
		return true
	var holder: StringName = holder_of(binding, action)
	return holder == &"" or InputProfiles.in_column(_custom_bindings(holder), column).size() > 1


## Remaps the slot of action's row in binding's column, in the custom profile, to binding.
func set_custom_binding(action: StringName, binding: String, slot: int = 0) -> void:
	if get_input_profile() != InputProfiles.CUSTOM or not can_bind(action, binding, slot):
		push_error("Settings: cannot bind %s to %s." % [action, binding])
		return
	var column: InputProfiles.Column = InputProfiles.column_of(binding)
	var own: PackedStringArray = InputProfiles.in_column(_custom_bindings(action), column)
	var old: String = own[slot] if slot < own.size() else ""
	var own_index: int = own.find(binding)
	if own_index != -1:
		if old.is_empty() or own_index == slot:
			return
		own[own_index] = old
	else:
		var holder: StringName = holder_of(binding, action)
		if holder != &"":
			var theirs: PackedStringArray = InputProfiles.in_column(_custom_bindings(holder), column)
			if old.is_empty():
				theirs.remove_at(theirs.find(binding))
			else:
				theirs[theirs.find(binding)] = old
			_set_column(holder, column, theirs)
	if old.is_empty():
		own.append(binding)
	else:
		own[slot] = binding
	_set_column(action, column, own)
	_apply_input()
	_store()


func customize() -> void:
	var profile: StringName = get_input_profile()
	if profile == InputProfiles.CUSTOM:
		return
	var copied: Dictionary[StringName, PackedStringArray] = InputProfiles.preset(profile)
	_erase_custom_bindings()
	for action: StringName in InputProfiles.ACTIONS:
		_set_custom_bindings(action, copied.get(action, PackedStringArray()))
	_choose(SECTION_CONTROLS, "profile", String(InputProfiles.CUSTOM))
	_apply_input()


func customize_loses_custom() -> bool:
	if get_input_profile() == InputProfiles.CUSTOM:
		return false
	for profile: StringName in InputProfiles.PROFILES:
		if profile == InputProfiles.CUSTOM:
			continue
		var preset: Dictionary[StringName, PackedStringArray] = InputProfiles.preset(profile)
		var same: bool = true
		for action: StringName in InputProfiles.ACTIONS:
			same = same and _custom_bindings(action) == preset.get(action, PackedStringArray())
		if same:
			return false
	return true


func holder_of(binding: String, besides: StringName) -> StringName:
	for action: StringName in InputProfiles.ACTIONS:
		if action != besides and binding in _custom_bindings(action):
			return action
	return &""


## The custom profile goes back to a copy of the default one, and nothing else changes.
func reset_custom_bindings() -> void:
	_erase_custom_bindings()
	_apply_input()
	_store()


## Every option back to its default, the controls profile.
func reset_to_defaults() -> void:
	reset_options(all_options(), true)
	keep_window()


## Every option, by section and key, as reset_options takes them.
static func all_options() -> Dictionary[String, PackedStringArray]:
	var every: Dictionary[String, PackedStringArray] = {}
	for section: String in OPTIONS:
		every[section] = PackedStringArray(OPTIONS[section].keys())
	return every


## The options in options, by section and key, back to their defaults.
func reset_options(options: Dictionary[String, PackedStringArray], bindings: bool = false) -> void:
	for section: String in options:
		for key: String in options[section]:
			if not OPTIONS.has(section) or not OPTIONS[section].has(key):
				push_error("Settings: %s/%s is not an option." % [section, key])
			elif section == SECTION_DISPLAY and key == "window_mode":
				_window_mode = DEFAULT_WINDOW_MODE
			elif section == SECTION_DISPLAY and key == "window_size":
				_window_size = DEFAULT_WINDOW_SIZE
			else:
				_set_choice(section, key, null)
	if bindings:
		_erase_custom_bindings()
	_apply_options()
	_apply_input()
	_store()


func open_draft() -> void:
	if _drafting:
		return
	_drafting = true
	_saved = _copy_of(_choices)


func is_drafting() -> bool:
	return _drafting


func has_draft_changes() -> bool:
	return _drafting and _choices_in(_choices) != _choices_in(_saved)


func apply_draft() -> void:
	if not _drafting or save_to_file() != OK:
		return
	_saved = _copy_of(_choices)
	draft_changed.emit()


func discard_draft() -> void:
	if not _drafting:
		return
	var draft: ConfigFile = _choices
	_choices = _copy_of(_saved)
	_take_window_from_choices()
	_apply_options()
	_apply_input()
	_say_changes_since(draft)
	draft_changed.emit()


func close_draft() -> void:
	discard_draft()
	_drafting = false
	_saved = null


## Gives the custom bindings an old file has under a name that no longer exists to the action that took it over.
static func _rename_actions(file: ConfigFile) -> void:
	for old: String in RENAMED_ACTIONS:
		if file.has_section_key(SECTION_BINDINGS, old):
			if not file.has_section_key(SECTION_BINDINGS, RENAMED_ACTIONS[old]):
				file.set_value(SECTION_BINDINGS, RENAMED_ACTIONS[old], file.get_value(SECTION_BINDINGS, old))
			file.set_value(SECTION_BINDINGS, old, null)


## Reads the file at path and applies what it says.
func load_from_file() -> void:
	var file: ConfigFile = ConfigFile.new()
	var error: Error = file.load(path) if not path.is_empty() else ERR_FILE_NOT_FOUND
	if error != OK:
		if error != ERR_FILE_NOT_FOUND:
			push_warning("Settings: could not read %s (error %d); using the defaults."
					% [path, error])
		file.clear()
	var version: Variant = file.get_value(SECTION_META, "version", 1)
	var older: bool = not version is int or version < FILE_VERSION
	if older:
		_move_from_version_1(file)
	_rename_actions(file)
	_file_version = FILE_VERSION if older else version
	# The version first, so that a new file starts with it.
	file.set_value(SECTION_META, "version", _file_version)
	_choices = file
	_drop_wrong_choices()
	_take_window_from_choices()
	_apply_options()
	_apply_input()
	if older and error == OK:
		save_to_file()


## Saves the choices to the file at path, with the file's version; with no path, nothing is saved.
func save_to_file() -> Error:
	if path.is_empty():
		return OK
	_choices.set_value(SECTION_META, "version", _file_version)
	var error: Error = _choices.save(path)
	if error != OK:
		push_error("Settings: could not save %s (error %d)." % [path, error])
	return error


## The size the window takes for the chosen one: the biggest of window_sizes_that_fit.
static func fit_window_size(chosen: Vector2i, room: Vector2i,
		frame: Vector2i = Vector2i.ZERO) -> Vector2i:
	var fitted: Vector2i = WINDOW_SIZES[0]
	for offered: Vector2i in window_sizes_that_fit(room, frame):
		if offered.x <= chosen.x and offered.y <= chosen.y:
			fitted = offered
	return fitted


## The sizes on offer that, with frame, the window's title bar and borders.
static func window_sizes_that_fit(room: Vector2i, frame: Vector2i) -> Array[Vector2i]:
	var fit: Array[Vector2i] = []
	for offered: Vector2i in WINDOW_SIZES:
		var framed: Vector2i = offered + frame
		if framed.x < room.x and framed.y < room.y:
			fit.append(offered)
	if fit.is_empty():
		fit.append(WINDOW_SIZES[0])
	return fit


## The frames a second fps_cap lets the engine draw, 0 for no cap.
static func fps_cap_frames(fps_cap: StringName, refresh_rate: float) -> int:
	match fps_cap:
		FPS_CAP_NONE:
			return 0
		FPS_CAP_DISPLAY_RATE:
			return roundi(refresh_rate) if refresh_rate > 0.0 else FALLBACK_DISPLAY_RATE
	return String(fps_cap).to_int()


## Moves a version 1 file on to version 2.
static func _move_from_version_1(file: ConfigFile) -> void:
	for key: String in MOVED_FROM_V1:
		var old_section: String = MOVED_FROM_V1[key]
		if file.has_section_key(old_section, key):
			file.set_value(_section_of(key), key, file.get_value(old_section, key))
			file.set_value(old_section, key, null)
	if file.has_section(V1_BINDINGS_SECTION):
		for action: String in file.get_section_keys(V1_BINDINGS_SECTION):
			file.set_value(SECTION_BINDINGS, action, file.get_value(V1_BINDINGS_SECTION, action))
		file.erase_section(V1_BINDINGS_SECTION)
	if file.has_section_key(SECTION_DISPLAY, V1_FULLSCREEN_KEY):
		var fullscreen: Variant = file.get_value(SECTION_DISPLAY, V1_FULLSCREEN_KEY)
		if fullscreen is bool and fullscreen:
			file.set_value(SECTION_DISPLAY, "window_mode", String(WINDOW_BORDERLESS))
		file.set_value(SECTION_DISPLAY, V1_FULLSCREEN_KEY, null)
	if file.has_section_key(SECTION_DISPLAY, FPS_CAP_KEY):
		var fps_cap: Variant = file.get_value(SECTION_DISPLAY, FPS_CAP_KEY)
		file.set_value(SECTION_DISPLAY, FPS_CAP_KEY,
				str(fps_cap) if fps_cap is int and fps_cap > 0 else null)


## The section of OPTIONS that holds key.
static func _section_of(key: String) -> String:
	for section: String in OPTIONS:
		if OPTIONS[section].has(key):
			return section
	return ""


## value as the option keeps it, or null if the option does not accept it.
static func _valid(row: Dictionary, value: Variant) -> Variant:
	var default: Variant = row["default"]
	match row["accepts"]:
		Accepts.BOOL:
			return value if value is bool else null
		Accepts.UNIT:
			if (value is float or value is int) and is_finite(value):
				return clampf(value, 0.0, 1.0)
		Accepts.ONE_OF:
			if default is StringName:
				if (value is String or value is StringName) and StringName(value) in row["of"]:
					return String(value)
			elif typeof(value) == typeof(default) and value in row["of"]:
				return value
	return null


## The custom bindings in value that are on offer, each once, the first SLOTS of each column; empty
## if value is not a list.
static func _valid_bindings(value: Variant) -> PackedStringArray:
	var bindings: PackedStringArray = PackedStringArray()
	if value is PackedStringArray:
		for binding: String in value as PackedStringArray:
			if (InputProfiles.is_valid(binding) and binding not in bindings
					and InputProfiles.in_column(bindings, InputProfiles.column_of(binding)).size()
					< InputProfiles.SLOTS):
				bindings.append(binding)
	return bindings


## The option's value: the chosen one, or its default.
func _value(section: String, key: String) -> Variant:
	return _choices.get_value(section, key, OPTIONS[section][key]["default"])


## Keeps value as the option's choice, or drops the choice when value is null or the default.
func _set_choice(section: String, key: String, value: Variant) -> void:
	var before: Variant = _value(section, key)
	var chosen: bool = value != null and value != OPTIONS[section][key]["default"]
	_choices.set_value(section, key, value if chosen else null)
	var after: Variant = _value(section, key)
	# A choice the file held wrongly may be of another type, which != cannot compare.
	if typeof(after) != typeof(before) or after != before:
		option_changed.emit(section, key)


## The same as _set_choice, then saves, or tells the draft changed while one is open.
func _choose(section: String, key: String, value: Variant) -> void:
	_set_choice(section, key, value)
	_store()


func _store() -> void:
	if _drafting:
		draft_changed.emit()
	else:
		save_to_file()


static func _copy_of(file: ConfigFile) -> ConfigFile:
	var copy: ConfigFile = ConfigFile.new()
	copy.parse(file.encode_to_text())
	return copy


static func _choices_in(file: ConfigFile) -> Dictionary[String, Variant]:
	var choices: Dictionary[String, Variant] = {}
	for section: String in file.get_sections():
		for key: String in file.get_section_keys(section):
			choices["%s/%s" % [section, key]] = file.get_value(section, key)
	return choices


func _say_changes_since(before: ConfigFile) -> void:
	for section: String in OPTIONS:
		for key: String in OPTIONS[section]:
			var was: Variant = before.get_value(section, key, OPTIONS[section][key]["default"])
			var now: Variant = _value(section, key)
			if typeof(was) != typeof(now) or was != now:
				option_changed.emit(section, key)


## The custom profile's bindings of action, column by column: the chosen ones, or, for a column
## with none chosen, the default profile's that no other action has taken.
func _custom_bindings(action: StringName) -> PackedStringArray:
	var chosen: PackedStringArray = _choices.get_value(SECTION_BINDINGS, action, PackedStringArray())
	var default: PackedStringArray = _free_defaults(action)
	var bindings: PackedStringArray = []
	for column: InputProfiles.Column in InputProfiles.Column.values():
		var own: PackedStringArray = InputProfiles.in_column(chosen, column)
		bindings.append_array(own if not own.is_empty() else InputProfiles.in_column(default, column))
	return bindings


func _free_defaults(action: StringName) -> PackedStringArray:
	var taken: PackedStringArray = []
	for other: StringName in InputProfiles.ACTIONS:
		if other != action:
			taken.append_array(_choices.get_value(SECTION_BINDINGS, other, PackedStringArray()))
	var free: PackedStringArray = []
	for binding: String in _default_bindings.get(action, PackedStringArray()):
		if binding not in taken:
			free.append(binding)
	return free


func _erase_custom_bindings() -> void:
	if _choices.has_section(SECTION_BINDINGS):
		_choices.erase_section(SECTION_BINDINGS)


## Keeps bindings as the custom bindings of action.
func _set_custom_bindings(action: StringName, bindings: PackedStringArray) -> void:
	var default: PackedStringArray = _default_bindings.get(action, PackedStringArray())
	var chosen: PackedStringArray = []
	for column: InputProfiles.Column in InputProfiles.Column.values():
		var own: PackedStringArray = InputProfiles.in_column(bindings, column)
		if not own.is_empty() and own != InputProfiles.in_column(default, column):
			chosen.append_array(own)
	_choices.set_value(SECTION_BINDINGS, action, chosen if not chosen.is_empty() else null)


func _set_column(action: StringName, column: InputProfiles.Column,
		column_bindings: PackedStringArray) -> void:
	var bindings: PackedStringArray = []
	for each: InputProfiles.Column in InputProfiles.Column.values():
		bindings.append_array(column_bindings if each == column
				else InputProfiles.in_column(_custom_bindings(action), each))
	_set_custom_bindings(action, bindings)


## Puts each option the file holds into what it accepts.
func _drop_wrong_choices() -> void:
	for section: String in OPTIONS:
		for key: String in OPTIONS[section]:
			if _choices.has_section_key(section, key):
				_set_choice(section, key, _valid(OPTIONS[section][key],
						_choices.get_value(section, key)))
	for action: StringName in InputProfiles.ACTIONS:
		if _choices.has_section_key(SECTION_BINDINGS, action):
			_set_custom_bindings(action,
					_valid_bindings(_choices.get_value(SECTION_BINDINGS, action)))


func _take_window_from_choices() -> void:
	_window_mode = StringName(_value(SECTION_DISPLAY, "window_mode"))
	_window_size = _value(SECTION_DISPLAY, "window_size")


## A volume in 0 to 1.
func _valid_volume(volume: float) -> float:
	return clampf(volume, 0.0, 1.0) if is_finite(volume) else DEFAULT_VOLUME


## A strength in 0 to 1, of the screen shake, the flashes or the vibration.
func _valid_strength(strength: float, default: float) -> float:
	return clampf(strength, 0.0, 1.0) if is_finite(strength) else default


## The usable area of the screen the game is on: the screen less the taskbar.
func _screen_room() -> Vector2i:
	return DisplayServer.screen_get_usable_rect(get_window().current_screen).size


## The window's frame, its title bar and borders: read from the window while it is one.
func _window_frame() -> Vector2i:
	var window: Window = get_window()
	if window.mode == Window.MODE_WINDOWED:
		var frame: Vector2i = window.get_size_with_decorations() - window.size
		if frame.x > 0 and frame.y > 0:
			return frame
	var dpi: int = DisplayServer.screen_get_dpi(window.current_screen)
	return FALLBACK_WINDOW_FRAME * dpi / BASE_DPI if dpi > 0 else FALLBACK_WINDOW_FRAME


## The refresh rate of the screen the game is on, as the DisplayServer gives it: -1 when unknown.
func _refresh_rate() -> float:
	return DisplayServer.screen_get_refresh_rate(get_window().current_screen)


## Applies every option but the controls.
func _apply_options() -> void:
	for bus: StringName in BUSES:
		_apply_volume(bus)
	_apply_mono()
	_apply_background_sound()
	_apply_window()
	_apply_vsync()
	_apply_fps_cap()


func _apply_volume(bus: StringName) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index < 0:
		push_error("Settings: the bus layout has no %s bus." % bus)
		return
	AudioServer.set_bus_volume_db(index,
			_layout_db(bus) + linear_to_db(get_volume(bus)) + _hushes_db.get(bus, 0.0))


## Mono puts a stereo enhance with no pan pullout on the Master bus.
func _apply_mono() -> void:
	var master: int = AudioServer.get_bus_index(MASTER_BUS)
	var found: int = -1
	for index: int in AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, index).resource_name == MONO_EFFECT_NAME:
			found = index
			break
	if is_mono_on() and found < 0:
		var mono := AudioEffectStereoEnhance.new()
		mono.resource_name = MONO_EFFECT_NAME
		mono.pan_pullout = 0.0
		AudioServer.add_bus_effect(master, mono)
	elif not is_mono_on() and found >= 0:
		AudioServer.remove_bus_effect(master, found)


## Without the sound in the background, the Master bus is muted while the window has lost the focus.
func _apply_background_sound() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(MASTER_BUS),
			_unfocused and not is_background_sound_on())


## The bus's volume in the bus layout, in dB; 0 when the layout leaves it at the default.
func _layout_db(bus: StringName) -> float:
	if _mix_db.is_empty():
		var file: String = ProjectSettings.get_setting("audio/buses/default_bus_layout",
				DEFAULT_BUS_LAYOUT)
		var layout: AudioBusLayout = null
		if ResourceLoader.exists(file):
			layout = load(file) as AudioBusLayout
		for index: int in AudioServer.bus_count:
			var stored: Variant = layout.get("bus/%d/volume_db" % index) if layout != null else null
			_mix_db[AudioServer.get_bus_name(index)] = stored if stored is float else 0.0
	return _mix_db.get(bus, 0.0)


## The mode first, then the size, which only a window shown as a window takes.
func _apply_window() -> void:
	var window: Window = get_window()
	var mode: Window.Mode = WINDOW_MODES[_window_mode]
	if window.mode != mode:
		window.mode = mode
	if window.mode != Window.MODE_WINDOWED:
		return
	var fitted: Vector2i = get_fitted_window_size()
	if window.size != fitted:
		window.size = fitted
		window.move_to_center()


func _apply_vsync() -> void:
	var vsync_mode: DisplayServer.VSyncMode = DisplayServer.VSYNC_DISABLED
	if is_vsync_on():
		vsync_mode = DisplayServer.VSYNC_ENABLED
	DisplayServer.window_set_vsync_mode(vsync_mode)


func _apply_fps_cap() -> void:
	Engine.max_fps = get_max_fps()


## Whether event is one the profile sets: a key, mouse button or pad part, but not an action's fixed one.
static func _is_the_profiles(action: StringName, event: InputEvent) -> bool:
	if not (InputProfiles.is_keyboard_event(event) or InputProfiles.is_pad_event(event)):
		return false
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	return motion == null or FIXED_AXES.get(action, -1) != motion.axis


## Puts the profile's keys, mouse buttons and pad parts in the Input Map, in place of the ones there.
func _apply_input() -> void:
	for action: StringName in InputProfiles.ACTIONS:
		if not InputMap.has_action(action):
			push_error("Settings: the Input Map has no %s action." % action)
			continue
		var wanted: PackedStringArray = get_bindings(action)
		var current: PackedStringArray = []
		for event: InputEvent in InputMap.action_get_events(action):
			if _is_the_profiles(action, event):
				current.append(InputProfiles.binding_from_event(event))
		if current == wanted:
			continue
		for event: InputEvent in InputMap.action_get_events(action):
			if _is_the_profiles(action, event):
				InputMap.action_erase_event(action, event)
		for binding: String in wanted:
			InputMap.action_add_event(action, InputProfiles.event_from_binding(binding))
