# Checks the player's options. The project has the five audio buses with a volume option, each
# sending to Master, then Alerts, which sends to SFX and so follows its option, the others under
# them, and the options as the autoload Settings. The buses of a single sound or source, there to
# mix it on its own, leave the mix as it is: at 0 dB, with no effects, and after every bus whose
# compressor listens to a bus they send to, so the compressor still hears them. With no file, every option is its default, and applied. A
# change applies at once: the bus volume and the frame rate cap. A volume option scales the bus's
# mix, its volume in the bus layout: 100% leaves the bus there and 50% puts it 6 dB under, also for
# a second settings node after the autoload has set the buses. The window's mode and size and
# V-Sync do nothing without a window (from the first frame on, the engine reports the headless
# window as minimized and ignores a new mode), so only their values are checked, and the rest is
# checked by hand with F5. Each change is saved, with the file's version, and a new settings node
# reads the same values back. The file (version 2, ADR 0082) holds only the options that differ
# from their default. A version 1 file moves to version 2 as it is read, full screen on becoming
# borderless; a file from a newer version is read in what this version knows, and keeps the rest.
# A window mode or size being tried is never saved: it is kept, or reverted to the one kept before.
# The window's size is the biggest on offer, up to the chosen one, that with its frame (title bar
# and borders) is smaller than the screen's usable area, and the list of sizes holds only those. The
# frame rate cap is kept by id, the display's rate by its name, and the display's rate is the
# screen's refresh rate, or 60 when the screen does not say. A broken file gives the defaults.
# Values of the wrong type, out of range or not a number (nan) are put right, and a frame rate cap
# the options do not offer turns into no cap. The
# accessibility switches Show Hidden and Hold To Escape, turned on, are saved and read back on, and
# a value of the wrong type in the file gives their default, off. Reset brings
# back the defaults, the controls too, and saves them. A reset of some options, as a tab of the
# options asks for, leaves the rest, and only tries the window's mode and size. Fewer particles
# halves an emitter and leaves it at least one. Mono puts one effect on the Master bus that mixes
# both channels into one, a second settings node finds it there instead of adding another, and off
# takes it away. Without the sound in the background, losing the window's focus mutes the Master
# bus and getting it back brings the sound back. In the tests, a settings node on the player's file, the autoload
# among them, keeps its options in memory: it neither reads nor writes that file. The tests use a
# settings node of their own, with a file of their own, and never touch the player's file.
# option_changed says which option changed, once for each change of value, from a setter or a reset;
# reading the file says only the options it held wrongly and put right.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_settings.gd
extends "res://tests/support/player_test.gd"

const SETTINGS_SCRIPT: GDScript = preload("res://scenes/autoload/settings.gd")
const TEST_PATH: String = "user://test_settings.cfg"
## How far a bus volume read back from the AudioServer may be from the one set: it goes through dB.
const VOLUME_TOLERANCE: float = 0.0001
## The buses after the ones with a volume option, each with the bus it sends to and whose option it
## follows: Alerts holds the sounds that turn the ambience down, and follows SFX; Beds holds the
## ambience's beds and Gusts its passing gusts, which turn the beds down, and both follow Ambience;
## Thunder gathers the three thunder layers' buses and follows Ambience too.
const SUB_BUSES: Dictionary[StringName, StringName] = {&"Alerts": &"SFX", &"Beds": &"Ambience",
		&"Gusts": &"Ambience", &"Thunder": &"Ambience", &"ThunderBacklayer": &"Thunder",
		&"ThunderBackground": &"Thunder", &"ThunderMain": &"Thunder",
		&"Player": &"SFX", &"Demon": &"SFX", &"PlayerJump": &"Player", &"PlayerLand": &"Player",
		&"PlayerWallSlide": &"Player", &"PlayerFootsteps": &"Player", &"DemonLatch": &"Demon",
		&"DemonJump": &"Demon", &"DemonAttack": &"Demon", &"DemonCrucifixHit": &"Demon",
		&"DemonAlert": &"Alerts", &"CrucifixCue": &"Alerts", &"CrucifixHold": &"Alerts",
		&"PlayerLowSP": &"Alerts", &"Bed1": &"Beds", &"Bed2": &"Beds", &"LowRumble": &"Ambience",
		&"Fire": &"Ambience"}
## The buses of a single sound or source (the groups Player and Demon among them): only for
## mixing, so each must leave the mix as it is.
const MIX_ONLY_BUSES: Array[StringName] = [&"Player", &"Demon", &"PlayerJump", &"PlayerLand",
		&"PlayerWallSlide", &"PlayerFootsteps", &"DemonLatch", &"DemonJump", &"DemonAttack",
		&"DemonCrucifixHit", &"DemonAlert", &"CrucifixCue", &"CrucifixHold", &"PlayerLowSP",
		&"Bed1", &"Bed2", &"LowRumble", &"Fire"]
const BusRoute = preload("res://tests/support/bus_route.gd")
const BUS_LAYOUT_PATH: String = "res://default_bus_layout.tres"
## A volume option at half, 6.02 dB under the mix, and how far a bus's dB may be from the expected.
const HALF_VOLUME: float = 0.5
const DB_TOLERANCE: float = 0.01
## A window size on offer that is not the default one, for the changes the tests try.
const TRIED_SIZE: Vector2i = Vector2i(1600, 900)
## The frame Windows 11 draws round a window at 96 dpi, measured on 30/11 with
## tests/_probe_window.gd: 16 px across and 39 px up and down, the title bar with the borders.
const MEASURED_FRAME: Vector2i = Vector2i(16, 39)


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(_the_project_has_the_buses_and_the_settings_autoload())
	results.append(_the_mix_only_buses_leave_the_mix_as_it_is())
	results.append(await _with_no_file_every_option_is_its_default_and_applied())
	results.append(await _a_change_applies_at_once())
	results.append(await _a_volume_option_scales_the_bus_layouts_mix())
	results.append(await _each_change_is_saved_and_read_back())
	results.append(await _only_the_choices_are_saved())
	results.append(await _a_version_1_file_moves_to_version_2())
	results.append(await _a_newer_file_is_read_in_what_this_version_knows())
	results.append(await _a_window_mode_or_size_being_tried_is_never_saved())
	results.append(_the_window_size_fits_below_the_screen())
	results.append(await _the_frame_rate_cap_is_kept_by_id_and_the_display_rate_by_name())
	results.append(await _a_broken_file_gives_the_defaults())
	results.append(await _wrong_values_in_the_file_are_put_right())
	results.append(await _the_switches_are_saved_read_back_and_put_right())
	results.append(await _the_effects_audio_and_focus_options_start_at_defaults_and_are_read_back())
	results.append(await _fewer_particles_halves_an_emitter_and_leaves_it_at_least_one())
	results.append(await _mono_mixes_the_master_bus_into_one_channel_and_off_takes_it_away())
	results.append(await _without_the_sound_in_the_background_losing_the_focus_mutes_the_game())
	results.append(await _the_gamepad_buttons_are_saved_read_back_and_put_right())
	results.append(await _the_crucifix_toggle_is_off_saved_read_back_and_put_right())
	results.append(await _a_change_of_value_says_which_option_once())
	results.append(await _reading_the_file_says_only_what_it_put_right())
	results.append(await _reset_brings_back_the_defaults_and_saves_them())
	results.append(await _reset_brings_back_the_controls_too())
	results.append(await _a_reset_of_some_options_leaves_the_rest_and_only_tries_the_window())
	results.append(await _in_the_tests_the_players_file_is_neither_read_nor_written())
	_delete_test_file()
	finish(results)


func _the_project_has_the_buses_and_the_settings_autoload() -> bool:
	var names: Array[StringName] = []
	var sends_right: bool = true
	for index: int in AudioServer.bus_count:
		var bus: StringName = AudioServer.get_bus_name(index)
		names.append(bus)
		if index > 0:
			var to: StringName = SUB_BUSES.get(bus, &"Master")
			sends_right = sends_right and AudioServer.get_bus_send(index) == to
	var expected: Array[StringName] = GameSettings.BUSES.duplicate()
	expected.append_array(SUB_BUSES.keys())
	var autoload: Node = root.get_node_or_null(^"Settings")
	var is_settings: bool = autoload is GameSettings
	return report(names == expected and sends_right and is_settings,
			"The buses %s, the option buses sending to Master and the others to theirs %s; "
			% [names, sends_right]
			+ "the Settings autoload in the tree %s" % is_settings)


## Godot mixes the buses from the last to the first, so a compressor's sidechain hears a bus sent
## into the bus it listens to only when the sending bus comes after the compressor's bus.
func _the_mix_only_buses_leave_the_mix_as_it_is() -> bool:
	var layout: AudioBusLayout = load(BUS_LAYOUT_PATH) as AudioBusLayout
	var off: Array[String] = []
	for bus: StringName in MIX_ONLY_BUSES:
		var index: int = AudioServer.get_bus_index(bus)
		if index == -1:
			off.append("%s missing" % bus)
			continue
		var stored: Variant = layout.get("bus/%d/volume_db" % index)
		if stored is float and not is_zero_approx(stored):
			off.append("%s at %.2f dB in the layout" % [bus, stored])
		if AudioServer.get_bus_effect_count(index) > 0:
			off.append("%s has effects" % bus)
		if AudioServer.is_bus_mute(index) or AudioServer.is_bus_solo(index) 				or AudioServer.is_bus_bypassing_effects(index):
			off.append("%s muted, solo or bypassed" % bus)
		var route: Array[StringName] = BusRoute.route(bus)
		if route.is_empty() or route[-1] != &"Master":
			off.append("%s does not reach Master (%s)" % [bus, route])
		for listener: int in AudioServer.bus_count:
			for effect: int in AudioServer.get_bus_effect_count(listener):
				var compressor := AudioServer.get_bus_effect(listener, effect) as AudioEffectCompressor
				if compressor != null and compressor.sidechain in route and index <= listener:
					off.append("%s comes before %s, whose compressor listens to %s"
							% [bus, AudioServer.get_bus_name(listener), compressor.sidechain])
	return report(off.is_empty(), "The %d mix-only buses are at 0 dB, with no effects, reach "
			% MIX_ONLY_BUSES.size() + "Master and come after the compressors that listen to them "
			+ "(off: %s)" % "; ".join(off))


func _with_no_file_every_option_is_its_default_and_applied() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var values: bool = _has_the_defaults(settings)
	var applied: bool = _is_applied(settings)
	settings.queue_free()
	return report(values and applied,
			"No file: every option its default %s, and applied %s" % [values, applied])


func _a_change_applies_at_once() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_volume(&"Music", 0.25)
	settings.preview_window_mode(GameSettings.WINDOW_BORDERLESS)
	settings.keep_window()
	settings.set_vsync(false)
	settings.set_fps_cap(&"120")
	var music: float = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(&"Music"))
	var music_right: bool = absf(music - 0.25 * db_to_linear(_layout_db(&"Music"))) < VOLUME_TOLERANCE
	var cap_right: bool = Engine.max_fps == 120
	var kept: bool = (settings.get_window_mode() == GameSettings.WINDOW_BORDERLESS
			and not settings.is_vsync_on())
	settings.reset_to_defaults()
	settings.queue_free()
	return report(music_right and cap_right and kept,
			"A change applies: Music at %.2f, max FPS 120 %s; borderless and V-Sync off kept %s"
			% [music, cap_right, kept])


## The bus layout holds the mix, what the editor's Audio panel sets: an option at 1 leaves each bus at
## its volume there, and 0.5 puts it 6 dB under. The autoload has already set the buses, so a second
## settings node that took the buses' volumes for the mix would put them under it twice.
func _a_volume_option_scales_the_bus_layouts_mix() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var off: Array[String] = []
	for volume: float in [GameSettings.DEFAULT_VOLUME, HALF_VOLUME]:
		for bus: StringName in GameSettings.BUSES:
			settings.set_volume(bus, volume)
			var expected: float = _layout_db(bus) + linear_to_db(volume)
			var actual: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))
			if absf(actual - expected) > DB_TOLERANCE:
				off.append("%s at %.2f: %.2f dB, not %.2f" % [bus, volume, actual, expected])
	settings.reset_to_defaults()
	settings.queue_free()
	var mixes: Array = GameSettings.BUSES.map(func(bus: StringName) -> String:
			return "%s %.2f dB" % [bus, _layout_db(bus)])
	return report(off.is_empty(),
			"Each bus at its mix in the layout (%s) plus its option, at 100%% and 50%% (off: %s)"
			% [", ".join(mixes), ", ".join(off)])


## One change at a time, each from no file: every setter saves the whole file, so a setter that did
## not save would be hidden by the next one's save.
func _each_change_is_saved_and_read_back() -> bool:
	var outcomes: PackedStringArray = []
	var all_read_back: bool = true
	var version: Variant = null
	for change: String in ["SFX volume", "window mode", "window size", "V-Sync", "frame rate cap"]:
		_delete_test_file()
		var settings: GameSettings = await _new_settings()
		match change:
			"SFX volume":
				settings.set_volume(&"SFX", 0.4)
			"window mode":
				settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
				settings.keep_window()
			"window size":
				settings.preview_window_size(TRIED_SIZE)
				settings.keep_window()
			"V-Sync":
				settings.set_vsync(false)
			"frame rate cap":
				settings.set_fps_cap(&"240")
		settings.queue_free()
		var file: ConfigFile = ConfigFile.new()
		if file.load(TEST_PATH) == OK:
			version = file.get_value("meta", "version")
		var again: GameSettings = await _new_settings()
		var read_back: bool = false
		match change:
			"SFX volume":
				read_back = is_equal_approx(again.get_volume(&"SFX"), 0.4)
			"window mode":
				read_back = again.get_window_mode() == GameSettings.WINDOW_WINDOWED
			"window size":
				read_back = again.get_window_size() == TRIED_SIZE
			"V-Sync":
				read_back = not again.is_vsync_on()
			"frame rate cap":
				read_back = again.get_fps_cap() == &"240"
		again.reset_to_defaults()
		again.queue_free()
		all_read_back = all_read_back and read_back
		outcomes.append("%s %s" % [change, read_back])
	return report(version == GameSettings.FILE_VERSION and all_read_back,
			"Saved with version %s, and read back by a new settings node: %s"
			% [version, ", ".join(outcomes)])


## Music at 0.5, V-Sync off, the screen shake at 0.25 and the custom profile with Jump on J are
## chosen; Master is set to 0.7 and back to its default, so it is not a choice any more. The file
## holds its version and those choices, and nothing else.
func _only_the_choices_are_saved() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_volume(&"Music", 0.5)
	settings.set_vsync(false)
	settings.set_volume(&"Master", 0.7)
	settings.set_volume(&"Master", GameSettings.DEFAULT_VOLUME)
	settings.set_screen_shake(0.25)
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_J))
	var held: Dictionary = _file_contents()
	settings.set_input_profile(InputProfiles.DEFAULT_PROFILE)
	settings.queue_free()
	var expected: Dictionary = {
		"meta/version": GameSettings.FILE_VERSION,
		"audio/Music": 0.5,
		"display/vsync": false,
		"effects/screen_shake": 0.25,
		"controls/profile": "custom",
		"bindings/jump": PackedStringArray([InputProfiles.key(KEY_J)]),
	}
	return report(GameSettings.FILE_VERSION == 2 and _same_contents(held, expected),
			"Version %d; the file holds only the choices: %s (expected %s)"
			% [GameSettings.FILE_VERSION, held, expected])


## A file as version 1 saved it, every option in it, moves to version 2 as it is read: full screen
## on becomes borderless, what version 1 showed, and off leaves the new default; the options read
## back as they were, and the file on disk holds only the choices, each in its tab's section.
func _a_version_1_file_moves_to_version_2() -> bool:
	var outcomes: PackedStringArray = []
	var all_right: bool = true
	for fullscreen: bool in [true, false]:
		# Version 1 kept the cap as a number, 0 for no cap.
		var v1_fps_cap: int = 120 if fullscreen else 0
		_write_version_1_file(fullscreen, v1_fps_cap)
		var settings: GameSettings = await _new_settings()
		var mode: StringName = settings.get_window_mode()
		var fps_cap: StringName = settings.get_fps_cap()
		var read: Array = [settings.get_volume(&"Music"), settings.get_screen_shake(),
				settings.get_vibration(), settings.is_constant_vibration_on(),
				settings.is_hold_to_escape_on(), settings.get_input_profile(),
				settings.get_pad_buttons(), settings.get_bindings(&"jump")]
		var held: Dictionary = _file_contents()
		settings.set_input_profile(InputProfiles.DEFAULT_PROFILE)
		settings.queue_free()
		var expected_read: Array = [0.5, 0.5, 0.3, false, true, InputProfiles.CUSTOM,
				GameSettings.PAD_BUTTONS_PLAYSTATION, PackedStringArray([InputProfiles.key(KEY_J)])]
		var expected_held: Dictionary = {
			"meta/version": 2,
			"audio/Music": 0.5,
			"effects/screen_shake": 0.5,
			"controls/vibration": 0.3,
			"controls/constant_vibration": false,
			"controls/hold_to_escape": true,
			"controls/profile": "custom",
			"controls/pad_buttons": "playstation",
			"bindings/jump": PackedStringArray([InputProfiles.key(KEY_J)]),
		}
		var expected_mode: StringName = GameSettings.DEFAULT_WINDOW_MODE
		var expected_cap: StringName = GameSettings.DEFAULT_FPS_CAP
		if fullscreen:
			expected_mode = GameSettings.WINDOW_BORDERLESS
			expected_held["display/window_mode"] = "borderless"
			expected_cap = &"120"
			expected_held["display/fps_cap"] = "120"
		var right: bool = (mode == expected_mode and fps_cap == expected_cap
				and read == expected_read and _same_contents(held, expected_held))
		all_right = all_right and right
		outcomes.append("full screen %s, cap %d: mode %s, cap %s, read %s, the file %s"
				% [fullscreen, v1_fps_cap, mode, fps_cap, read, held])
	return report(all_right, "A version 1 file moves to version 2: %s" % "; ".join(outcomes))


## A file from a later version than this one is read in the options this version knows; a change
## saves those, and leaves the version and what this version does not know as they were.
func _a_newer_file_is_read_in_what_this_version_knows() -> bool:
	var newer: int = GameSettings.FILE_VERSION + 1
	var file: ConfigFile = ConfigFile.new()
	file.set_value("meta", "version", newer)
	file.set_value("display", "vsync", false)
	file.set_value("display", "hdr", true)
	file.set_value("photosensitivity", "flashes", false)
	file.save(TEST_PATH)
	var settings: GameSettings = await _new_settings()
	var known: bool = not settings.is_vsync_on()
	settings.set_volume(&"Music", 0.5)
	settings.reset_to_defaults()
	settings.set_volume(&"Music", 0.5)
	settings.queue_free()
	var held: Dictionary = _file_contents()
	var expected: Dictionary = {
		"meta/version": newer,
		"audio/Music": 0.5,
		"display/hdr": true,
		"photosensitivity/flashes": false,
	}
	return report(known and _same_contents(held, expected),
			"A version %d file: V-Sync off read %s; after a change and a reset, it holds %s (expected %s)"
			% [newer, known, held, expected])


## A window mode or size being tried shows in the settings, but the file never has it: not when
## another option is saved meanwhile, not after a revert, which brings back the kept ones, and not
## when the settings node goes with a mode still being tried. Kept, it is saved.
func _a_window_mode_or_size_being_tried_is_never_saved() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.preview_window_size(TRIED_SIZE)
	var tried: bool = (settings.get_window_mode() == GameSettings.WINDOW_WINDOWED
			and settings.get_window_size() == TRIED_SIZE and settings.is_window_pending())
	settings.set_volume(&"Music", 0.5)
	var unsaved_while_tried: bool = not _file_holds_the_window()
	settings.revert_window()
	var reverted: bool = (settings.get_window_mode() == GameSettings.DEFAULT_WINDOW_MODE
			and settings.get_window_size() == GameSettings.DEFAULT_WINDOW_SIZE
			and not settings.is_window_pending() and not _file_holds_the_window())
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.preview_window_size(TRIED_SIZE)
	settings.keep_window()
	var held: Dictionary = _file_contents()
	var kept: bool = (not settings.is_window_pending()
			and held.get("display/window_mode") == "windowed"
			and held.get("display/window_size") == TRIED_SIZE)
	settings.preview_window_mode(GameSettings.WINDOW_BORDERLESS)
	settings.queue_free()
	var again: GameSettings = await _new_settings()
	var read_back: bool = (again.get_window_mode() == GameSettings.WINDOW_WINDOWED
			and again.get_window_size() == TRIED_SIZE and not again.is_window_pending())
	again.reset_to_defaults()
	again.queue_free()
	return report(tried and unsaved_while_tried and reverted and kept and read_back,
			("Tried: shown %s, not saved with another change %s; reverted to the defaults and "
			+ "unsaved %s; kept and saved %s; a mode left being tried is not read back %s")
			% [tried, unsaved_while_tried, reverted, kept, read_back])


## The room is the screen's usable area: 2560×1392 is a 1440p screen less a 48 px taskbar, and
## 1920×1080 one whose taskbar hides. A size as big as the room never comes back. The window's frame
## counts: on a 2048×1152 screen, 1920×1080 fits the room alone but not with its 39 px title bar.
## The list of sizes holds those that fit, or the smallest when none does.
func _the_window_size_fits_below_the_screen() -> bool:
	var no_frame: Vector2i = Vector2i.ZERO
	var cases: Array[Array] = [
		[GameSettings.DEFAULT_WINDOW_SIZE, Vector2i(2560, 1392), no_frame, Vector2i(1920, 1080)],
		[Vector2i(1920, 1080), Vector2i(1920, 1032), no_frame, Vector2i(1600, 900)],
		[Vector2i(1920, 1080), Vector2i(1920, 1080), no_frame, Vector2i(1600, 900)],
		[Vector2i(1280, 720), Vector2i(3840, 2112), no_frame, Vector2i(1280, 720)],
		[Vector2i(2560, 1440), Vector2i(3840, 2112), no_frame, Vector2i(2560, 1440)],
		[Vector2i(1600, 900), Vector2i(1024, 740), no_frame, Vector2i(1280, 720)],
		[Vector2i(1920, 1080), Vector2i(2048, 1104), no_frame, Vector2i(1920, 1080)],
		[Vector2i(1920, 1080), Vector2i(2048, 1104), MEASURED_FRAME, Vector2i(1600, 900)],
		[GameSettings.DEFAULT_WINDOW_SIZE, Vector2i(2560, 1392), MEASURED_FRAME, Vector2i(1920, 1080)],
	]
	var wrong: PackedStringArray = []
	for case: Array in cases:
		var fitted: Vector2i = GameSettings.fit_window_size(case[0], case[1], case[2])
		if fitted != case[3]:
			wrong.append("%s in %s with a frame of %s gave %s, not %s"
					% [case[0], case[1], case[2], fitted, case[3]])
	var lists: Array[Array] = [
		[Vector2i(2560, 1392), MEASURED_FRAME,
				[Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]],
		[Vector2i(1920, 1032), MEASURED_FRAME, [Vector2i(1280, 720), Vector2i(1600, 900)]],
		[Vector2i(1024, 740), no_frame, [Vector2i(1280, 720)]],
	]
	for list: Array in lists:
		var fit: Array[Vector2i] = GameSettings.window_sizes_that_fit(list[0], list[1])
		if fit != Array(list[2], TYPE_VECTOR2I, &"", null):
			wrong.append("the sizes in %s with a frame of %s were %s, not %s"
					% [list[0], list[1], fit, list[2]])
	return report(wrong.is_empty() and GameSettings.DEFAULT_WINDOW_SIZE in GameSettings.WINDOW_SIZES,
			"The window's size fits below the screen in %d cases, and the lists in %d (wrong: %s)"
			% [cases.size(), lists.size(), "; ".join(wrong)])


## The display's rate is kept by its name, so the cap follows the screen the game is on; the other
## caps by id. Applied, each gives the engine its frames a second: none 0, a number itself, and the
## display's rate the screen's refresh rate rounded, or 60 when the screen does not say (-1).
func _the_frame_rate_cap_is_kept_by_id_and_the_display_rate_by_name() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_fps_cap(GameSettings.FPS_CAP_DISPLAY_RATE)
	var held: Dictionary = _file_contents()
	var by_name: bool = held.get("display/fps_cap") == "display_rate"
	var applied: bool = (Engine.max_fps == settings.get_display_rate()
			and settings.get_display_rate() > 0 and settings.get_max_fps() == Engine.max_fps)
	settings.set_fps_cap(&"60")
	var fixed: bool = _file_contents().get("display/fps_cap") == "60" and Engine.max_fps == 60
	settings.reset_to_defaults()
	settings.queue_free()
	var cases: Array[Array] = [
		[GameSettings.FPS_CAP_NONE, 144.0, 0],
		[GameSettings.FPS_CAP_DISPLAY_RATE, 143.9, 144],
		[GameSettings.FPS_CAP_DISPLAY_RATE, 239.96, 240],
		[GameSettings.FPS_CAP_DISPLAY_RATE, -1.0, 60],
		[&"60", 240.0, 60],
		[&"240", 60.0, 240],
	]
	var wrong: PackedStringArray = []
	for case: Array in cases:
		var frames: int = GameSettings.fps_cap_frames(case[0], case[1])
		if frames != case[2]:
			wrong.append("%s at %.2f Hz gave %d, not %d" % [case[0], case[1], frames, case[2]])
	var offered: bool = (GameSettings.FPS_CAPS[0] == GameSettings.FPS_CAP_NONE
			and GameSettings.FPS_CAPS[1] == GameSettings.FPS_CAP_DISPLAY_RATE
			and GameSettings.DEFAULT_FPS_CAP == GameSettings.FPS_CAP_NONE)
	return report(by_name and applied and fixed and offered and wrong.is_empty(),
			("The display's rate saved by name %s (the file %s) and applied %s; 60 saved as \"60\" "
			+ "and applied %s; no limit first and the default, the display's rate second %s; "
			+ "frames from %d cases (wrong: %s)")
			% [by_name, held, applied, fixed, offered, cases.size(), "; ".join(wrong)])


## The file starts well and breaks halfway, so a reader that kept what it read before the break
## would take Master at 0.3.
func _a_broken_file_gives_the_defaults() -> bool:
	_write_test_file("[audio]\nMaster=0.3\nthis is = = not [ a setting\n")
	var settings: GameSettings = await _new_settings()
	var values: bool = _has_the_defaults(settings)
	settings.queue_free()
	return report(values, "A broken file: every option its default %s" % values)


func _wrong_values_in_the_file_are_put_right() -> bool:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("meta", "version", GameSettings.FILE_VERSION)
	file.set_value("audio", "Master", 3.0)
	file.set_value("audio", "Music", -1.0)
	file.set_value("audio", "SFX", "loud")
	file.set_value("audio", "Ambience", 1)
	file.set_value("audio", "UI", NAN)
	file.set_value("display", "window_mode", "fullscreen")
	file.set_value("display", "window_size", Vector2i(1000, 1000))
	file.set_value("display", "vsync", 0)
	file.set_value("display", "fps_cap", 75)
	file.save(TEST_PATH)
	var settings: GameSettings = await _new_settings()
	var got: Array = [settings.get_volume(&"Master"), settings.get_volume(&"Music"),
			settings.get_volume(&"SFX"), settings.get_volume(&"Ambience"),
			settings.get_volume(&"UI"), settings.get_window_mode(), settings.get_window_size(),
			settings.is_vsync_on(), settings.get_fps_cap()]
	settings.set_fps_cap(&"75")
	var cap_by_code: StringName = settings.get_fps_cap()
	settings.set_volume(&"Music", NAN)
	var nan_by_code: float = settings.get_volume(&"Music")
	settings.preview_window_mode(&"fullscreen")
	settings.preview_window_size(Vector2i(1000, 1000))
	var window_by_code: bool = (settings.get_window_mode() == GameSettings.DEFAULT_WINDOW_MODE
			and settings.get_window_size() == GameSettings.DEFAULT_WINDOW_SIZE
			and not settings.is_window_pending())
	settings.queue_free()
	var expected: Array = [1.0, 0.0, 1.0, 1.0, 1.0, GameSettings.DEFAULT_WINDOW_MODE,
			GameSettings.DEFAULT_WINDOW_SIZE, true, GameSettings.DEFAULT_FPS_CAP]
	return report(got == expected and cap_by_code == GameSettings.DEFAULT_FPS_CAP
			and nan_by_code == 1.0 and window_by_code,
			("Wrong values put right: Master 3.0, Music -1.0, SFX \"loud\", Ambience 1, UI nan, window "
			+ "mode \"fullscreen\", window size 1000×1000, V-Sync 0, cap 75 (a number, not an id) "
			+ "read as %s; set by code, a cap of 75 gives %s, a volume of nan %.1f, and the mode and "
			+ "size not on offer leave the window as it was %s")
			% [got, cap_by_code, nan_by_code, window_by_code])


## Show Hidden (#253) and Hold To Escape (#246), the accessibility switches: off by default, so on is
## what must survive a save, and a wrong type in the file must not turn one on.
func _the_switches_are_saved_read_back_and_put_right() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_show_hidden(true)
	settings.set_hold_to_escape(true)
	settings.queue_free()
	var again: GameSettings = await _new_settings()
	var read_back: Array = [again.is_show_hidden_on(), again.is_hold_to_escape_on()]
	again.reset_to_defaults()
	again.queue_free()
	var file: ConfigFile = ConfigFile.new()
	file.set_value("accessibility", "show_hidden", "yes")
	file.set_value("accessibility", "hold_to_escape", 1)
	file.save(TEST_PATH)
	var wrong: GameSettings = await _new_settings()
	var put_right: Array = [wrong.is_show_hidden_on(), wrong.is_hold_to_escape_on()]
	wrong.queue_free()
	return report(read_back == [true, true] and put_right == [false, false],
			("Show Hidden and Hold To Escape turned on, read back by a new settings node: %s "
			+ "(expected [true, true]); \"yes\" and 1 in the file read as %s (expected [false, false])")
			% [read_back, put_right])


## The crucifix's toggle (#340): off by default, since holding is the crucifix as designed. On is
## what must survive a save, a wrong type in the file must not turn it on, and a reset of the
## Controls tab's options turns it back off.
func _the_crucifix_toggle_is_off_saved_read_back_and_put_right() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var by_default: bool = settings.is_crucifix_toggle_on()
	settings.set_crucifix_toggle(true)
	settings.queue_free()
	var again: GameSettings = await _new_settings()
	var read_back: bool = again.is_crucifix_toggle_on()
	again.reset_options({GameSettings.SECTION_CONTROLS: PackedStringArray(["crucifix_toggle"])})
	var after_reset: bool = again.is_crucifix_toggle_on()
	again.queue_free()
	var file: ConfigFile = ConfigFile.new()
	file.set_value("meta", "version", GameSettings.FILE_VERSION)
	file.set_value(GameSettings.SECTION_CONTROLS, "crucifix_toggle", 1)
	file.save(TEST_PATH)
	var wrong: GameSettings = await _new_settings()
	var put_right: bool = wrong.is_crucifix_toggle_on()
	wrong.queue_free()
	return report(not by_default and read_back and not after_reset and not put_right,
			("Crucifix toggle: on by default %s (expected false); turned on, read back %s; after a "
			+ "reset %s; 1 in the file reads as %s (expected false)")
			% [by_default, read_back, after_reset, put_right])


## option_changed says which option changed, by section and key, once for each change of value:
## from a setter and from a reset, and not for a value set again as it was.
func _a_change_of_value_says_which_option_once() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var heard: Array[String] = []
	settings.option_changed.connect(func(section: String, key: String) -> void:
			heard.append("%s/%s" % [section, key]))
	settings.set_cinematic_bars(false)
	settings.set_cinematic_bars(false)
	settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	var from_setter: Array[String] = heard.duplicate()
	heard.clear()
	settings.reset_options({GameSettings.SECTION_EFFECTS: PackedStringArray(["cinematic_bars",
			"reduce_motion"])})
	var from_reset: Array[String] = heard.duplicate()
	settings.queue_free()
	var bars: String = "%s/cinematic_bars" % GameSettings.SECTION_EFFECTS
	return report(from_setter == [bars] and from_reset == [bars],
			("option_changed: twice off and Reduce motion set to its default gave %s; a reset of both"
			+ " gave %s (expected [%s] each)") % [from_setter, from_reset, bars])


## Reading the file says, by option_changed, only the options it held wrongly and put right: a
## switch of the wrong type ("yes") and a volume out of 0 to 1. One it holds well says nothing.
func _reading_the_file_says_only_what_it_put_right() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var file: ConfigFile = ConfigFile.new()
	file.set_value("meta", "version", GameSettings.FILE_VERSION)
	file.set_value(GameSettings.SECTION_EFFECTS, "cinematic_bars", "yes")
	file.set_value("audio", "Master", 3.0)
	file.set_value(GameSettings.SECTION_EFFECTS, "reduce_motion", true)
	file.save(TEST_PATH)
	var heard: Array[String] = []
	settings.option_changed.connect(func(section: String, key: String) -> void:
			heard.append("%s/%s" % [section, key]))
	settings.load_from_file()
	settings.queue_free()
	heard.sort()
	var bars: String = "%s/cinematic_bars" % GameSettings.SECTION_EFFECTS
	var expected: Array[String] = ["audio/Master", bars]
	expected.sort()
	return report(heard == expected,
			("Reading a file with cinematic_bars \"yes\", Master 3.0 and reduce_motion true:"
			+ " heard %s (expected %s)") % [heard, expected])


## The flashes, the five effects switches, mono, the sound in the background and the pause when the
## window loses the focus start at their defaults; each, moved off it, is read back by a new
## settings node.
func _the_effects_audio_and_focus_options_start_at_defaults_and_are_read_back() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var defaults: Array = _effects_audio_and_focus_options(settings)
	settings.set_flashes(0.25)
	settings.set_motion_blur(false)
	settings.set_reduce_motion(true)
	settings.set_cinematic_bars(false)
	settings.set_background_motion(false)
	settings.set_reduced_particles(true)
	settings.set_mono(true)
	settings.set_background_sound(false)
	settings.set_pause_on_focus_loss(false)
	settings.queue_free()
	var again: GameSettings = await _new_settings()
	var read_back: Array = _effects_audio_and_focus_options(again)
	again.reset_to_defaults()
	again.queue_free()
	var expected_defaults: Array = [1.0, true, false, true, true, false, false, true, true]
	var expected_back: Array = [0.25, false, true, false, false, true, true, false, false]
	return report(defaults == expected_defaults and read_back == expected_back,
			("Flashes, motion blur, reduce motion, cinematic bars, background motion, fewer "
			+ "particles, mono, sound in the background and pause when unfocused: at the start %s "
			+ "(expected %s), read back %s (expected %s)")
			% [defaults, expected_defaults, read_back, expected_back])


func _effects_audio_and_focus_options(settings: GameSettings) -> Array:
	return [settings.get_flashes(), settings.is_motion_blur_on(), settings.is_reduce_motion_on(),
			settings.is_cinematic_bars_on(), settings.is_background_motion_on(),
			settings.is_reduced_particles_on(), settings.is_mono_on(),
			settings.is_background_sound_on(), settings.is_pause_on_focus_loss_on()]


## Off, Fewer particles leaves each emitter all its particles; on, it gives each half of them,
## rounded, and never fewer than one. An emitter of none stays at none.
func _fewer_particles_halves_an_emitter_and_leaves_it_at_least_one() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var fulls: Array[int] = [70, 10, 3, 1, 0]
	var off: Array[int] = []
	var on: Array[int] = []
	for full: int in fulls:
		off.append(settings.particle_amount(full))
	settings.set_reduced_particles(true)
	for full: int in fulls:
		on.append(settings.particle_amount(full))
	settings.reset_to_defaults()
	settings.queue_free()
	var expected_on: Array[int] = [35, 5, 2, 1, 0]
	return report(off == fulls and on == expected_on,
			"Fewer particles: emitters of %s give %s off and %s on (expected %s)"
			% [fulls, off, on, expected_on])


## Off, the Master bus has no mono effect. On, it has one, a stereo enhance with no pan pullout,
## which mixes both channels into one, enabled; a new settings node that reads mono back finds it
## there and adds no other; off again, it is gone.
func _mono_mixes_the_master_bus_into_one_channel_and_off_takes_it_away() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var off: Array[AudioEffectStereoEnhance] = _master_mono_effects()
	settings.set_mono(true)
	var on: Array[AudioEffectStereoEnhance] = _master_mono_effects()
	var pullout: float = on[0].pan_pullout if on.size() == 1 else -1.0
	var enabled: bool = (on.size() == 1
			and AudioServer.is_bus_effect_enabled(_master(), _effect_index(on[0])))
	settings.queue_free()
	var again: GameSettings = await _new_settings()
	var read_back: Array[AudioEffectStereoEnhance] = _master_mono_effects()
	again.set_mono(false)
	var off_again: Array[AudioEffectStereoEnhance] = _master_mono_effects()
	again.reset_to_defaults()
	again.queue_free()
	return report(off.is_empty() and on.size() == 1 and pullout == 0.0 and enabled
			and read_back == on and off_again.is_empty(),
			("Mono: the Master bus has %d mono effects off, %d on (pan pullout %.2f, enabled %s), "
			+ "the same one for a new settings node %s, and %d off again")
			% [off.size(), on.size(), pullout, enabled, read_back == on, off_again.size()])


## With the sound in the background on, losing the focus leaves the Master bus playing. Off, losing
## it mutes the bus and getting it back unmutes it; and turned on while the focus is lost, the bus
## plays at once.
func _without_the_sound_in_the_background_losing_the_focus_mutes_the_game() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var on_unfocused: bool = AudioServer.is_bus_mute(_master())
	settings.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	settings.set_background_sound(false)
	var off_focused: bool = AudioServer.is_bus_mute(_master())
	settings.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var off_unfocused: bool = AudioServer.is_bus_mute(_master())
	settings.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var off_refocused: bool = AudioServer.is_bus_mute(_master())
	settings.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	settings.set_background_sound(true)
	var turned_on_unfocused: bool = AudioServer.is_bus_mute(_master())
	settings.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	settings.reset_to_defaults()
	settings.queue_free()
	return report(not on_unfocused and not off_focused and off_unfocused and not off_refocused
			and not turned_on_unfocused,
			("Sound in the background: the Master bus is muted with it on and the focus lost %s; "
			+ "with it off, focused %s, the focus lost %s, back %s; turned on with the focus "
			+ "lost %s") % [on_unfocused, off_focused, off_unfocused, off_refocused,
			turned_on_unfocused])


func _master() -> int:
	return AudioServer.get_bus_index(&"Master")


## The stereo enhance effects on the Master bus, in its order.
func _master_mono_effects() -> Array[AudioEffectStereoEnhance]:
	var effects: Array[AudioEffectStereoEnhance] = []
	for index: int in AudioServer.get_bus_effect_count(_master()):
		var effect: AudioEffectStereoEnhance = (AudioServer.get_bus_effect(_master(), index)
				as AudioEffectStereoEnhance)
		if effect != null:
			effects.append(effect)
	return effects


## Where effect is on the Master bus; -1 if it is not there.
func _effect_index(effect: AudioEffect) -> int:
	for index: int in AudioServer.get_bus_effect_count(_master()):
		if AudioServer.get_bus_effect(_master(), index) == effect:
			return index
	return -1


## Gamepad buttons starts on Automatic, PlayStation is read back by a new settings node, and an id
## that is not one, in the file or handed to the setter, gives or keeps a valid one.
func _the_gamepad_buttons_are_saved_read_back_and_put_right() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var first: StringName = settings.get_pad_buttons()
	settings.set_pad_buttons(GameSettings.PAD_BUTTONS_PLAYSTATION)
	settings.queue_free()
	var again: GameSettings = await _new_settings()
	var read_back: StringName = again.get_pad_buttons()
	again.queue_free()
	var file: ConfigFile = ConfigFile.new()
	file.set_value("input", "pad_buttons", "gamecube")
	file.save(TEST_PATH)
	var wrong: GameSettings = await _new_settings()
	var put_right: StringName = wrong.get_pad_buttons()
	wrong.set_pad_buttons(GameSettings.PAD_BUTTONS_XBOX)
	wrong.set_pad_buttons(&"gamecube")
	var kept: StringName = wrong.get_pad_buttons()
	wrong.queue_free()
	return report(first == GameSettings.PAD_BUTTONS_AUTO
			and read_back == GameSettings.PAD_BUTTONS_PLAYSTATION
			and put_right == GameSettings.PAD_BUTTONS_AUTO and kept == GameSettings.PAD_BUTTONS_XBOX,
			("Gamepad buttons starts on %s (expected auto), PlayStation read back as %s, \"gamecube\" "
			+ "in the file reads as %s (expected auto), and handed to the setter keeps %s (expected xbox)")
			% [first, read_back, put_right, kept])


func _reset_brings_back_the_defaults_and_saves_them() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_volume(&"Master", 0.5)
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.preview_window_size(TRIED_SIZE)
	settings.keep_window()
	settings.set_vsync(false)
	settings.set_fps_cap(&"60")
	settings.reset_to_defaults()
	var values: bool = _has_the_defaults(settings)
	var applied: bool = _is_applied(settings)
	settings.queue_free()
	var again: GameSettings = await _new_settings()
	var saved: bool = _has_the_defaults(again)
	again.queue_free()
	return report(values and applied and saved,
			"Reset: every option its default %s, applied %s, saved %s" % [values, applied, saved])


## Reset brings back the controls too: the profile, the gamepad's buttons and the custom bindings,
## in Settings and in the Input Map, where Jump loses J; the file then holds its version alone.
func _reset_brings_back_the_controls_too() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_J))
	settings.set_pad_buttons(GameSettings.PAD_BUTTONS_XBOX)
	settings.reset_to_defaults()
	var profile: bool = settings.get_input_profile() == InputProfiles.DEFAULT_PROFILE
	var pad: bool = settings.get_pad_buttons() == GameSettings.DEFAULT_PAD_BUTTONS
	var j_gone: bool = not _jump_has_j()
	var held: Array = _file_contents().keys()
	settings.set_input_profile(InputProfiles.CUSTOM)
	var custom: bool = settings.get_bindings(&"jump") == _default_jump()
	settings.reset_to_defaults()
	settings.queue_free()
	await process_frame
	return report(profile and pad and j_gone and custom and held == ["meta/version"],
			("Reset: the default profile %s, the gamepad's buttons %s, J off Jump %s, the custom "
			+ "profile back to the default's %s; the file holds %s (only meta/version)")
			% [profile, pad, j_gone, custom, held])


## A reset of some options, as a tab of the options menu asks for: those go back to their defaults,
## applied and saved, and the rest is left as it was. The window's mode and size among them are only
## tried: the file still holds the ones kept, revert_window brings those back, and keep_window keeps
## the defaults. With the bindings, the custom profile's go back to the default profile's, and the
## profile stays the custom one.
func _a_reset_of_some_options_leaves_the_rest_and_only_tries_the_window() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_volume(&"Music", 0.3)
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.preview_window_size(TRIED_SIZE)
	settings.keep_window()
	settings.set_vsync(false)
	settings.set_fps_cap(&"60")
	var display: Dictionary[String, PackedStringArray] = {
		GameSettings.SECTION_DISPLAY: PackedStringArray(["window_mode", "window_size", "vsync",
				"fps_cap"]),
	}
	settings.reset_options(display)
	var held: Dictionary = _file_contents()
	var back: bool = (settings.is_vsync_on() == GameSettings.DEFAULT_VSYNC
			and settings.get_fps_cap() == GameSettings.DEFAULT_FPS_CAP
			and Engine.max_fps == settings.get_max_fps()
			and not held.has("display/vsync") and not held.has("display/fps_cap"))
	var rest_left: bool = is_equal_approx(settings.get_volume(&"Music"), 0.3) and held.has("audio/Music")
	var tried: bool = (settings.get_window_mode() == GameSettings.DEFAULT_WINDOW_MODE
			and settings.get_window_size() == GameSettings.DEFAULT_WINDOW_SIZE
			and settings.is_window_pending() and held.get("display/window_mode") == "windowed")
	settings.revert_window()
	var reverted: bool = (settings.get_window_mode() == GameSettings.WINDOW_WINDOWED
			and settings.get_window_size() == TRIED_SIZE and not settings.is_window_pending())
	settings.reset_options(display)
	settings.keep_window()
	var kept: bool = (settings.get_window_mode() == GameSettings.DEFAULT_WINDOW_MODE
			and not settings.is_window_pending() and not _file_holds_the_window())
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_J))
	settings.reset_options({}, true)
	var bindings: bool = (settings.get_bindings(&"jump") == _default_jump() and not _jump_has_j()
			and settings.get_input_profile() == InputProfiles.CUSTOM)
	settings.reset_to_defaults()
	settings.queue_free()
	await process_frame
	return report(back and rest_left and tried and reverted and kept and bindings,
			("Display's options reset: V-Sync and the cap back, applied and saved %s; Music left %s; "
			+ "the default mode and size tried, the file still windowed %s; reverted %s; kept %s; "
			+ "the bindings reset, the profile still custom %s")
			% [back, rest_left, tried, reverted, kept, bindings])


## The autoload, and a new settings node left on the player's file, keep to memory in the tests:
## both have no path, start from the defaults, and a change to either leaves the player's file as
## it was, by its text and the time it was last written.
func _in_the_tests_the_players_file_is_neither_read_nor_written() -> bool:
	var before: Array = player_file_state()
	var autoload: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	var autoload_in_memory: bool = autoload != null and autoload.path.is_empty()
	var settings: GameSettings = SETTINGS_SCRIPT.new() as GameSettings
	root.add_child(settings)
	await process_frame
	var node_in_memory: bool = settings.path.is_empty() and _has_the_defaults(settings)
	settings.set_volume(&"Music", 0.3)
	settings.set_input_profile(InputProfiles.CUSTOM)
	if autoload != null:
		autoload.set_vsync(not autoload.is_vsync_on())
		autoload.set_vsync(not autoload.is_vsync_on())
	settings.queue_free()
	await process_frame
	var untouched: bool = player_file_state() == before
	return report(autoload_in_memory and node_in_memory and untouched,
			"In the tests: the autoload in memory %s, a new node on the player's file in memory and on the defaults %s, the player's file untouched %s"
			% [autoload_in_memory, node_in_memory, untouched])


## A settings node of the tests' own, on the test file, in the tree, where it reads the file.
func _new_settings() -> GameSettings:
	var settings: GameSettings = SETTINGS_SCRIPT.new() as GameSettings
	settings.path = TEST_PATH
	root.add_child(settings)
	await process_frame
	return settings


func _has_the_defaults(settings: GameSettings) -> bool:
	for bus: StringName in GameSettings.BUSES:
		if settings.get_volume(bus) != GameSettings.DEFAULT_VOLUME:
			return false
	return (settings.get_window_mode() == GameSettings.DEFAULT_WINDOW_MODE
			and settings.get_window_size() == GameSettings.DEFAULT_WINDOW_SIZE
			and settings.is_vsync_on() == GameSettings.DEFAULT_VSYNC
			and settings.get_fps_cap() == GameSettings.DEFAULT_FPS_CAP)


## Whether the audio and the engine show what the options say. The window and V-Sync are left out:
## they do nothing without a window.
func _is_applied(settings: GameSettings) -> bool:
	for bus: StringName in GameSettings.BUSES:
		var volume: float = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))
		var expected: float = settings.get_volume(bus) * db_to_linear(_layout_db(bus))
		if absf(volume - expected) > VOLUME_TOLERANCE:
			return false
	return Engine.max_fps == settings.get_max_fps()


## The bus's volume in the project's bus layout, in dB, read from the file: 0 when it is not set.
func _layout_db(bus: StringName) -> float:
	var layout: AudioBusLayout = load(BUS_LAYOUT_PATH) as AudioBusLayout
	var stored: Variant = layout.get("bus/%d/volume_db" % AudioServer.get_bus_index(bus))
	return stored if stored is float else 0.0


## A file as version 1 saved it, with every option: Music, the screen shake and the vibration at
## 0.5, 0.5 and 0.3, constant vibration off, Hold to escape on, the custom profile with Jump on J,
## the PlayStation buttons, full screen and the frame rate cap (a number, 0 for none) as given, and
## the rest at its default.
func _write_version_1_file(fullscreen: bool, fps_cap: int) -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("meta", "version", 1)
	for bus: StringName in GameSettings.BUSES:
		file.set_value("audio", bus, 0.5 if bus == &"Music" else GameSettings.DEFAULT_VOLUME)
	file.set_value("display", "fullscreen", fullscreen)
	file.set_value("display", "vsync", GameSettings.DEFAULT_VSYNC)
	file.set_value("display", "fps_cap", fps_cap)
	file.set_value("accessibility", "screen_shake", 0.5)
	file.set_value("accessibility", "vibration", 0.3)
	file.set_value("accessibility", "constant_vibration", false)
	file.set_value("accessibility", "hold_to_escape", true)
	file.set_value("accessibility", "show_hidden", false)
	file.set_value("input", "profile", "custom")
	file.set_value("input", "pad_buttons", "playstation")
	var bindings: Dictionary[StringName, PackedStringArray] = \
			InputProfiles.preset(InputProfiles.DEFAULT_PROFILE)
	bindings[&"jump"] = PackedStringArray([InputProfiles.key(KEY_J)])
	for action: StringName in InputProfiles.ACTIONS:
		file.set_value("input_custom", action, bindings[action])
	file.save(TEST_PATH)


## What the test file holds, as "section/key" to value; empty when there is no file.
func _file_contents() -> Dictionary:
	var contents: Dictionary = {}
	var file: ConfigFile = ConfigFile.new()
	if file.load(TEST_PATH) != OK:
		return contents
	for section: String in file.get_sections():
		for key: String in file.get_section_keys(section):
			contents["%s/%s" % [section, key]] = file.get_value(section, key)
	return contents


## Whether both hold the same keys with values of the same type and equal, in any order: "custom"
## and &"custom" differ, so the file must keep ids as plain text.
func _same_contents(held: Dictionary, expected: Dictionary) -> bool:
	if held.size() != expected.size():
		return false
	for key: String in expected:
		if not held.has(key) or typeof(held[key]) != typeof(expected[key]) \
				or held[key] != expected[key]:
			return false
	return true


## Jump's keys in the default profile.
func _default_jump() -> PackedStringArray:
	return InputProfiles.preset(InputProfiles.DEFAULT_PROFILE).get(&"jump", PackedStringArray())


## Whether the Input Map has J on Jump.
func _jump_has_j() -> bool:
	for event: InputEvent in InputMap.action_get_events(&"jump"):
		var key: InputEventKey = event as InputEventKey
		if key != null and (key.physical_keycode == KEY_J or key.keycode == KEY_J):
			return true
	return false


func _file_holds_the_window() -> bool:
	var held: Dictionary = _file_contents()
	return held.has("display/window_mode") or held.has("display/window_size")


func _write_test_file(text: String) -> void:
	var file: FileAccess = FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _delete_test_file() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
