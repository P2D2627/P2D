extends "res://tests/support/player_test.gd"

const DOG_SCENE: PackedScene = preload("res://scenes/characters/demon/demon.tscn")
const WAVE_SCENE: PackedScene = preload("res://scenes/characters/charm/charm_wave.tscn")
const LOOK_NODE: NodePath = ^"Sprite/CharmedLook"
const SPRITE_NODE: NodePath = ^"Sprite"
const WISPS_NODE: NodePath = ^"%Wisps"
const SHARDS_NODE: NodePath = ^"%Shards"
const FLOOR_HALF_WIDTH: float = 2000.0
const SPAWN_Y: float = -2.0
const DOG_X: float = 0.0
const CHARMER_OFFSET: float = 300.0
const CHARMER_Y: float = -60.0
const LONG_CHARM_TIME: float = 4.0
const SHORT_CHARM_TIME: float = 1.0
const SHOW_FRAMES: int = 20
const TURN_FRAMES: int = 10
const RELEASE_AFTER_FRAMES: int = 30
const CUT_MARGIN_FRAMES: int = 2
const OUT_MARGIN_FRAMES: int = 90
const WHOLE_TOLERANCE: float = 0.05
const WAVE_RADIUS: float = 40.0
const WAVE_MAX_RADIUS: float = 480.0
const SECOND_DOG_GAP: float = 200.0
const PAUSE_FRAMES: int = 30
const INSTANCE_UNIFORM: String = "instance uniform"

var _settings: GameSettings


func _initialize() -> void:
	await process_frame
	_settings = root.get_node_or_null(^"Settings") as GameSettings
	var results: Array[bool] = []
	results.append(await _the_wisps_are_made_on_the_first_charm_and_the_look_shows())
	results.append(await _it_turns_with_the_dog())
	results.append(await _in_the_last_seconds_it_wears_off_then_hides_and_stops())
	results.append(await _a_second_charm_while_it_wears_off_shows_it_whole_again())
	results.append(await _with_reduce_motion_the_bands_stop_and_no_wisps_rise())
	results.append(await _a_dog_released_early_is_cut_in_cut_time())
	results.append(await _a_charm_shorter_than_the_wear_off_starts_whole())
	results.append(await _with_reduce_motion_the_wave_throws_no_shards())
	results.append(await _each_dog_paints_with_its_own_material_and_frees_its_wisps_when_hidden())
	results.append(await _paused_while_it_wears_off_it_holds_then_goes_on())
	finish(results)


func _the_wisps_are_made_on_the_first_charm_and_the_look_shows() -> bool:
	var setup: Array = await _set_up()
	var dog: Demon = setup[1]
	var look: CharmedLook = dog.get_node(LOOK_NODE) as CharmedLook
	var wisps: Node = look.get_node(WISPS_NODE)
	var before: int = wisps.get_child_count()
	var hidden_before: bool = not look.visible and not look.is_processing() and look.material == null
	dog.charm(LONG_CHARM_TIME, setup[2])
	await wait_frames(SHOW_FRAMES)
	var after: int = wisps.get_child_count()
	var rising: int = _visible_children(wisps)
	var painted: bool = look.material != null and _bare_children(wisps) == 0
	var passed: bool = before == 0 and hidden_before and after == look.wisp_amount \
			and look.visible and look.is_processing() and rising > 0 and painted
	_clear(setup)
	return report(passed,
			"Wisps before the first charm %d, after %d (of %d), %d rising; hidden and bare before %s, shown %s and painted %s after"
			% [before, after, look.wisp_amount, rising, hidden_before, look.visible, painted])


func _it_turns_with_the_dog() -> bool:
	var setup: Array = await _set_up()
	var dog: Demon = setup[1]
	var charmer: Node2D = setup[2]
	var look: CharmedLook = dog.get_node(LOOK_NODE) as CharmedLook
	var sprite: AnimatedSprite2D = dog.get_node(SPRITE_NODE) as AnimatedSprite2D
	dog.charm(LONG_CHARM_TIME, charmer)
	await wait_frames(TURN_FRAMES)
	var first: bool = sprite.flip_h
	var first_same: bool = look.flip_h == sprite.flip_h
	charmer.global_position.x = 2.0 * dog.global_position.x - charmer.global_position.x
	await wait_frames(TURN_FRAMES)
	var turned: bool = sprite.flip_h != first
	var second_same: bool = look.flip_h == sprite.flip_h
	_clear(setup)
	return report(first_same and turned and second_same,
			"The dog turned %s; the look's flip matched before %s and after %s"
			% [turned, first_same, second_same])


func _in_the_last_seconds_it_wears_off_then_hides_and_stops() -> bool:
	var setup: Array = await _set_up()
	var dog: Demon = setup[1]
	var look: CharmedLook = dog.get_node(LOOK_NODE) as CharmedLook
	dog.charm(LONG_CHARM_TIME, setup[2])
	await wait_until(func() -> bool: return dog.get_charm_left() <= look.dissolve_time * 0.5)
	var halfway: float = look._dissolve
	await wait_until(func() -> bool: return not dog.is_charmed())
	var gone: bool = await wait_until(func() -> bool: return not look.visible, OUT_MARGIN_FRAMES)
	var wisps: Node = look.get_node(WISPS_NODE)
	var wisps_hidden: bool = _visible_children(wisps) == 0
	await wait_frames(1)
	var wisps_left: int = wisps.get_child_count()
	var passed: bool = halfway > 0.4 and halfway < 0.6 and gone and wisps_hidden and wisps_left == 0 \
			and not look.is_processing()
	_clear(setup)
	return report(passed,
			"Halfway through the wear-off it was %.2f worn (0.5 due); hidden after %s, wisps hidden %s, %d wisps left (0 due), still processing %s"
			% [halfway, gone, wisps_hidden, wisps_left, look.is_processing()])


func _a_second_charm_while_it_wears_off_shows_it_whole_again() -> bool:
	var setup: Array = await _set_up()
	var dog: Demon = setup[1]
	var look: CharmedLook = dog.get_node(LOOK_NODE) as CharmedLook
	dog.charm(LONG_CHARM_TIME, setup[2])
	await wait_until(func() -> bool: return dog.get_charm_left() <= look.dissolve_time * 0.5)
	var worn: float = look._dissolve
	dog.charm(LONG_CHARM_TIME, setup[2])
	await wait_frames(1)
	var whole: float = look._dissolve
	var passed: bool = worn > 0.4 and whole < WHOLE_TOLERANCE and look.visible
	_clear(setup)
	return report(passed, "Worn %.2f before the second charm, %.2f after it, shown %s"
			% [worn, whole, look.visible])


func _with_reduce_motion_the_bands_stop_and_no_wisps_rise() -> bool:
	_settings.set_reduce_motion(true)
	var setup: Array = await _set_up()
	var dog: Demon = setup[1]
	var look: CharmedLook = dog.get_node(LOOK_NODE) as CharmedLook
	dog.charm(LONG_CHARM_TIME, setup[2])
	await wait_frames(SHOW_FRAMES)
	var band_time: float = look._band_time
	var rising: int = _visible_children(look.get_node(WISPS_NODE))
	_settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	var passed: bool = look.visible and band_time == 0.0 and rising == 0
	_clear(setup)
	return report(passed, "With Reduce motion: shown %s, band time %.3f s, %d wisps rising"
			% [look.visible, band_time, rising])


func _a_dog_released_early_is_cut_in_cut_time() -> bool:
	var setup: Array = await _set_up()
	var dog: Demon = setup[1]
	var look: CharmedLook = dog.get_node(LOOK_NODE) as CharmedLook
	dog.charm(LONG_CHARM_TIME, setup[2])
	await wait_frames(RELEASE_AFTER_FRAMES)
	var before: float = look._dissolve
	dog.end_charm()
	var cut_frames: int = ceili(look.cut_time * Engine.physics_ticks_per_second) + CUT_MARGIN_FRAMES
	await wait_frames(cut_frames)
	var cut: float = look._dissolve
	var gone: bool = await wait_until(func() -> bool: return not look.visible, OUT_MARGIN_FRAMES)
	var passed: bool = before == 0.0 and cut >= 1.0 and gone and not look.is_processing()
	_clear(setup)
	return report(passed,
			"Released early: worn %.2f before, %.2f after %d frames, then hidden %s"
			% [before, cut, cut_frames, gone])


func _a_charm_shorter_than_the_wear_off_starts_whole() -> bool:
	var setup: Array = await _set_up()
	var dog: Demon = setup[1]
	var look: CharmedLook = dog.get_node(LOOK_NODE) as CharmedLook
	dog.charm(SHORT_CHARM_TIME, setup[2])
	await wait_frames(1)
	var first: float = look._dissolve
	await wait_until(func() -> bool: return dog.get_charm_left() <= SHORT_CHARM_TIME * 0.5)
	var halfway: float = look._dissolve
	var passed: bool = SHORT_CHARM_TIME < look.dissolve_time and first < WHOLE_TOLERANCE \
			and halfway > 0.4 and halfway < 0.6
	_clear(setup)
	return report(passed,
			"A %.1f s charm (wear-off %.1f s) starts %.2f worn and is %.2f worn halfway (0.5 due)"
			% [SHORT_CHARM_TIME, look.dissolve_time, first, halfway])


func _with_reduce_motion_the_wave_throws_no_shards() -> bool:
	var counts: Array[int] = []
	for calm: bool in [false, true]:
		_settings.set_reduce_motion(calm)
		var wave: Node2D = WAVE_SCENE.instantiate() as Node2D
		root.add_child(wave)
		await wait_frames(2)
		wave.call(&"start", WAVE_RADIUS, WAVE_MAX_RADIUS)
		await wait_frames(1)
		counts.append(_visible_children(wave.get_node(SHARDS_NODE)))
		wave.queue_free()
		await wait_frames(1)
	_settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	return report(counts[0] > 0 and counts[1] == 0,
			"Shards out after the press: %d without Reduce motion, %d with it" % [counts[0], counts[1]])


func _each_dog_paints_with_its_own_material_and_frees_its_wisps_when_hidden() -> bool:
	var setup: Array = await _set_up()
	var dog: Demon = setup[1]
	var other: Demon = DOG_SCENE.instantiate() as Demon
	other.position = Vector2(DOG_X + SECOND_DOG_GAP, SPAWN_Y)
	root.add_child(other)
	setup.append(other)
	await wait_until(other.is_on_floor)
	var look: CharmedLook = dog.get_node(LOOK_NODE) as CharmedLook
	var other_look: CharmedLook = other.get_node(LOOK_NODE) as CharmedLook
	var wisps: Node = look.get_node(WISPS_NODE)
	dog.charm(SHORT_CHARM_TIME, setup[2])
	other.charm(SHORT_CHARM_TIME, setup[2])
	await wait_frames(1)
	var own: bool = look.material != null and look.material != look.body_material \
			and look.material != other_look.material
	var body_shader: Shader = (look.material as ShaderMaterial).shader if own else null
	var slotless: bool = body_shader != null and not body_shader.code.contains(INSTANCE_UNIFORM)
	var gone: bool = await wait_until(func() -> bool: return not look.visible)
	await wait_frames(1)
	var left: int = wisps.get_child_count()
	dog.charm(SHORT_CHARM_TIME, setup[2])
	await wait_frames(1)
	var again: int = wisps.get_child_count()
	var painted: bool = look.material != null and _bare_children(wisps) == 0
	var passed: bool = own and slotless and gone and left == 0 and again == look.wisp_amount and painted
	_clear(setup)
	return report(passed,
			"Its own paint %s, with no instance uniform in its shader %s; hidden %s with %d wisps left (0 due); charmed again: %d wisps (of %d), painted %s"
			% [own, slotless, gone, left, again, look.wisp_amount, painted])


func _paused_while_it_wears_off_it_holds_then_goes_on() -> bool:
	var setup: Array = await _set_up()
	var dog: Demon = setup[1]
	var look: CharmedLook = dog.get_node(LOOK_NODE) as CharmedLook
	dog.charm(LONG_CHARM_TIME, setup[2])
	await wait_until(func() -> bool: return dog.get_charm_left() <= look.dissolve_time * 0.5)
	paused = true
	var worn: float = look._dissolve
	var charm_left: float = dog.get_charm_left()
	await wait_frames(PAUSE_FRAMES)
	var held: bool = look._dissolve == worn and dog.get_charm_left() == charm_left and look.visible
	paused = false
	var gone: bool = await wait_until(func() -> bool: return not look.visible)
	var passed: bool = worn > 0.0 and held and gone and not look.is_processing()
	_clear(setup)
	return report(passed,
			"Paused %d frames %.2f worn: held %s; unpaused, hidden %s and stopped %s"
			% [PAUSE_FRAMES, worn, held, gone, not look.is_processing()])


func _set_up() -> Array:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var dog: Demon = DOG_SCENE.instantiate() as Demon
	dog.stats = dog.stats.duplicate() as DemonStats
	dog.position = Vector2(DOG_X, SPAWN_Y)
	root.add_child(dog)
	await wait_until(dog.is_on_floor)
	var charmer: Node2D = Node2D.new()
	charmer.position = Vector2(DOG_X - CHARMER_OFFSET, CHARMER_Y)
	root.add_child(charmer)
	return [ground, dog, charmer]


func _clear(nodes: Array) -> void:
	for node: Variant in nodes:
		if is_instance_valid(node):
			(node as Node).queue_free()


func _bare_children(parent: Node) -> int:
	var count: int = 0
	for child: Node in parent.get_children():
		if (child as CanvasItem).material == null:
			count += 1
	return count


func _visible_children(parent: Node) -> int:
	var count: int = 0
	for child: Node in parent.get_children():
		if (child as CanvasItem).visible:
			count += 1
	return count
