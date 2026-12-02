# Checks what the autoload Settings' Background motion does to what lies behind the menus
# (MenuBackdrop). On, the character breathes and floats, the fire's light on him wavers, the rays
# breathe, and the embers and the ash show. Off, all of that holds still, the smoke, the fire's glow
# and the rays stop on their shaders' clocks, and the embers and the ash hide; on again, it all
# moves and shows again. Off, he still steps back as a screen opens over him, and comes forward
# again as it closes: that answers the player, so it is not background motion. With the option
# already off when the backdrop comes in, it starts still.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_menu_backdrop.gd
extends "res://tests/support/player_test.gd"

const BACKDROP_PATH: String = "res://scenes/screens/menu_backdrop.tscn"
## The game's viewport, which the headless window is set to.
const SCREEN_SIZE: Vector2i = Vector2i(1920, 1080)
## Frames each state is watched for: half a second, a good share of a breath.
const WATCH_FRAMES: int = 30
const ART_PATH: NodePath = ^"Character/Art"
## What moves on the scene's own clock: the fire's light on him and the rays' light, by their
## shader parameters.
const CLOCKED: Dictionary[NodePath, StringName] = {
	^"Character/Art/Light": &"strength",
	^"Character/Art/AboveLight": &"strength",
	^"Rays": &"strength",
}
## What moves on its shader's clock, by the parameter that sets how fast.
const SHADER_CLOCKS: Dictionary[NodePath, StringName] = {
	^"SmokeFar": &"rise_speed",
	^"SmokeMid": &"rise_speed",
	^"SmokeNear": &"rise_speed",
	^"FireGlow": &"drift",
	^"Rays": &"sway_speed",
}
const EMBER_LAYERS: Array[NodePath] = [^"EmbersFar", ^"Ash", ^"EmbersNear", ^"EmbersBokeh"]


func _initialize() -> void:
	# Without a window, the root takes the game's viewport only after a frame (see the commands'
	# notes).
	await process_frame
	root.size = SCREEN_SIZE
	await process_frame
	var results: Array[bool] = []
	results.append(await _background_motion_off_holds_the_scene_still_and_hides_the_embers())
	results.append(await _with_background_motion_off_he_still_steps_back())
	results.append(await _with_background_motion_already_off_it_starts_still())
	finish(results)


## Background motion on, the scene moves and the embers show; off, it holds still, every shader
## clock stops and the embers hide; on again, it moves, the clocks run and the embers show. The
## option goes back to its default.
func _background_motion_off_holds_the_scene_still_and_hides_the_embers() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Background motion: the autoload Settings is missing")
	var backdrop: MenuBackdrop = _new_backdrop()
	await wait_frames(2)
	var moves_on: bool = await _moves(backdrop)
	var shown_on: int = _embers_shown(backdrop)
	var clocks_on: Array = _shader_clocks(backdrop)
	settings.set_background_motion(false)
	await wait_frames(1)
	var moves_off: bool = await _moves(backdrop)
	var shown_off: int = _embers_shown(backdrop)
	var clocks_off: Array = _shader_clocks(backdrop)
	settings.set_background_motion(true)
	await wait_frames(1)
	var moves_again: bool = await _moves(backdrop)
	var shown_again: int = _embers_shown(backdrop)
	var clocks_again: Array = _shader_clocks(backdrop)
	settings.set_background_motion(GameSettings.DEFAULT_BACKGROUND_MOTION)
	backdrop.queue_free()
	await process_frame
	var all_shown: int = EMBER_LAYERS.size()
	var stopped: bool = clocks_off.all(func(speed: Variant) -> bool: return speed == 0.0)
	var running: bool = (clocks_on.all(func(speed: Variant) -> bool: return speed != 0.0)
			and clocks_again == clocks_on)
	return report(moves_on and shown_on == all_shown and not moves_off and shown_off == 0
			and stopped and moves_again and shown_again == all_shown and running,
			("Background motion: on, the scene moves %s, %d of %d ember layers show, shader clocks "
			+ "%s; off, it moves %s, %d show, clocks %s; on again, it moves %s, %d show, clocks %s")
			% [moves_on, shown_on, all_shown, clocks_on, moves_off, shown_off, clocks_off,
			moves_again, shown_again, clocks_again])


## With Background motion off, he steps back, darker, as a screen opens over him, and comes forward
## again as it closes. The option goes back to its default.
func _with_background_motion_off_he_still_steps_back() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Background motion: the autoload Settings is missing")
	var backdrop: MenuBackdrop = _new_backdrop()
	settings.set_background_motion(false)
	await wait_frames(2)
	var art: TextureRect = backdrop.get_node(ART_PATH) as TextureRect
	var front_x: float = art.position.x
	backdrop.recede(true, true)
	await wait_frames(2)
	var back_x: float = art.position.x
	var back_brightness: float = art.modulate.r
	backdrop.recede(false, true)
	await wait_frames(2)
	var again_x: float = art.position.x
	settings.set_background_motion(GameSettings.DEFAULT_BACKGROUND_MOTION)
	var slide: float = backdrop.receded_slide
	var dimmed: float = backdrop.receded_brightness
	backdrop.queue_free()
	await process_frame
	return report(is_equal_approx(back_x, front_x - slide)
			and is_equal_approx(back_brightness, dimmed) and is_equal_approx(again_x, front_x),
			("Background motion off: he steps back from x %.1f to %.1f (expected %.1f), at %.2f "
			+ "brightness (expected %.2f), and comes forward to %.1f")
			% [front_x, back_x, front_x - slide, back_brightness, dimmed, again_x])


## With Background motion already off when the backdrop comes in, as from the player's settings
## file, it starts still, with every shader clock stopped and the embers hidden; turned on, it
## moves and shows them. The option goes back to its default.
func _with_background_motion_already_off_it_starts_still() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Background motion: the autoload Settings is missing")
	settings.set_background_motion(false)
	var backdrop: MenuBackdrop = _new_backdrop()
	await wait_frames(2)
	var moves_off: bool = await _moves(backdrop)
	var shown_off: int = _embers_shown(backdrop)
	var clocks_off: Array = _shader_clocks(backdrop)
	settings.set_background_motion(true)
	await wait_frames(1)
	var moves_on: bool = await _moves(backdrop)
	var shown_on: int = _embers_shown(backdrop)
	settings.set_background_motion(GameSettings.DEFAULT_BACKGROUND_MOTION)
	backdrop.queue_free()
	await process_frame
	var stopped: bool = clocks_off.all(func(speed: Variant) -> bool: return speed == 0.0)
	return report(not moves_off and shown_off == 0 and stopped and moves_on
			and shown_on == EMBER_LAYERS.size(),
			("Background motion off from the start: it moves %s, %d ember layers show, clocks %s; "
			+ "turned on, it moves %s, %d of %d show")
			% [moves_off, shown_off, clocks_off, moves_on, shown_on, EMBER_LAYERS.size()])


## A backdrop over the whole screen.
func _new_backdrop() -> MenuBackdrop:
	var backdrop: MenuBackdrop = (load(BACKDROP_PATH) as PackedScene).instantiate() as MenuBackdrop
	root.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return backdrop


## Whether anything on the scene's own clock changes over Watch Frames: his place and size, or the
## light of the fire and of the rays.
func _moves(backdrop: MenuBackdrop) -> bool:
	var before: Array = _clocked_state(backdrop)
	await wait_frames(WATCH_FRAMES)
	return _clocked_state(backdrop) != before


func _clocked_state(backdrop: MenuBackdrop) -> Array:
	var art: TextureRect = backdrop.get_node(ART_PATH) as TextureRect
	var state: Array = [art.position, art.scale]
	for path: NodePath in CLOCKED:
		state.append(_parameter(backdrop, path, CLOCKED[path]))
	return state


## How fast each shader's own clock runs, in Shader Clocks' order; null where the material keeps no
## speed of its own, so its shader's default runs it.
func _shader_clocks(backdrop: MenuBackdrop) -> Array:
	var speeds: Array = []
	for path: NodePath in SHADER_CLOCKS:
		speeds.append(_parameter(backdrop, path, SHADER_CLOCKS[path]))
	return speeds


## How many of the ember and ash layers show.
func _embers_shown(backdrop: MenuBackdrop) -> int:
	var shown: int = 0
	for path: NodePath in EMBER_LAYERS:
		if (backdrop.get_node(path) as CanvasItem).visible:
			shown += 1
	return shown


## A shader parameter of the node at path, as its material keeps it: null where it keeps none and the
## shader's default holds. Without a window the rendering server is a stand-in that knows no
## shader's defaults, so they cannot be read.
func _parameter(backdrop: MenuBackdrop, path: NodePath, parameter: StringName) -> Variant:
	var material: ShaderMaterial = (backdrop.get_node(path) as CanvasItem).material as ShaderMaterial
	return material.get_shader_parameter(parameter)
