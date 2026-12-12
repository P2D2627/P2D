extends "res://tests/support/base_test.gd"

const MistPlateScript = preload("res://scenes/others/mist_plate/mist_plate.gd")
const MIST_PLATE_PATH: String = "res://scenes/others/mist_plate/mist_plate.tscn"
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const MARGIN: int = 20
const CONTENT_SIZE: Vector2 = Vector2(100.0, 40.0)
const PLATE_SIZE: Vector2 = Vector2(300.0, 80.0)
const BIGGER_SIZE: Vector2 = Vector2(520.0, 120.0)
const RUN_FRAMES: int = 30
const FRAME_TIME: float = 1.0 / 60.0
const TUNED_DARKNESS: float = 0.8
const TUNED_FEATHER: float = 30.0
const TUNED_DRIFT: float = 20.0
const TUNED_SEED: Vector2 = Vector2(3.0, 7.0)

var _scene: PackedScene


func _initialize() -> void:
	await process_frame
	_scene = load(MIST_PLATE_PATH) as PackedScene
	var results: Array[bool] = []
	if _scene == null:
		results.append(_report(false, "The mist plate's scene loads (%s)" % MIST_PLATE_PATH))
	else:
		results.append(await _the_mist_reaches_feather_past_the_plate_on_every_side())
		results.append(await _the_mist_is_behind_what_it_holds_and_takes_no_room())
		results.append(await _the_mist_drifts_with_play_and_holds_still_when_asked())
		results.append(await _a_tuned_value_reaches_the_mist_at_once())
		results.append(await _the_mist_takes_no_light())
	quit(1 if results.has(false) else 0)


func _report(passed: bool, what: String) -> bool:
	print("%s: %s" % ["PASS" if passed else "FAIL", what])
	return passed


func _the_mist_reaches_feather_past_the_plate_on_every_side() -> bool:
	var plate: MistPlateScript = _new_plate()
	plate.size = PLATE_SIZE
	await process_frame
	var first: String = _misfit(plate)
	plate.size = BIGGER_SIZE
	await process_frame
	var second: String = _misfit(plate)
	await _drop(plate)
	return _report(first.is_empty() and second.is_empty(),
			"The mist reaches Feather past the plate on every side and the shader knows its size, also after a resize (%s | %s)"
			% [first if not first.is_empty() else "fits", second if not second.is_empty() else "fits"])


func _the_mist_is_behind_what_it_holds_and_takes_no_room() -> bool:
	var plate: MistPlateScript = _new_plate()
	await process_frame
	var content: Control = plate.get_node(^"Content") as Control
	var mist: ColorRect = plate.get_mist()
	var behind: bool = plate.get_child(0, true) == mist and mist.get_index(true) < content.get_index(true)
	var held: int = plate.get_child_count()
	var least: Vector2 = plate.get_combined_minimum_size()
	var expected_least: Vector2 = CONTENT_SIZE + Vector2.ONE * MARGIN * 2.0
	var laid_out: Rect2 = content.get_rect()
	var expected_rect: Rect2 = Rect2(Vector2.ONE * MARGIN, plate.size - Vector2.ONE * MARGIN * 2.0)
	await _drop(plate)
	return _report(behind and held == 1 and least.is_equal_approx(expected_least)
			and laid_out.is_equal_approx(expected_rect),
			"The mist is drawn behind what the plate holds and takes no room (behind %s, children %d, least size %s of %s, content %s of %s)"
			% [behind, held, least, expected_least, laid_out, expected_rect])


func _the_mist_drifts_with_play_and_holds_still_when_asked() -> bool:
	var settings: GameSettings = root.get_node(SETTINGS_PATH) as GameSettings
	var plate: MistPlateScript = _new_plate()
	settings.set_reduce_motion(false)
	settings.set_background_motion(true)
	var playing: float = await _phase_moved(plate)
	settings.set_reduce_motion(true)
	var reduced: float = await _phase_moved(plate)
	settings.set_reduce_motion(false)
	settings.set_background_motion(false)
	var no_background: float = await _phase_moved(plate)
	settings.set_background_motion(true)
	plate.hide()
	var hidden: float = await _phase_moved(plate)
	plate.show()
	paused = true
	var in_pause: float = await _phase_moved(plate)
	paused = false
	await _drop(plate)
	var expected: float = RUN_FRAMES * FRAME_TIME
	var drifts: bool = absf(playing - expected) <= FRAME_TIME
	var holds: bool = [reduced, no_background, hidden, in_pause].all(func(moved: float) -> bool: return moved == 0.0)
	return _report(drifts and holds,
			("The mist's clock runs %.3f s in %.3f s of play, and %.3f with Reduce motion, %.3f with Background "
			+ "motion off, %.3f hidden, %.3f in the pause (all 0)")
			% [playing, expected, reduced, no_background, hidden, in_pause])


func _a_tuned_value_reaches_the_mist_at_once() -> bool:
	var plate: MistPlateScript = _new_plate()
	plate.size = PLATE_SIZE
	await process_frame
	plate.darkness = TUNED_DARKNESS
	plate.feather = TUNED_FEATHER
	plate.drift = TUNED_DRIFT
	plate.noise_seed = TUNED_SEED
	var mist: ShaderMaterial = plate.get_mist().material as ShaderMaterial
	var told: Array = [mist.get_shader_parameter(&"darkness"), mist.get_shader_parameter(&"feather"),
			mist.get_shader_parameter(&"drift"), mist.get_shader_parameter(&"seed")]
	var fit: String = _misfit(plate)
	var core: Color = plate.get_core_color()
	await _drop(plate)
	var passed: bool = (is_equal_approx(told[0], TUNED_DARKNESS) and is_equal_approx(told[1], TUNED_FEATHER)
			and is_equal_approx(told[2], TUNED_DRIFT) and (told[3] as Vector2).is_equal_approx(TUNED_SEED)
			and fit.is_empty() and core == Color(Color.BLACK, TUNED_DARKNESS))
	return _report(passed, "Darkness, Feather, Drift and Seed reach the mist when set, with no frame between (%s, %s, core %s)"
			% [told, fit if not fit.is_empty() else "fits", core])


func _the_mist_takes_no_light() -> bool:
	var plate: MistPlateScript = _new_plate()
	await process_frame
	var mask: int = plate.get_mist().light_mask
	await _drop(plate)
	return _report(mask == 0, "The mist takes no light, in the world as in a layer (light mask %d)" % mask)


func _new_plate() -> MistPlateScript:
	var plate: MistPlateScript = _scene.instantiate() as MistPlateScript
	for side: String in ["left", "top", "right", "bottom"]:
		plate.add_theme_constant_override("margin_" + side, MARGIN)
	var content: Control = Control.new()
	content.name = "Content"
	content.custom_minimum_size = CONTENT_SIZE
	plate.add_child(content)
	root.add_child(plate)
	return plate


func _drop(plate: Control) -> void:
	plate.queue_free()
	await process_frame


func _phase_moved(plate: MistPlateScript) -> float:
	var mist: ShaderMaterial = plate.get_mist().material as ShaderMaterial
	var before: float = mist.get_shader_parameter(&"phase")
	for _frame: int in RUN_FRAMES:
		await process_frame
	return float(mist.get_shader_parameter(&"phase")) - before


static func _misfit(plate: MistPlateScript) -> String:
	var mist: ColorRect = plate.get_mist()
	var expected: Rect2 = Rect2(Vector2.ZERO, plate.size).grow(plate.feather)
	var told: Variant = (mist.material as ShaderMaterial).get_shader_parameter(&"size")
	var wrong: String = ""
	if not mist.get_rect().is_equal_approx(expected):
		wrong += "mist %s, expected %s; " % [mist.get_rect(), expected]
	if not (told is Vector2 and (told as Vector2).is_equal_approx(mist.size)):
		wrong += "shader told size %s" % [told]
	return wrong
