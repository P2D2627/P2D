extends "res://tests/support/player_test.gd"

const THEME_PATH: String = "res://themes/ui_theme.tres"
const GRAB_PROMPT_PATH: String = "res://scenes/characters/player/grab_prompt.tscn"
const KEY_PROMPT_PATH: String = "res://scenes/levels/key_prompt.tscn"
const BAND_PATH: String = "res://scenes/levels/prompt_band.tscn"
const MistPlateScript = preload("res://scenes/others/mist_plate/mist_plate.gd")
const SMALL_FONT: Font = preload("res://themes/main_font.tres")
const CREAM: Color = Color(0.93, 0.89, 0.84, 1.0)
const MIN_FRAME_CONTRAST: float = 3.0
const FIRST_TEXTS: Array[String] = ["Break free", "Hold to break free"]
const FIRST_FONT_SIZE: int = 42
const FIRST_OUTLINE: int = 8
const FIRST_KEY: Vector2 = Vector2(56.0, 56.0)
const FIRST_BAR_HEIGHT: float = 16.0
const MIST_HALF_REACH: float = 0.5
const LAYOUT_FRAMES: int = 2
const FLOOR_HALF: float = 200.0


func _initialize() -> void:
	var theme: Theme = load(THEME_PATH) as Theme
	var prompt: Node = (load(GRAB_PROMPT_PATH) as PackedScene).instantiate()
	var key_prompt: Node = (load(KEY_PROMPT_PATH) as PackedScene).instantiate()
	var results: Array[bool] = []
	results.append(_the_key_wears_the_binding_frame(theme))
	results.append(_a_world_key_fills_the_same_frame(theme, key_prompt))
	results.append(_the_prompts_use_the_menu_serif(theme))
	results.append(_break_free_keeps_its_first_measures(theme, prompt))
	results.append(_break_free_sits_on_the_band_s_mist_with_no_box(prompt))
	results.append(_a_key_s_frame_reads_against_what_is_behind_it(theme, key_prompt))
	results.append(await _the_mist_clears_the_man_s_head_at_every_text_size())
	prompt.free()
	key_prompt.free()
	finish(results)


func _the_key_wears_the_binding_frame(theme: Theme) -> bool:
	var key: StyleBox = theme.get_stylebox(&"panel", &"PromptKey")
	var binding: StyleBox = theme.get_stylebox(&"normal", &"OptionsBinding")
	return report(key == binding, "The prompt's key wears the Controls tab's key frame (%s, %s)"
			% [key.resource_path if key != null else "none", binding.resource_path if binding != null else "none"])


func _a_world_key_fills_the_same_frame(theme: Theme, key_prompt: Node) -> bool:
	var variation: StringName = (key_prompt.get_node(^"%Glyph") as Control).theme_type_variation
	var world: StyleBoxFlat = theme.get_stylebox(&"panel", variation) as StyleBoxFlat
	var binding: StyleBoxFlat = theme.get_stylebox(&"normal", &"OptionsBinding") as StyleBoxFlat
	var same_frame: bool = (world != null and world != binding and world.draw_center
			and world.border_color == binding.border_color
			and world.border_width_top == binding.border_width_top
			and world.corner_radius_top_left == binding.corner_radius_top_left)
	return report(same_frame, "A key in the world has a fill inside the binding's frame (%s)" % variation)


func _the_prompts_use_the_menu_serif(theme: Theme) -> bool:
	var own: Array[StringName] = []
	for type: StringName in [&"PromptKeyName", &"PromptCaption"]:
		var font: Font = theme.get_font(&"font", type)
		if font != SMALL_FONT or _typeface(font) != _typeface(theme.default_font):
			own.append(type)
	return report(own.is_empty(), "The key's name and the caption use the menus' serif, at its weight (own font: %s)" % [own])


func _typeface(font: Font) -> Array:
	var cut: FontVariation = font as FontVariation
	return [cut.base_font, cut.variation_opentype] if cut != null else [font]


func _break_free_keeps_its_first_measures(theme: Theme, prompt: Node) -> bool:
	var label: Label = prompt.get_node(^"%Label") as Label
	var glyph: Control = prompt.get_node(^"%Glyph") as Control
	var bar: ProgressBar = prompt.get_node(^"%Bar") as ProgressBar
	var fill: StyleBoxFlat = theme.get_stylebox(&"fill", bar.theme_type_variation) as StyleBoxFlat
	var texts: Array[String] = [GrabPrompt.PRESS_TEXT, GrabPrompt.HOLD_TEXT]
	var font_size: int = label.get_theme_font_size(&"font_size") if label.has_theme_font_size_override(&"font_size") else 0
	var outline: int = label.get_theme_constant(&"outline_size") if label.has_theme_constant_override(&"outline_size") else 0
	var outline_color: Color = (label.get_theme_color(&"font_outline_color")
			if label.has_theme_color_override(&"font_outline_color") else Color.TRANSPARENT)
	var looks: Array = [texts, label.text, label.theme_type_variation, font_size, outline, outline_color,
			glyph.custom_minimum_size, bar.custom_minimum_size.y, fill.bg_color if fill != null else Color.TRANSPARENT]
	var first: Array = [FIRST_TEXTS, FIRST_TEXTS[0], &"PromptCaption", FIRST_FONT_SIZE, FIRST_OUTLINE, Color.BLACK,
			FIRST_KEY, FIRST_BAR_HEIGHT, CREAM]
	return report(looks == first, "Break free keeps its first measures in today's colours (%s, wanted %s)"
			% [looks, first])


func _break_free_sits_on_the_band_s_mist_with_no_box(prompt: Node) -> bool:
	var label: Label = prompt.get_node(^"%Label") as Label
	var boxes: Array[String] = []
	var node: Node = label
	while node != null:
		if node is PanelContainer:
			boxes.append(String(node.name))
		node = null if node == prompt else node.get_parent()
	var plate: Control = prompt.get_node_or_null(^"%Plate") as Control
	var on_mist: bool = (plate != null and plate.get_script() == MistPlateScript and plate.is_ancestor_of(label)
			and plate.is_ancestor_of(prompt.get_node(^"%Bar")) and plate.is_ancestor_of(prompt.get_node(^"%Glyph")))
	var band: Node = (load(BAND_PATH) as PackedScene).instantiate()
	var band_plate: Control = band.get_node(^"%Plate") as Control
	var look: Array = _mist_look(plate) if on_mist else []
	var band_look: Array = _mist_look(band_plate)
	var margins: Array = _margins(plate) if on_mist else []
	var band_margins: Array = _margins(band_plate)
	band.free()
	return report(boxes.is_empty() and on_mist and look == band_look and margins == band_margins,
			"Break free sits on the band's mist, with no box (boxes %s, on the mist %s, look %s against %s, margins %s against %s)"
			% [boxes, on_mist, look, band_look, margins, band_margins])


func _the_mist_clears_the_man_s_head_at_every_text_size() -> bool:
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	var floor_body: StaticBody2D = make_platform(-FLOOR_HALF, FLOOR_HALF)
	var player: Player = await spawn_on_floor(Vector2.ZERO)
	if player == null:
		floor_body.queue_free()
		return report(false, "The grab's mist clears the man's head (the man never landed)")
	var prompt: GrabPrompt = player.get_node(^"GrabPrompt") as GrabPrompt
	var plate: Control = prompt.get_node_or_null(^"%Plate") as Control
	if plate == null:
		await remove_player(player)
		floor_body.queue_free()
		return report(false, "The grab's mist clears the man's head (no mist plate)")
	root.canvas_transform = Transform2D(0.0, root.get_visible_rect().get_center() - player.global_position)
	(player.get_node(^"GrabEscape") as GrabEscape).grabbed.emit()
	var gaps: Array[float] = []
	for text_size: float in GameSettings.TEXT_SIZES:
		settings.set_text_size(text_size)
		for _frame: int in LAYOUT_FRAMES:
			await process_frame
		var head_top: float = player.global_position.y - body_size(player).y
		var bottom: float = (plate.get_global_transform() * Vector2(0.0, plate.size.y)).y
		var reach: float = float(plate.get(&"feather")) * plate.get_global_transform().get_scale().y
		gaps.append(head_top - (bottom + reach * MIST_HALF_REACH))
	root.canvas_transform = Transform2D.IDENTITY
	settings.set_text_size(GameSettings.DEFAULT_TEXT_SIZE)
	await remove_player(player)
	floor_body.queue_free()
	return report(gaps.min() >= 0.0, "The grab's mist thins to half before the man's head at text sizes %s (gaps %s px)"
			% [GameSettings.TEXT_SIZES, gaps])


static func _mist_look(plate: Control) -> Array:
	return [plate.get(&"shader"), plate.get(&"darkness"), plate.get(&"feather"), plate.get(&"corner"),
			plate.get(&"grain"), plate.get(&"ragged"), plate.get(&"drift")]


static func _margins(plate: Control) -> Array:
	return [plate.get_theme_constant(&"margin_left"), plate.get_theme_constant(&"margin_top"),
			plate.get_theme_constant(&"margin_right"), plate.get_theme_constant(&"margin_bottom")]


func _a_key_s_frame_reads_against_what_is_behind_it(theme: Theme, key_prompt: Node) -> bool:
	var band: Node = (load(BAND_PATH) as PackedScene).instantiate()
	var plate: Color = band.get_node(^"%Plate").get_core_color()
	band.free()
	var band_key: StyleBoxFlat = theme.get_stylebox(&"panel", &"PromptKey") as StyleBoxFlat
	var variation: StringName = (key_prompt.get_node(^"%Glyph") as Control).theme_type_variation
	var world_key: StyleBoxFlat = theme.get_stylebox(&"panel", variation) as StyleBoxFlat
	if band_key == null or world_key == null:
		return report(false, "A key's frame reads against what is behind it (missing a style)")
	var ratios: Array[float] = []
	for screen: Color in [Color.BLACK, Color.WHITE]:
		ratios.append(_frame_contrast(band_key, screen.lerp(Color(plate, 1.0), plate.a)))
		ratios.append(_frame_contrast(world_key, screen.lerp(Color(world_key.bg_color, 1.0), world_key.bg_color.a)))
	var least: float = ratios.min()
	return report(least >= MIN_FRAME_CONTRAST,
			"A key's frame reads at %.2f:1 at worst, over a black or white screen (at least %.1f:1): %s"
			% [least, MIN_FRAME_CONTRAST, ratios])


static func _frame_contrast(frame: StyleBoxFlat, behind: Color) -> float:
	var drawn: Color = behind.lerp(Color(frame.border_color, 1.0), frame.border_color.a)
	var la: float = drawn.srgb_to_linear().get_luminance()
	var lb: float = behind.srgb_to_linear().get_luminance()
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
