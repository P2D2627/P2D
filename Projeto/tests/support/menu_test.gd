# Shared setup for the menu tests: the main scene, keys, gamepad buttons and mouse buttons pressed
# and let go as the player does (also both in the same frame, as a quick tap arrives on a slow
# frame), the nodes of the main menu and the pause, the focus, the level slot and its player, the
# text sizes against the UI theme, and a counter of the Back presses and releases that reach the
# rest of the game. It keeps the tests away from the player's settings and from quitting:
# the autoload Settings saves to a test file, and Quit, instead of closing the game, counts as a
# failure. finish adds two checks: Quit was never pressed, and the player's settings file is as it
# was, by its text and the time it was last written. A test that ends before finish fails: the
# game's own quit, run in a test instead of the one the test puts, would end it with exit code 0
# and its checks unrun. A new game plays the level's opening, which holds the man: a test that
# starts one and means to play goes through it first, as the player does, with
# play_through_the_opening. A test extends this file instead of SceneTree, with
# extends "res://tests/support/menu_test.gd"
extends "res://tests/support/player_test.gd"

const Opening = preload("res://scenes/levels/opening/level_opening.gd")
const MAIN_SCENE_PATH: String = "res://main.tscn"
const UI_THEME_PATH: String = "res://themes/ui_theme.tres"
## The file the autoload Settings saves to during the menu tests, deleted when they finish.
const SETTINGS_TEST_PATH: String = "user://test_menus.cfg"
## Process frames after a key or button goes down, and again after it comes up.
const TAP_FRAMES: int = 2
## Real time, in ms, for the audio server's mix thread to let go of the sounds of the main scenes
## taken out, as the menus' music and the sounds a removed menu was still playing, before the test
## quits; the frames after it let the engine do the freeing. Without it, Godot reports them as
## leaked, or as resources still in use, at exit.
const AUDIO_SETTLE_MS: int = 100
const AUDIO_SETTLE_FRAMES: int = 2
## The most taps of Jump an opening's lines take: two a line, one to end the typing and one to go on.
const OPENING_TAPS: int = 20
## Frames past the fade the opening's balloon may take to show its first line.
const OPENING_FADE_MARGIN: int = 30

## The autoload Settings, once a main scene has been made; null before.
var settings: GameSettings
## Times Quit was pressed. A test never means to: in the game, Quit would end it with exit code 0.
var _quit_presses: int = 0
## The player's settings file when the first main scene was made, as player_file_state() gives
## it.
var _player_file_before: Array = []
## True once finish has given the verdict.
var _finished: bool = false


## This file only holds what the menu tests share, so on its own it says so and stops.
func _initialize() -> void:
	printerr("menu_test.gd only holds shared setup: run one of the tests/test_*.gd files.")
	quit(1)


## Runs as the test ends, however it ends. Without a verdict from finish, the exit code becomes 1.
func _finalize() -> void:
	if not _finished:
		printerr("FAIL: the test ended before finish gave its verdict, as when the game quits itself.")
		quit(1)


## Before the verdict: Quit was never pressed, and the player's settings file is as it was. The test
## file goes away, and the audio server is given the time to free the sounds of the main scenes.
func finish(results: Array[bool]) -> void:
	OS.delay_msec(AUDIO_SETTLE_MS)
	for _frame: int in AUDIO_SETTLE_FRAMES:
		await process_frame
	results.append(report(_quit_presses == 0, "Quit pressed during the test: %d times"
			% _quit_presses))
	if _player_file_before.is_empty():
		_player_file_before = player_file_state()
	var same: bool = player_file_state() == _player_file_before
	results.append(report(same, "The player's settings file is as it was before the test %s"
			% same))
	if FileAccess.file_exists(SETTINGS_TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_TEST_PATH))
	_finished = true
	super(results)


## The main scene, loaded once the autoloads are in the tree, where its menus look Settings up. The
## first time, the player's settings file is noted down, and Settings is pointed at the test file.
func main_scene() -> PackedScene:
	if settings == null:
		if root.get_node_or_null(^"Settings") == null:
			await process_frame
		settings = root.get_node_or_null(^"Settings") as GameSettings
		_player_file_before = player_file_state()
		if settings != null:
			settings.path = SETTINGS_TEST_PATH
	return load(MAIN_SCENE_PATH) as PackedScene


## A main scene in the tree, after its first frame, with Quit only counting. With levels, its list is
## replaced before it starts.
func new_main(levels: Variant = null) -> Node:
	var main: Node = (await main_scene()).instantiate()
	if levels != null:
		main.set(&"levels", levels)
	root.add_child(main)
	await process_frame
	_count_quit_instead(main)
	return main


## A main scene with a level started from the menu: Play, then the level's button. The level is the
## test room, given as the only one, so the menus' tests do not hang on what the main scene's menu
## offers.
func new_main_in_a_level() -> Node:
	var room: LevelEntry = LevelEntry.new()
	room.title = "Test room"
	room.scene = load("res://scenes/levels/test_room/test_room.tscn") as PackedScene
	var levels: Array[LevelEntry] = [room]
	var main: Node = await new_main(levels)
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	return main


## Unpauses too, so a case that fails while paused leaves the next one a running game.
func remove_main(main: Node) -> void:
	paused = false
	main.queue_free()
	await process_frame


## The level in the main scene's slot; null if there is none.
func level_in(main: Node) -> Node:
	var slot: Node = main.get_node_or_null(^"%LevelSlot")
	return slot.get_child(0) if slot != null and slot.get_child_count() > 0 else null


func levels_in(main: Node) -> int:
	var slot: Node = main.get_node_or_null(^"%LevelSlot")
	return slot.get_child_count() if slot != null else 0


## Goes through the opening of the level in the main scene as the player does, if it plays: waits for
## the fade, then taps Jump through the man's lines until he is free. True once it is over, or if
## none plays.
func play_through_the_opening(main: Node) -> bool:
	var opening: Opening = opening_in(level_in(main))
	if opening == null or not opening.is_playing():
		return true
	var fade_frames: int = ceili(opening.fade_time * Engine.physics_ticks_per_second)
	await wait_until(func() -> bool: return opening.get_stage() != Opening.Stage.FADING,
			fade_frames + OPENING_FADE_MARGIN)
	for _tap: int in OPENING_TAPS:
		if not opening.is_playing():
			break
		await press_action(&"jump", true)
		await press_action(&"jump", false)
	return not opening.is_playing()


## The opening of level, a LevelOpening in it; null if it has none, or there is no level.
func opening_in(level: Node) -> Opening:
	if level == null:
		return null
	for node: Node in get_nodes_in_group(Opening.GROUP):
		if level.is_ancestor_of(node):
			return node as Opening
	return null


## Presses a key and lets it go, as the keyboard does: the event reaches the Input Map actions and
## the selected button.
func tap(key: Key) -> void:
	await press_key(key, true)
	await press_key(key, false)


## Half of a tap: the key goes down, or comes up.
func press_key(key: Key, pressed: bool) -> void:
	Input.parse_input_event(_key_event(key, pressed))
	await _wait_tap_frames()


## Half of an action's tap: the action goes down, or comes up, as the Input Map sends it.
func press_action(action: StringName, pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
	await _wait_tap_frames()


## A quick tap: the key goes down and comes up in the same frame.
func tap_in_one_frame(key: Key) -> void:
	Input.parse_input_event(_key_event(key, true))
	Input.parse_input_event(_key_event(key, false))
	await _wait_tap_frames()


## The same for a gamepad button.
func tap_joypad(button: JoyButton) -> void:
	await press_joypad(button, true)
	await press_joypad(button, false)


## Half of a gamepad tap: the button goes down, or comes up.
func press_joypad(button: JoyButton, pressed: bool) -> void:
	Input.parse_input_event(_joypad_event(button, pressed))
	await _wait_tap_frames()


## A quick gamepad tap: the button goes down and comes up in the same frame.
func tap_joypad_in_one_frame(button: JoyButton) -> void:
	Input.parse_input_event(_joypad_event(button, true))
	Input.parse_input_event(_joypad_event(button, false))
	await _wait_tap_frames()


## A gamepad axis, the left stick's down by default, pushed all the way and let go, with the several
## events a real push sends on its way, past the half and back.
func push_axis(axis: JoyAxis = JOY_AXIS_LEFT_Y) -> void:
	for value: float in [0.3, 0.6, 1.0, 0.6, 0.0]:
		await move_axis(axis, value)


## One event of a gamepad axis, of the gamepad numbered device: it is now at value.
func move_axis(axis: JoyAxis, value: float, device: int = 0) -> void:
	var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
	motion.device = device
	motion.axis = axis
	motion.axis_value = value
	Input.parse_input_event(motion)
	await _wait_tap_frames()


## The UI theme's text size, in px; -1 if there is no theme.
func theme_font_size() -> int:
	if not ResourceLoader.exists(UI_THEME_PATH):
		return -1
	return (load(UI_THEME_PATH) as Theme).default_font_size


## The labels and buttons under node, those made at run time included; none if node is null.
func texts_in(node: Node) -> Array[Control]:
	var texts: Array[Control] = []
	if node == null:
		return texts
	for child: Node in node.find_children("*", "Control", true, false):
		if child is Label or child is Button:
			texts.append(child as Control)
	return texts


## Of the controls, those whose text is not the UI theme's size for it, or has a size set on the
## control itself, each as its name and size. The theme's size is font_size, or, for a control with
## a type variation the theme sizes (as the menus' biggest first option), that variation's size.
func off_size(controls: Array[Control], font_size: int) -> Array[String]:
	var others: Array[String] = []
	var theme: Theme = load(UI_THEME_PATH) as Theme if ResourceLoader.exists(UI_THEME_PATH) else null
	for control: Control in controls:
		var expected: int = font_size
		var variation: StringName = control.theme_type_variation
		if theme != null and not variation.is_empty() and theme.has_font_size(&"font_size", variation):
			expected = theme.get_font_size(&"font_size", variation)
		var size_now: int = control.get_theme_font_size(&"font_size")
		if size_now != expected or control.has_theme_font_size_override(&"font_size"):
			others.append("%s %d px" % [control.name, size_now])
	return others


## Main quits the game on the main menu's quit_requested; in the tests the signal only counts. The
## menu is reached by its unique name, not by its class, so this file compiles before the menus do.
func _count_quit_instead(main: Node) -> void:
	var menu: Node = main.get_node_or_null(^"%MainMenu")
	if menu == null or not menu.has_signal(&"quit_requested"):
		return
	for connection: Dictionary in menu.get_signal_connection_list(&"quit_requested"):
		menu.disconnect(&"quit_requested", connection["callable"])
	menu.connect(&"quit_requested", _on_quit_pressed)


func _on_quit_pressed() -> void:
	_quit_presses += 1


## A node of the main menu's own scene, by its unique name; null if there is no such node.
func main_menu_node(main: Node, path: NodePath) -> Node:
	var menu: Node = main.get_node_or_null(^"%MainMenu")
	return menu.get_node_or_null(path) if menu != null else null


## The same in the pause's scene.
func pause_node(main: Node, path: NodePath) -> Node:
	var pause: Node = main.get_node_or_null(^"%PauseMenu")
	return pause.get_node_or_null(path) if pause != null else null


func has_focus(control: Node) -> bool:
	return control != null and root.gui_get_focus_owner() == control


## Gives the control at path, under owner_node, the focus, and taps the key on it. With no such
## control it taps nothing, so the key never lands on another button, which could be Quit.
func press_on(owner_node: Node, path: NodePath, key: Key) -> void:
	var control: Control = owner_node.get_node_or_null(path) as Control if owner_node else null
	if control == null:
		return
	control.grab_focus()
	await tap(key)


## The player of the level in the main scene, once it stands on the floor; null if there is none or
## it never lands.
func player_on_the_floor(main: Node) -> Player:
	var level: Node = level_in(main)
	var player: Player = level.get_node_or_null(^"Player") as Player if level != null else null
	if player == null or not await wait_until_on_floor(player):
		return null
	return player


## The crucifix of the level's player, once the player stands on the floor; null if there is none.
func crucifix_on_the_floor(main: Node) -> Crucifix:
	var player: Player = await player_on_the_floor(main)
	return player.get_node_or_null(^"Crucifix") as Crucifix if player != null else null


## True if the crucifix goes up within frames physics frames; false if there is no crucifix.
func crucifix_goes_up_within(crucifix: Crucifix, frames: int) -> bool:
	if crucifix == null:
		return false
	return await wait_until(crucifix.is_raised, frames)


## Half of a click: the mouse button goes down, or comes up, at the given spot on the screen.
func press_mouse(button: MouseButton, pressed: bool, at: Vector2 = Vector2.ZERO) -> void:
	Input.parse_input_event(mouse_event(button, pressed, at))
	await _wait_tap_frames()


## A click: the mouse button goes down and comes up again.
func click(button: MouseButton, at: Vector2 = Vector2.ZERO) -> void:
	await press_mouse(button, true, at)
	await press_mouse(button, false, at)


func mouse_event(button: MouseButton, pressed: bool,
		at: Vector2 = Vector2.ZERO) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	# A button's bit in the mask is its index minus one, as MouseButtonMask has it.
	event.button_mask = (1 << (button - 1)) if pressed else 0
	event.pressed = pressed
	event.position = at
	event.global_position = at
	return event


func _key_event(key: Key, pressed: bool) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	return event


func _joypad_event(button: JoyButton, pressed: bool) -> InputEventJoypadButton:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	return event


func _wait_tap_frames() -> void:
	for _frame: int in TAP_FRAMES:
		await process_frame


## Counts the presses and the releases of Back (ui_cancel: Esc, or B on the gamepad) that reach it
## unhandled. Put in the tree before the main scene, it gets them only if nothing in the main scene
## handled them: unhandled input goes up the tree from the bottom. It runs while the game is paused
## too: a pausable counter would stop getting input the moment an Esc paused the game.
class BackCounter extends Node:
	var presses: int = 0
	var releases: int = 0

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel"):
			presses += 1
		elif event.is_action_released(&"ui_cancel"):
			releases += 1
