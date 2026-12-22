# Checks what the autoload Settings' Background motion does to what lies behind the menus.
extends "res://tests/support/player_test.gd"

const BACKDROP_PATH: String = "res://scenes/screens/menu_backdrop.tscn"
## The game's viewport, which the headless window is set to.
const SCREEN_SIZE: Vector2i = Vector2i(1920, 1080)
## Frames each state is watched for: half a second, a good share of a breath.
const WATCH_FRAMES: int = 30
const ART_PATH: NodePath = ^"Character/Art"
## What moves on the scene's own clock: the fire's light on him and the rays' light.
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
const MOST_RECEDED_RAYS: float = 0.3


func _initialize() -> void:
	# Without a window, the root takes the game's viewport only after a frame.
	await process_frame
	root.size = SCREEN_SIZE
	await process_frame
	var results: Array[bool] = []
	results.append(await _background_motion_off_holds_the_scene_still_and_hides_the_embers())
	results.append(await _with_background_motion_off_he_still_steps_back())
	results.append(await _with_background_motion_already_off_it_starts_still())
	results.append(await _the_rays_dim_with_him_as_he_steps_back())
	finish(results)


## Background motion on, the scene moves and the embers show; off, it holds still.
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


## With Background motion off, he steps back, darker, as a screen opens over him.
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


## With Background motion already off when the backdrop comes in.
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


func _the_rays_dim_with_him_as_he_steps_back() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Rays: the autoload Settings is missing")
	var backdrop: MenuBackdrop = _new_backdrop()
	settings.set_background_motion(false)
	await wait_frames(2)
	var front: Vector2 = _rays_light(backdrop)
	backdrop.recede(true, true)
	await wait_frames(2)
	var back: Vector2 = _rays_light(backdrop)
	backdrop.recede(false, true)
	await wait_frames(2)
	var again: Vector2 = _rays_light(backdrop)
	settings.set_background_motion(GameSettings.DEFAULT_BACKGROUND_MOTION)
	var share: float = backdrop.receded_rays
	backdrop.queue_free()
	await process_frame
	var lit: bool = front.x > 0.0 and front.y > 0.0
	return report(lit and share <= MOST_RECEDED_RAYS and is_equal_approx(back.x, front.x * share)
			and is_equal_approx(back.y, front.y * share) and again.is_equal_approx(front),
			("Rays: in front, strength %.3f and glow %.3f; stepped back, %.3f and %.3f (expected %.3f "
			+ "and %.3f, %.2f of them); in front again, %.3f and %.3f. Receded Rays is %.2f, at most %.2f: "
			+ "above it, text over the rays falls under the 5:1 aimed at (0.4 gave 4.77:1 in "
			+ "tests/measures/measure_credits_contrast.gd)")
			% [front.x, front.y, back.x, back.y, front.x * share, front.y * share, share, again.x,
			again.y, share, MOST_RECEDED_RAYS])


func _rays_light(backdrop: MenuBackdrop) -> Vector2:
	return Vector2(float(_parameter(backdrop, ^"Rays", &"strength")),
			float(_parameter(backdrop, ^"Rays", &"glow")))


## A backdrop over the whole screen.
func _new_backdrop() -> MenuBackdrop:
	var backdrop: MenuBackdrop = (load(BACKDROP_PATH) as PackedScene).instantiate() as MenuBackdrop
	root.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return backdrop


## Whether anything on the scene's own clock changes over Watch Frames: his place and size.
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


## How fast each shader's own clock runs, in Shader Clocks' order.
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


## A shader parameter of the node at path, as its material keeps it.
func _parameter(backdrop: MenuBackdrop, path: NodePath, parameter: StringName) -> Variant:
	var material: ShaderMaterial = (backdrop.get_node(path) as CanvasItem).material as ShaderMaterial
	return material.get_shader_parameter(parameter)
