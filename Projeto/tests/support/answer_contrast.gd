extends RefCounted

const INK_LEAST: float = 0.7
const INK_GAIN: float = 0.2
const TEXT_CHANGE: float = 0.02
const REDRAW_FRAMES: int = 2
const LUMINANCE_FLARE: float = 0.05


static func of_answers(tree: SceneTree, wheel: DialogueWheel) -> Array[String]:
	var texts: Array[Label] = []
	var plates: Array[Control] = []
	for slot: Control in wheel.slots:
		if slot.is_visible_in_tree():
			texts.append(slot.get_node(^"Text") as Label)
			plates.append(slot.get_node(^"Plate") as Control)
	var was_paused: bool = tree.paused
	tree.paused = true
	for _frame: int in REDRAW_FRAMES:
		await tree.process_frame
	var written: Image = tree.root.get_texture().get_image()
	var alphas: Array[float] = []
	for text: Label in texts:
		alphas.append(text.self_modulate.a)
		text.self_modulate.a = 0.0
	for _frame: int in REDRAW_FRAMES:
		await tree.process_frame
	var bare: Image = tree.root.get_texture().get_image()
	for index: int in texts.size():
		texts[index].self_modulate.a = alphas[index]
	tree.paused = was_paused
	var to_window: Transform2D = tree.root.get_final_transform()
	var lines: Array[String] = []
	for index: int in texts.size():
		var plate: Control = plates[index]
		var on_screen: Rect2 = plate.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, plate.size)
		var area: Rect2i = Rect2i(to_window * on_screen).intersection(Rect2i(Vector2i.ZERO, written.get_size()))
		var inks: Array[float] = []
		var lightest: float = 0.0
		for y: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				var behind: float = bare.get_pixel(x, y).srgb_to_linear().get_luminance()
				var with_text: float = written.get_pixel(x, y).srgb_to_linear().get_luminance()
				if absf(with_text - behind) >= TEXT_CHANGE:
					lightest = maxf(lightest, behind)
				if with_text >= INK_LEAST and with_text - behind >= INK_GAIN:
					inks.append(with_text)
		inks.sort()
		var ink: float = inks[floori(inks.size() / 2.0)] if not inks.is_empty() else NAN
		lines.append("\"%s\" at y %.0f to %.0f, x %.0f to %.0f: ink %.3f, the lightest behind its letters %.3f, %.1f:1" % [
				texts[index].text, on_screen.position.y, on_screen.end.y, on_screen.position.x, on_screen.end.x,
				ink, lightest, (ink + LUMINANCE_FLARE) / (lightest + LUMINANCE_FLARE)])
	return lines
