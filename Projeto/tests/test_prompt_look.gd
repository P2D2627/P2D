extends "res://tests/support/player_test.gd"

const THEME_PATH: String = "res://themes/ui_theme.tres"
const GRAB_PROMPT_PATH: String = "res://scenes/characters/player/grab_prompt.tscn"
const KEY_PROMPT_PATH: String = "res://scenes/levels/key_prompt.tscn"
const CREAM: Color = Color(0.93, 0.89, 0.84, 1.0)
const MAX_BAR_HEIGHT: float = 4.0
const MIN_FRAME_CONTRAST: float = 3.0


func _initialize() -> void:
	var theme: Theme = load(THEME_PATH) as Theme
	var prompt: Node = (load(GRAB_PROMPT_PATH) as PackedScene).instantiate()
	var key_prompt: Node = (load(KEY_PROMPT_PATH) as PackedScene).instantiate()
	var results: Array[bool] = []
	results.append(_the_key_wears_the_binding_frame(theme))
	results.append(_a_world_key_fills_the_same_frame(theme, key_prompt))
	results.append(_the_prompts_use_the_menu_serif(theme))
	results.append(_break_free_reads_like_a_caption(prompt))
	results.append(_the_bar_is_a_thin_cream_line(theme, prompt))
	results.append(_a_key_s_frame_reads_against_what_is_behind_it(theme, key_prompt))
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
		if theme.get_font(&"font", type) != theme.default_font:
			own.append(type)
	return report(own.is_empty(), "The key's name and the caption use the menus' serif (own font: %s)" % [own])


func _break_free_reads_like_a_caption(prompt: Node) -> bool:
	var label: Label = prompt.get_node(^"%Label") as Label
	var texts: Array[String] = [GrabPrompt.PRESS_TEXT, GrabPrompt.HOLD_TEXT]
	var shouting: bool = texts.any(func(text: String) -> bool: return text != text.to_upper() or text.contains("!"))
	var outlined: bool = label.has_theme_constant_override(&"outline_size")
	var on_plate: bool = (prompt as Control).theme_type_variation == &"PromptPlate"
	var passed: bool = (not shouting and not outlined and on_plate
			and label.theme_type_variation == &"PromptCaption" and label.text == GrabPrompt.PRESS_TEXT)
	return report(passed, "Break free is a caption on the band's plate, in capitals, no \"!\", no outline (%s, %s, %s, %s, %s)"
			% [texts, label.theme_type_variation, outlined, on_plate, label.text])


func _the_bar_is_a_thin_cream_line(theme: Theme, prompt: Node) -> bool:
	var bar: ProgressBar = prompt.get_node(^"%Bar") as ProgressBar
	var fill: StyleBoxFlat = theme.get_stylebox(&"fill", bar.theme_type_variation) as StyleBoxFlat
	var cream: bool = fill != null and fill.bg_color == CREAM
	var thin: bool = bar.custom_minimum_size.y > 0.0 and bar.custom_minimum_size.y <= MAX_BAR_HEIGHT
	return report(cream and thin, "The escape bar is a thin cream line (%s, fill %s, %.0f px)"
			% [bar.theme_type_variation, fill.bg_color if fill != null else "none", bar.custom_minimum_size.y])


func _a_key_s_frame_reads_against_what_is_behind_it(theme: Theme, key_prompt: Node) -> bool:
	var plate: StyleBoxFlat = theme.get_stylebox(&"panel", &"PromptPlate") as StyleBoxFlat
	var band_key: StyleBoxFlat = theme.get_stylebox(&"panel", &"PromptKey") as StyleBoxFlat
	var variation: StringName = (key_prompt.get_node(^"%Glyph") as Control).theme_type_variation
	var world_key: StyleBoxFlat = theme.get_stylebox(&"panel", variation) as StyleBoxFlat
	if plate == null or band_key == null or world_key == null:
		return report(false, "A key's frame reads against what is behind it (missing a style)")
	var ratios: Array[float] = []
	for screen: Color in [Color.BLACK, Color.WHITE]:
		ratios.append(_frame_contrast(band_key, screen.lerp(Color(plate.bg_color, 1.0), plate.bg_color.a)))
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
