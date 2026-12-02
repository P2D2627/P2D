class_name GameSettings
extends Node

## The player's options: the volume of each audio bus, the window's mode and size, V-Sync, the frame
## rate cap, how strong the screen shake and the controller's vibration are, whether the controller
## also vibrates while a state lasts, whether holding Jump breaks the man free of a grab, whether
## the hidden dangers are drawn, and the controls, a profile from InputProfiles and the bindings of
## the custom one, and how the prompts draw the gamepad's buttons. Each option applies as soon as
## it changes (a conversation under way keeps the camera it began with) and is saved at once to a
## file, read again when the game starts; the window's mode
## and size are tried first, and saved only once kept (preview_window_mode, keep_window). Mono
## mixes the Master bus into one channel, and without the sound in the background the Master bus
## is muted while the window has lost the focus.
## The file, version 2 (ADR 0082), holds only the options that differ from their default, in one
## section per tab of the options menu. OPTIONS says where each option goes, its default and what
## it accepts, and drives reading, saving, resetting and moving a version 1 file on.
## The project loads this script as the autoload Settings, before any scene, so the options apply
## even to a level run on its own with F6. The menus read and change the options here, and never
## touch the audio, the window, the Input Map or the engine themselves.

## An option's value changed, by its section and key in OPTIONS: from its setter or a reset.
## Reading the file emits only for a value it held wrongly and put right, and runs before anything
## listens. Most of the game reads an option at each use; what keeps the effect of one already
## drawn, as the bars a moment holds, hears the change here.
signal option_changed(section: String, key: String)

## What an option accepts, from the file or from its setter: a bool, a number put into 0 to 1, or
## one of the values in its row's "of".
enum Accepts { BOOL, UNIT, ONE_OF }

## The audio buses with a volume option, in the order the options show them. The project's bus
## layout, default_bus_layout.tres, has all of them.
const BUSES: Array[StringName] = [&"Master", &"Music", &"SFX", &"Ambience", &"UI"]
## The bus every sound reaches last, which mono and the sound in the background act on.
const MASTER_BUS: StringName = &"Master"
## The name of the mono effect on the Master bus, so a settings node finds the one an earlier one
## put there instead of adding another.
const MONO_EFFECT_NAME: String = "Mono"
## The frame rate caps on offer, by the id the file keeps, in the order the options list them: no
## cap; the display's rate, kept by its name so that the cap follows the screen the game is on; and
## fixed caps, in frames a second. The cap only limits drawing: the physics runs at 60 steps a second
## whatever it is.
const FPS_CAP_NONE: StringName = &"none"
const FPS_CAP_DISPLAY_RATE: StringName = &"display_rate"
const FPS_CAPS: Array[StringName] = [FPS_CAP_NONE, FPS_CAP_DISPLAY_RATE, &"30", &"60", &"120",
		&"240"]
## The display's rate when the screen does not say it (the DisplayServer gives -1), as the Godot docs
## advise.
const FALLBACK_DISPLAY_RATE: int = 60
## Written to the file. Version 1 kept every option, the window as full screen on or off; version 2
## keeps only the choices, and moves a version 1 file on as it reads it.
const FILE_VERSION: int = 2
const DEFAULT_PATH: String = "user://settings.cfg"
## How the game fills the screen, by the id the file keeps: exclusive full screen, the mode the
## Godot docs advise for games (less jitter and input lag); borderless, a window the size of the
## screen, quicker to Alt+Tab out of and the full screen version 1 showed; or a window.
const WINDOW_EXCLUSIVE: StringName = &"exclusive"
const WINDOW_BORDERLESS: StringName = &"borderless"
const WINDOW_WINDOWED: StringName = &"windowed"
const WINDOW_MODES: Dictionary[StringName, Window.Mode] = {
	WINDOW_EXCLUSIVE: Window.MODE_EXCLUSIVE_FULLSCREEN,
	WINDOW_BORDERLESS: Window.MODE_FULLSCREEN,
	WINDOW_WINDOWED: Window.MODE_WINDOWED,
}
const DEFAULT_WINDOW_MODE: StringName = WINDOW_EXCLUSIVE
## The window's sizes on offer, 16:9 like the 1920×1080 viewport, from the smallest up. The window
## takes the chosen one fitted to the screen (fit_window_size).
const WINDOW_SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900),
		Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3200, 1800), Vector2i(3840, 2160)]
## The biggest on offer, so that a window nobody chose is the biggest that fits the screen.
const DEFAULT_WINDOW_SIZE: Vector2i = Vector2i(3840, 2160)
## The frame Windows 11 draws round a window, its title bar and borders, at 96 dpi: measured on
## 30/11 with tests/_probe_window.gd. Scaled to the screen's dpi, it stands in for the window's own
## frame while the window is not a window and its frame cannot be read.
const FALLBACK_WINDOW_FRAME: Vector2i = Vector2i(16, 39)
const BASE_DPI: int = 96
## Linear volume: 0 is silent and 1 is the bus at its mix, the volume the bus layout gives it (set
## in the editor's Audio panel); 0.5 is 6 dB under the mix.
const DEFAULT_VOLUME: float = 1.0
## Where the mix is read from when the project does not name its own bus layout.
const DEFAULT_BUS_LAYOUT: String = "res://default_bus_layout.tres"
const DEFAULT_VSYNC: bool = true
const DEFAULT_FPS_CAP: StringName = FPS_CAP_NONE
## How strong the screen shake is: 0 turns it off and 1 is the full shake (CameraShake).
const DEFAULT_SCREEN_SHAKE: float = 1.0
## How bright the flashes are: the lightning's light on the sky and a death's white flash. 0 turns
## them off and 1 is their full light.
const DEFAULT_FLASHES: float = 1.0
## Whether the camera's moves in the cutscenes blur.
const DEFAULT_MOTION_BLUR: bool = true
## Whether the camera keeps still in a conversation and the bars fade in instead of sliding. Off,
## since the moves are the game as designed.
const DEFAULT_REDUCE_MOTION: bool = false
## Whether black bars frame a conversation.
const DEFAULT_CINEMATIC_BARS: bool = true
## Whether what moves on its own behind the play and the menus moves: the menus' figure, fire, rays
## and smoke, and the embers, ash and dust.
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
## How strong the controller's vibration is: 0 turns it off and 1 is the full vibration
## (ControllerRumble).
const DEFAULT_VIBRATION: float = 1.0
## Whether the controller also vibrates while a state lasts, such as a grab or the crucifix held up,
## besides the moments' pulses.
const DEFAULT_CONSTANT_VIBRATION: bool = true
## Whether holding Jump breaks the man free of a grab, instead of pressing it again and again
## (GrabEscape). Off, since the presses are the grab as designed; on, for those who can't press fast.
const DEFAULT_HOLD_TO_ESCAPE: bool = false
## Whether a tap of Crucifix raises the crucifix and the next tap lowers it (Crucifix), instead of
## holding it up. Off, since holding is the crucifix as designed; on, for those who can't hold a
## button down. Its charge, cooldown and every time stay the same.
const DEFAULT_CRUCIFIX_TOGGLE: bool = false
## Whether the demons and the spikes are drawn even where the man does not see them (SightReveal).
## Off, since not seeing them is the game as designed; on, for those who cannot play it that way.
const DEFAULT_SHOW_HIDDEN: bool = false
## How the prompts draw a gamepad's buttons: AUTO from the pad's own name (LastDevice), or always as
## one family, for a pad whose name says nothing, as one Steam Input passes on as an Xbox pad. By id,
## in the order the controls screen lists them, with the name it shows.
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

## The file's sections: one per tab of the options menu, then the custom profile's bindings and
## the file's own data.
const SECTION_AUDIO: String = "audio"
const SECTION_DISPLAY: String = "display"
const SECTION_EFFECTS: String = "effects"
const SECTION_CONTROLS: String = "controls"
const SECTION_ACCESSIBILITY: String = "accessibility"
const SECTION_BINDINGS: String = "bindings"
const SECTION_META: String = "meta"
## Every option but the custom bindings, by section and key as the file keeps them, each with its
## default and what it accepts. A new option is a row here, plus its getter, its setter and, if it
## has one, its apply. A section is a tab of the options menu; each tab's Reset names its options to
## reset_options.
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
		"show_hidden": {"default": DEFAULT_SHOW_HIDDEN, "accepts": Accepts.BOOL},
	},
}
## The options version 1 kept in another section, by key, with that section. Version 2 keeps each
## under the same key, in its section in OPTIONS.
const MOVED_FROM_V1: Dictionary[String, String] = {
	"screen_shake": "accessibility",
	"vibration": "accessibility",
	"constant_vibration": "accessibility",
	"hold_to_escape": "accessibility",
	"profile": "input",
	"pad_buttons": "input",
}
## Version 1's section of the custom bindings, which version 2 calls bindings, and its full screen
## switch, in display, which version 2 replaces with the window's mode.
const V1_BINDINGS_SECTION: String = "input_custom"
const V1_FULLSCREEN_KEY: String = "fullscreen"
## Version 1 kept the frame rate cap as a number, 0 for no cap; version 2 keeps its id.
const FPS_CAP_KEY: String = "fps_cap"

## True only in the tests, set by tests/support/base_test.gd before the autoload is ready: then a
## settings node on the player's file keeps its options in memory, from the defaults, and neither
## reads nor writes that file. The tests then give the same results on every computer, whatever
## options and controls were chosen on it, and never change the player's options.
static var ignore_player_file: bool = false

## The file the options are kept in; empty keeps them in memory only. The tests point a settings
## node of their own at a file of their own.
var path: String = DEFAULT_PATH

## The options chosen, as the file keeps them: only those that differ from their default, ids as
## plain text, and whatever a newer version of the game wrote that this one does not know.
var _choices: ConfigFile = ConfigFile.new()
## The version the file is saved with: this one's, or a newer file's own, so that the newer version
## does not take its file for an older one when it reads it back.
var _file_version: int = FILE_VERSION
## What the window shows: the mode and size kept in _choices, or ones being tried until
## keep_window or revert_window.
var _window_mode: StringName = DEFAULT_WINDOW_MODE
var _window_size: Vector2i = DEFAULT_WINDOW_SIZE
## Whether the window has lost the focus, as the engine last said.
var _unfocused: bool = false
## The default profile's bindings, by action: the custom profile's when the player has not
## changed them.
var _default_bindings: Dictionary[StringName, PackedStringArray] = \
		InputProfiles.preset(InputProfiles.DEFAULT_PROFILE)
## Each bus's volume in the bus layout, in dB, by name: the mix the volume options scale. Read from
## the layout's file, not from the AudioServer, which an earlier settings node may have changed.
var _mix_db: Dictionary[StringName, float] = {}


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


## The window's mode, one of WINDOW_MODES: the kept one, or the one being tried.
func get_window_mode() -> StringName:
	return _window_mode


## The window's size as chosen, one of WINDOW_SIZES, kept or being tried; the window takes it
## fitted to the screen (fit_window_size).
func get_window_size() -> Vector2i:
	return _window_size


## Whether the game takes the whole screen, exclusive or borderless; a mode being tried counts.
func is_fullscreen() -> bool:
	return _window_mode != WINDOW_WINDOWED


## The window's sizes on offer for the screen the game is on: those that, with the window's frame,
## fit the screen's usable area (window_sizes_that_fit).
func get_window_sizes_on_offer() -> Array[Vector2i]:
	return window_sizes_that_fit(_screen_room(), _window_frame())


## The size the window takes for the chosen one on the screen the game is on (fit_window_size).
func get_fitted_window_size() -> Vector2i:
	return fit_window_size(_window_size, _screen_room(), _window_frame())


## Shows the window in mode without saving it: keep_window saves it, revert_window goes back.
func preview_window_mode(mode: StringName) -> void:
	if mode not in WINDOW_MODES:
		push_error("Settings: %s is not a window mode." % mode)
		return
	_window_mode = mode
	_apply_window()


## Shows the window at window_size, fitted to the screen, without saving it, as
## preview_window_mode does.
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


## Saves the mode and size being tried, as the ones kept.
func keep_window() -> void:
	_set_choice(SECTION_DISPLAY, "window_mode", String(_window_mode))
	_set_choice(SECTION_DISPLAY, "window_size", _window_size)
	save_to_file()


## Brings back the mode and size kept before, and shows them. Nothing is saved.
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


## The refresh rate of the screen the game is on, in whole frames a second; 60 when the screen does
## not say.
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


## Nothing to apply: the menus' marks and the answers' mist read the option as they move, a
## conversation's camera as the talk begins, and bars already in or held hear option_changed.
func set_reduce_motion(on: bool) -> void:
	_choose(SECTION_EFFECTS, "reduce_motion", on)


func is_cinematic_bars_on() -> bool:
	return _value(SECTION_EFFECTS, "cinematic_bars")


## Nothing to apply: a conversation reads the option as it begins, and bars already in or held hear
## option_changed.
func set_cinematic_bars(on: bool) -> void:
	_choose(SECTION_EFFECTS, "cinematic_bars", on)


func is_background_motion_on() -> bool:
	return _value(SECTION_EFFECTS, "background_motion")


## Nothing to apply: what moves in the background reads the option as it moves, and fits a change
## on its next frame.
func set_background_motion(on: bool) -> void:
	_choose(SECTION_EFFECTS, "background_motion", on)


func is_reduced_particles_on() -> bool:
	return _value(SECTION_EFFECTS, "reduced_particles")


## Nothing to apply: the emitters ask particle_amount as they are made and as they emit, and those
## that run all the time fit a change on their next frame.
func set_reduced_particles(on: bool) -> void:
	_choose(SECTION_EFFECTS, "reduced_particles", on)


## How many particles an emitter of full gives: all of them, or with Fewer particles on, Reduced
## Particles Share of them, rounded, and never fewer than one. An emitter of none gives none.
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


## Nothing to apply: the prompts ask LastDevice each time they read their button, and read it again
## as the game comes back from the pause.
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


## Remaps action, in the custom profile, to binding alone. If another action had binding, the two
## swap: that action loses it and, left with none, takes action's old bindings, so no action is
## ever left without one. Does nothing outside the custom profile, or with a binding not on offer.
func set_custom_binding(action: StringName, binding: String) -> void:
	if (get_input_profile() != InputProfiles.CUSTOM or action not in InputProfiles.ACTIONS
			or not InputProfiles.is_valid(binding)):
		push_error("Settings: cannot bind %s to %s." % [action, binding])
		return
	var old_bindings: PackedStringArray = _custom_bindings(action)
	for other: StringName in InputProfiles.ACTIONS:
		var other_bindings: PackedStringArray = _custom_bindings(other)
		if other == action or binding not in other_bindings:
			continue
		var kept: PackedStringArray = other_bindings.duplicate()
		kept.remove_at(kept.find(binding))
		_set_custom_bindings(other, kept if not kept.is_empty() else old_bindings)
	_set_custom_bindings(action, PackedStringArray([binding]))
	_apply_input()
	save_to_file()


## The custom profile goes back to a copy of the default one, and nothing else changes. No menu
## offers it on its own since the Controls tab's Reset also puts back the profile and the gamepad's
## buttons (#340); the tests use it to undo their remaps.
func reset_custom_bindings() -> void:
	_erase_custom_bindings()
	_apply_input()
	save_to_file()


## Every option back to its default, the controls profile, the gamepad's buttons and the custom
## bindings too, and the window's default mode and size kept at once, as the options menu's RESET
## ALL brings them back but without its question. What a newer version wrote is left as it is.
func reset_to_defaults() -> void:
	reset_options(all_options(), true)
	keep_window()


## Every option, by section and key, as reset_options takes them.
static func all_options() -> Dictionary[String, PackedStringArray]:
	var every: Dictionary[String, PackedStringArray] = {}
	for section: String in OPTIONS:
		every[section] = PackedStringArray(OPTIONS[section].keys())
	return every


## The options in options, by section and key, back to their defaults, and the custom bindings too
## if bindings, as a tab of the options menu asks for; the rest is left as it is. Applies and saves.
## The window's mode and size among them are only tried, as preview_window_mode tries a mode:
## keep_window keeps them and revert_window brings back the ones kept before.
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
	save_to_file()


## Reads the file at path and applies what it says. A file that is missing or cannot be read, or no
## path, gives every option its default. A file of version 1, or with no version, moves on to
## version 2 and is saved so. An option the file holds wrongly (of the wrong type, not a number or
## not on offer) is dropped and gives its default; a number out of 0 to 1 is put into it.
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
func save_to_file() -> void:
	if path.is_empty():
		return
	_choices.set_value(SECTION_META, "version", _file_version)
	var error: Error = _choices.save(path)
	if error != OK:
		push_error("Settings: could not save %s (error %d)." % [path, error])


## The size the window takes for the chosen one: the biggest of window_sizes_that_fit, up to
## chosen; the smallest on offer when none is.
static func fit_window_size(chosen: Vector2i, room: Vector2i,
		frame: Vector2i = Vector2i.ZERO) -> Vector2i:
	var fitted: Vector2i = WINDOW_SIZES[0]
	for offered: Vector2i in window_sizes_that_fit(room, frame):
		if offered.x <= chosen.x and offered.y <= chosen.y:
			fitted = offered
	return fitted


## The sizes on offer that, with frame, the window's title bar and borders, are smaller than room on
## both sides, room being the screen's usable area (the screen less the taskbar); the smallest on
## offer alone when none is. A window as big as the screen would not leave full screen on Windows
## with Godot 4.7.2 (godotengine/godot#120283 and #125148).
static func window_sizes_that_fit(room: Vector2i, frame: Vector2i) -> Array[Vector2i]:
	var fit: Array[Vector2i] = []
	for offered: Vector2i in WINDOW_SIZES:
		var framed: Vector2i = offered + frame
		if framed.x < room.x and framed.y < room.y:
			fit.append(offered)
	if fit.is_empty():
		fit.append(WINDOW_SIZES[0])
	return fit


## The frames a second fps_cap lets the engine draw, 0 for no cap: the display's rate is
## refresh_rate rounded, or 60 when the screen does not say (refresh_rate -1); a fixed cap is its
## number.
static func fps_cap_frames(fps_cap: StringName, refresh_rate: float) -> int:
	match fps_cap:
		FPS_CAP_NONE:
			return 0
		FPS_CAP_DISPLAY_RATE:
			return roundi(refresh_rate) if refresh_rate > 0.0 else FALLBACK_DISPLAY_RATE
	return String(fps_cap).to_int()


## Moves a version 1 file on to version 2. Each option that moved goes to its new section under
## the same key, and the custom bindings go to bindings. Full screen on becomes borderless, the
## full screen version 1 showed; off is dropped, since version 1 saved a default as if chosen, and
## the default is now exclusive. The frame rate cap, a number, becomes its id, and 0, no cap, is
## dropped. A value left at its default, or not on offer, is dropped later, as a choice.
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


## value as the option keeps it, or null if the option does not accept it: a number is put into
## 0 to 1, and an id is kept as plain text.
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


## The custom bindings in value that are on offer, each once; empty if value is not a list.
static func _valid_bindings(value: Variant) -> PackedStringArray:
	var bindings: PackedStringArray = PackedStringArray()
	if value is PackedStringArray:
		for binding: String in value as PackedStringArray:
			if InputProfiles.is_valid(binding) and binding not in bindings:
				bindings.append(binding)
	return bindings


## The option's value: the chosen one, or its default.
func _value(section: String, key: String) -> Variant:
	return _choices.get_value(section, key, OPTIONS[section][key]["default"])


## Keeps value as the option's choice, or drops the choice when value is null or the default; says
## so through option_changed when that changes the option's value.
func _set_choice(section: String, key: String, value: Variant) -> void:
	var before: Variant = _value(section, key)
	var chosen: bool = value != null and value != OPTIONS[section][key]["default"]
	_choices.set_value(section, key, value if chosen else null)
	var after: Variant = _value(section, key)
	# A choice the file held wrongly may be of another type, which != cannot compare.
	if typeof(after) != typeof(before) or after != before:
		option_changed.emit(section, key)


## The same as _set_choice, then saves.
func _choose(section: String, key: String, value: Variant) -> void:
	_set_choice(section, key, value)
	save_to_file()


## The custom profile's bindings of action: the chosen ones, or the default profile's.
func _custom_bindings(action: StringName) -> PackedStringArray:
	return _choices.get_value(SECTION_BINDINGS, action,
			_default_bindings.get(action, PackedStringArray()))


func _erase_custom_bindings() -> void:
	if _choices.has_section(SECTION_BINDINGS):
		_choices.erase_section(SECTION_BINDINGS)


## Keeps bindings as the custom bindings of action, or drops them when they are empty or the
## default profile's, in any order.
func _set_custom_bindings(action: StringName, bindings: PackedStringArray) -> void:
	var chosen: bool = not bindings.is_empty() \
			and not _same_bindings(bindings, _default_bindings.get(action, PackedStringArray()))
	_choices.set_value(SECTION_BINDINGS, action, bindings if chosen else null)


## Puts each option the file holds into what it accepts, and drops one it holds wrongly or at its
## default. Leaves alone what this version does not know.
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


## A volume in 0 to 1. One that is not a number (nan), or is infinite, gives the default: clamping
## would leave nan as it is.
func _valid_volume(volume: float) -> float:
	return clampf(volume, 0.0, 1.0) if is_finite(volume) else DEFAULT_VOLUME


## A strength in 0 to 1, of the screen shake, the flashes or the vibration. One that is not a
## number, or is infinite, gives default, as a volume does.
func _valid_strength(strength: float, default: float) -> float:
	return clampf(strength, 0.0, 1.0) if is_finite(strength) else default


## The usable area of the screen the game is on: the screen less the taskbar.
func _screen_room() -> Vector2i:
	return DisplayServer.screen_get_usable_rect(get_window().current_screen).size


## The window's frame, its title bar and borders: read from the window while it is one (Windows
## gives it as soon as the mode changes), or else the frame measured at 96 dpi, scaled to the
## screen's.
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
	AudioServer.set_bus_volume_db(index, _layout_db(bus) + linear_to_db(get_volume(bus)))


## Mono puts a stereo enhance with no pan pullout on the Master bus, which mixes both channels into
## one, the same in both ears; off, it takes it away, so stereo costs nothing. Only one is ever
## there, by its name, whichever settings node put it.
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


## The mode first, then the size, which only a window shown as a window takes: a run with no
## window reports its window as minimized. Each only when it differs, so a window that is already
## right is left alone.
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


## Puts the profile's keys and mouse buttons in the Input Map, in place of the ones there, and
## leaves the gamepad's alone. An action whose keys and buttons are already the profile's is left
## alone too: taking an event out of an action lets go of the action, which would drop a key held
## down, or one a test pressed before the game started.
func _apply_input() -> void:
	for action: StringName in InputProfiles.ACTIONS:
		if not InputMap.has_action(action):
			push_error("Settings: the Input Map has no %s action." % action)
			continue
		var wanted: PackedStringArray = get_bindings(action)
		var current: PackedStringArray = []
		for event: InputEvent in InputMap.action_get_events(action):
			if InputProfiles.is_profile_event(event):
				current.append(InputProfiles.binding_from_event(event))
		if _same_bindings(current, wanted):
			continue
		for event: InputEvent in InputMap.action_get_events(action):
			if InputProfiles.is_profile_event(event):
				InputMap.action_erase_event(action, event)
		for binding: String in wanted:
			InputMap.action_add_event(action, InputProfiles.event_from_binding(binding))


## True if both hold the same bindings, in any order.
func _same_bindings(a: PackedStringArray, b: PackedStringArray) -> bool:
	if a.size() != b.size():
		return false
	for binding: String in a:
		if binding not in b:
			return false
	return true
