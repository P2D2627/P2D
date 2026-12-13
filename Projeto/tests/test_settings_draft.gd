extends "res://tests/support/player_test.gd"

const SETTINGS_SCRIPT: GDScript = preload("res://scenes/autoload/settings.gd")
const TEST_PATH: String = "user://test_settings_draft.cfg"
const UNWRITABLE_PATH: String = "user://no_such_folder/test_settings_draft.cfg"
const SAVED_SFX: float = 0.4
const DRAFT_SFX: float = 0.7
const SAVED_MUSIC: float = 0.3
const DB_PRECISION: float = 0.001

var _changed: Array[String] = []
var _draft_changes: int = 0


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _a_draft_shows_at_once_and_is_saved_only_by_apply())
	results.append(await _discard_brings_back_the_saved_choices_and_says_which())
	results.append(await _keep_reset_and_remap_go_into_the_draft())
	results.append(await _a_choice_set_back_is_no_change())
	results.append(await _closing_drops_what_was_not_applied_and_saving_comes_back())
	results.append(await _opening_the_draft_again_keeps_what_was_saved())
	results.append(await _an_apply_that_cannot_save_leaves_the_changes_pending())
	results.append(await _discard_brings_back_the_input_map_and_every_bus_level())
	_delete_test_file()
	finish(results)


func _a_draft_shows_at_once_and_is_saved_only_by_apply() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var db_before: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"SFX"))
	settings.open_draft()
	settings.set_volume(&"SFX", DRAFT_SFX)
	var shown: bool = (is_equal_approx(settings.get_volume(&"SFX"), DRAFT_SFX)
			and AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"SFX")) != db_before)
	var unsaved: bool = not _file_holds(GameSettings.SECTION_AUDIO, "SFX")
	var pending: bool = settings.has_draft_changes()
	var told: int = _draft_changes
	settings.apply_draft()
	var saved: bool = is_equal_approx(_file_value(GameSettings.SECTION_AUDIO, "SFX", 0.0), DRAFT_SFX)
	var clean: bool = not settings.has_draft_changes()
	settings.close_draft()
	settings.queue_free()
	return report(shown and unsaved and pending and told > 0 and saved and clean,
			"A draft shows at once %s, is not saved %s, has changes %s, told %d times; Apply saves %s and leaves no changes %s"
			% [shown, unsaved, pending, told, saved, clean])


func _discard_brings_back_the_saved_choices_and_says_which() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_volume(&"SFX", SAVED_SFX)
	settings.open_draft()
	settings.set_volume(&"SFX", DRAFT_SFX)
	settings.set_vsync(not GameSettings.DEFAULT_VSYNC)
	_changed.clear()
	settings.discard_draft()
	var back: bool = (is_equal_approx(settings.get_volume(&"SFX"), SAVED_SFX)
			and settings.is_vsync_on() == GameSettings.DEFAULT_VSYNC)
	var said: Array[String] = _changed.duplicate()
	said.sort()
	var expected: Array[String] = ["audio/SFX", "display/vsync"]
	var file_kept: bool = is_equal_approx(_file_value(GameSettings.SECTION_AUDIO, "SFX", 0.0), SAVED_SFX)
	var clean: bool = not settings.has_draft_changes()
	settings.close_draft()
	settings.queue_free()
	return report(back and said == expected and file_kept and clean,
			"Discard brings back the saved SFX and V-Sync %s, says %s (%s), leaves the file %s and no changes %s"
			% [back, said, expected, file_kept, clean])


func _keep_reset_and_remap_go_into_the_draft() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_volume(&"SFX", SAVED_SFX)
	settings.open_draft()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.keep_window()
	var kept_unsaved: bool = (not settings.is_window_pending()
			and not _file_holds(GameSettings.SECTION_DISPLAY, "window_mode")
			and settings.has_draft_changes())
	settings.discard_draft()
	var window_back: bool = (settings.get_window_mode() == GameSettings.DEFAULT_WINDOW_MODE
			and not settings.is_window_pending() and not settings.has_draft_changes())
	settings.reset_options(GameSettings.all_options(), true)
	var reset_unsaved: bool = (is_equal_approx(settings.get_volume(&"SFX"), GameSettings.DEFAULT_VOLUME)
			and _file_holds(GameSettings.SECTION_AUDIO, "SFX") and settings.has_draft_changes())
	settings.discard_draft()
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_J))
	var remap_unsaved: bool = (InputProfiles.key(KEY_J) in settings.get_bindings(&"jump")
			and not _file_holds(GameSettings.SECTION_CONTROLS, "profile")
			and not _file_has_section(GameSettings.SECTION_BINDINGS) and settings.has_draft_changes())
	settings.discard_draft()
	var remap_back: bool = (settings.get_input_profile() == InputProfiles.DEFAULT_PROFILE
			and not settings.has_draft_changes())
	settings.close_draft()
	settings.queue_free()
	return report(kept_unsaved and window_back and reset_unsaved and remap_unsaved and remap_back,
			"Keep goes into the draft %s and Discard takes it back %s; Reset goes into the draft %s; a remap goes into the draft %s and Discard takes it back %s"
			% [kept_unsaved, window_back, reset_unsaved, remap_unsaved, remap_back])


func _a_choice_set_back_is_no_change() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_volume(&"SFX", SAVED_SFX)
	settings.set_volume(&"Music", SAVED_MUSIC)
	settings.open_draft()
	settings.set_volume(&"SFX", GameSettings.DEFAULT_VOLUME)
	var changed: bool = settings.has_draft_changes()
	settings.set_volume(&"SFX", SAVED_SFX)
	var same: bool = not settings.has_draft_changes()
	settings.close_draft()
	settings.queue_free()
	return report(changed and same,
			"A choice moved has changes %s; set back to the saved value, in another order in the file, none %s"
			% [changed, same])


func _closing_drops_what_was_not_applied_and_saving_comes_back() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.open_draft()
	settings.set_volume(&"SFX", DRAFT_SFX)
	settings.close_draft()
	var dropped: bool = (is_equal_approx(settings.get_volume(&"SFX"), GameSettings.DEFAULT_VOLUME)
			and not settings.is_drafting() and not settings.has_draft_changes())
	settings.set_volume(&"SFX", SAVED_SFX)
	var saved_at_once: bool = is_equal_approx(_file_value(GameSettings.SECTION_AUDIO, "SFX", 0.0),
			SAVED_SFX)
	settings.queue_free()
	return report(dropped and saved_at_once,
			"Closing a draft drops what was not applied %s; with no draft, a change is saved at once %s"
			% [dropped, saved_at_once])


func _opening_the_draft_again_keeps_what_was_saved() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_volume(&"SFX", SAVED_SFX)
	settings.open_draft()
	settings.set_volume(&"SFX", DRAFT_SFX)
	settings.open_draft()
	var pending: bool = settings.has_draft_changes()
	settings.discard_draft()
	var back: bool = is_equal_approx(settings.get_volume(&"SFX"), SAVED_SFX)
	settings.close_draft()
	settings.queue_free()
	return report(pending and back, "Opening the draft again keeps the saved copy: still pending %s, discard goes back %s"
			% [pending, back])


func _an_apply_that_cannot_save_leaves_the_changes_pending() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.open_draft()
	settings.set_volume(&"SFX", DRAFT_SFX)
	settings.path = UNWRITABLE_PATH
	settings.apply_draft()
	var pending: bool = settings.has_draft_changes()
	settings.path = TEST_PATH
	settings.apply_draft()
	var saved: bool = (is_equal_approx(_file_value(GameSettings.SECTION_AUDIO, "SFX", 0.0), DRAFT_SFX)
			and not settings.has_draft_changes())
	settings.close_draft()
	settings.queue_free()
	return report(pending and saved, "An apply that cannot save leaves the changes pending %s; the next one saves %s"
			% [pending, saved])


func _discard_brings_back_the_input_map_and_every_bus_level() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	for bus: StringName in GameSettings.BUSES:
		settings.set_volume(bus, SAVED_SFX)
	var levels_before: Array[float] = _bus_levels()
	var jump_before: Array[String] = _events_of(&"jump")
	settings.open_draft()
	for bus: StringName in GameSettings.BUSES:
		settings.set_volume(bus, DRAFT_SFX)
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_J))
	var levels_in_the_draft: Array[float] = _bus_levels()
	var jump_in_the_draft: Array[String] = _events_of(&"jump")
	settings.discard_draft()
	var levels_after: Array[float] = _bus_levels()
	var jump_after: Array[String] = _events_of(&"jump")
	settings.close_draft()
	settings.queue_free()
	var levels_moved: bool = levels_in_the_draft != levels_before
	var jump_moved: bool = jump_in_the_draft != jump_before
	return report(levels_moved and jump_moved and levels_after == levels_before
			and jump_after == jump_before,
			"Discard brings back every bus's dB %s (%s, in the draft %s, after %s) and Jump's events %s (%s, in the draft %s, after %s)"
			% [levels_after == levels_before, levels_before, levels_in_the_draft, levels_after,
			jump_after == jump_before, jump_before, jump_in_the_draft, jump_after])


func _bus_levels() -> Array[float]:
	var levels: Array[float] = []
	for bus: StringName in GameSettings.BUSES:
		levels.append(snappedf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus)), DB_PRECISION))
	return levels


func _events_of(action: StringName) -> Array[String]:
	var texts: Array[String] = []
	for event: InputEvent in InputMap.action_get_events(action):
		texts.append(event.as_text())
	texts.sort()
	return texts


func _new_settings() -> GameSettings:
	var settings: GameSettings = SETTINGS_SCRIPT.new() as GameSettings
	settings.path = TEST_PATH
	root.add_child(settings)
	await process_frame
	_draft_changes = 0
	settings.option_changed.connect(_on_option_changed)
	settings.draft_changed.connect(_on_draft_changed)
	return settings


func _on_option_changed(section: String, key: String) -> void:
	_changed.append("%s/%s" % [section, key])


func _on_draft_changed() -> void:
	_draft_changes += 1


func _file_holds(section: String, key: String) -> bool:
	var file: ConfigFile = ConfigFile.new()
	return file.load(TEST_PATH) == OK and file.has_section_key(section, key)


func _file_has_section(section: String) -> bool:
	var file: ConfigFile = ConfigFile.new()
	return file.load(TEST_PATH) == OK and file.has_section(section)


func _file_value(section: String, key: String, otherwise: Variant) -> Variant:
	var file: ConfigFile = ConfigFile.new()
	if file.load(TEST_PATH) != OK:
		return otherwise
	return file.get_value(section, key, otherwise)


func _delete_test_file() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
