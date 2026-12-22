extends "res://tests/support/player_test.gd"

const FLOOR_HALF: float = 400.0
const SETTLE_FRAMES: int = 4
const EDGE_GAP: float = 40.0
const BELOW_THE_VIEW: float = 320.0
const ZOOMS: Array[float] = [0.75, 1.0, 2.0]
const TOLERANCE: float = 0.6
const MARGIN: float = 16.0
const SHAKE: float = 12.0
const SHAKE_FRAMES: int = 30


class ShakingView:
	extends Node

	var rest: Transform2D
	var reach: float = 0.0

	func _process(_delta: float) -> void:
		reach = -reach
		get_viewport().canvas_transform = rest.translated(Vector2(reach, reach))


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width") as int,
			ProjectSettings.get_setting("display/window/size/viewport_height") as int)
	await process_frame
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	make_platform(-FLOOR_HALF, FLOOR_HALF)
	var man: Player = spawn_player(Vector2.ZERO)
	put_a_stand_in(man)
	await wait_until_on_floor(man)
	var results: Array[bool] = []
	results.append(await _the_prompt_stays_whole_at_every_edge(man, settings))
	results.append(await _away_from_the_edges_it_is_over_the_man(man, settings))
	results.append(await _it_goes_back_over_him_when_the_view_moves(man, settings))
	results.append(await _it_holds_still_in_the_corner_while_the_view_shakes(man, settings))
	results.append(await _a_new_text_at_the_edge_is_whole_at_once(man, settings))
	finish(results)


func _the_prompt_stays_whole_at_every_edge(man: Player, settings: GameSettings) -> bool:
	var view: Rect2 = root.get_visible_rect()
	var kept_in: Rect2 = view.grow(TOLERANCE - MARGIN)
	var spots: Dictionary[String, Vector2] = {
		"left": Vector2(EDGE_GAP, view.size.y * 0.6),
		"right": Vector2(view.size.x - EDGE_GAP, view.size.y * 0.6),
		"bottom left": Vector2(EDGE_GAP, view.size.y),
		"bottom right": Vector2(view.size.x - EDGE_GAP, view.size.y),
		"top": Vector2(view.size.x * 0.5, EDGE_GAP),
		"top left": Vector2(EDGE_GAP, EDGE_GAP),
		"top right": Vector2(view.size.x - EDGE_GAP, EDGE_GAP),
		"below": Vector2(view.size.x * 0.5, view.size.y + BELOW_THE_VIEW),
	}
	var out: Array[String] = []
	var seen: int = 0
	for text_size: float in GameSettings.TEXT_SIZES:
		for hold: bool in [false, true]:
			await _grab(man, settings, text_size, hold)
			for zoom: float in ZOOMS:
				for spot: String in spots:
					await _look(man, spots[spot], zoom)
					seen += 1
					for part: Control in _parts(man):
						if not kept_in.encloses(_on_screen(part)):
							out.append("%s x%.2f hold %s zoom %.2f %s %s" % [spot, text_size, hold, zoom,
									part.name, _on_screen(part)])
	await _let_go(man, settings)
	return report(out.is_empty(), "the prompt is whole on the screen in all %d cases at its edges; out: %d %s"
			% [seen, out.size(), out.slice(0, 4)])


func _away_from_the_edges_it_is_over_the_man(man: Player, settings: GameSettings) -> bool:
	var view: Rect2 = root.get_visible_rect()
	var off: Array[String] = []
	for text_size: float in GameSettings.TEXT_SIZES:
		for hold: bool in [false, true]:
			await _grab(man, settings, text_size, hold)
			await _look(man, view.get_center(), 1.0)
			var plate: Rect2 = _on_screen(_parts(man)[0])
			var feet: Vector2 = man.get_global_transform_with_canvas().origin
			if absf(plate.get_center().x - feet.x) > TOLERANCE or plate.end.y > feet.y - body_size(man).y:
				off.append("x%.2f hold %s: plate %s, feet %s" % [text_size, hold, plate, feet])
	await _let_go(man, settings)
	return report(off.is_empty(), "mid-screen the prompt is centred over the man's head; off: %s" % [off])


func _it_goes_back_over_him_when_the_view_moves(man: Player, settings: GameSettings) -> bool:
	var view: Rect2 = root.get_visible_rect()
	await _grab(man, settings, GameSettings.TEXT_SIZES.max(), true)
	await _look(man, view.get_center(), 1.0)
	var before: Rect2 = _on_screen(_parts(man)[0])
	for spot: Vector2 in [Vector2(EDGE_GAP, view.size.y), Vector2(view.size.x - EDGE_GAP, EDGE_GAP)]:
		await _look(man, spot, 1.0)
	await _look(man, view.get_center(), 1.0)
	var after: Rect2 = _on_screen(_parts(man)[0])
	await _let_go(man, settings)
	return report((after.position - before.position).length() <= TOLERANCE and (after.size - before.size).length()
			<= TOLERANCE, "back mid-screen after two corners, the prompt is where it was: %s, before %s" % [after, before])


func _it_holds_still_in_the_corner_while_the_view_shakes(man: Player, settings: GameSettings) -> bool:
	await _grab(man, settings, GameSettings.DEFAULT_TEXT_SIZE, false)
	await _look(man, Vector2(EDGE_GAP, EDGE_GAP), 1.0)
	var shaking: ShakingView = ShakingView.new()
	shaking.rest = root.canvas_transform
	shaking.reach = SHAKE
	root.add_child(shaking)
	await _settle()
	var corner: Vector2 = Vector2(MARGIN, MARGIN)
	var farthest: float = 0.0
	for _frame: int in SHAKE_FRAMES:
		await process_frame
		farthest = maxf(farthest, _on_screen(_parts(man)[0]).position.distance_to(corner))
	shaking.free()
	await _let_go(man, settings)
	return report(farthest <= TOLERANCE,
			"in the top left corner with the view shaking %.0f px a frame, the prompt stays at %s: %.1f px off at worst"
			% [SHAKE, corner, farthest])


func _a_new_text_at_the_edge_is_whole_at_once(man: Player, settings: GameSettings) -> bool:
	var view: Rect2 = root.get_visible_rect()
	var worst: float = 0.0
	await _grab(man, settings, GameSettings.TEXT_SIZES.max(), false)
	for spot: Vector2 in [Vector2(EDGE_GAP, view.size.y * 0.6), Vector2(view.size.x - EDGE_GAP, view.size.y * 0.6),
			Vector2(EDGE_GAP, EDGE_GAP), Vector2(view.size.x - EDGE_GAP, EDGE_GAP)]:
		for hold: bool in [true, false]:
			await _look(man, spot, 1.0)
			settings.set_hold_to_escape(hold)
			for _frame: int in SETTLE_FRAMES:
				await process_frame
				var plate: Rect2 = _on_screen(_parts(man)[0])
				worst = maxf(worst, maxf(view.position.x - plate.position.x, plate.end.x - view.end.x))
				worst = maxf(worst, maxf(view.position.y - plate.position.y, plate.end.y - view.end.y))
	await _let_go(man, settings)
	return report(worst <= 0.0, "changing the hold option mid-grab at an edge never shows it cut: %.1f px out at worst"
			% worst)


func _grab(man: Player, settings: GameSettings, text_size: float, hold: bool) -> void:
	settings.set_text_size(text_size)
	settings.set_hold_to_escape(hold)
	(man.get_node(^"GrabEscape") as GrabEscape).grabbed.emit()
	await _settle()


func _let_go(man: Player, settings: GameSettings) -> void:
	(man.get_node(^"GrabEscape") as GrabEscape).broke_free.emit()
	settings.set_text_size(GameSettings.DEFAULT_TEXT_SIZE)
	settings.set_hold_to_escape(false)
	root.canvas_transform = Transform2D.IDENTITY
	await _settle()


func _look(man: Player, feet_at: Vector2, zoom: float) -> void:
	root.canvas_transform = Transform2D(0.0, Vector2(zoom, zoom), 0.0, feet_at - man.global_position * zoom)
	await _settle()


func _settle() -> void:
	for _frame: int in SETTLE_FRAMES:
		await process_frame


func _parts(man: Player) -> Array[Control]:
	var prompt: GrabPrompt = man.get_node(^"GrabPrompt") as GrabPrompt
	return [prompt.get_node(^"%Plate") as Control, prompt.get_node(^"%Glyph") as Control,
			prompt.get_node(^"%Label") as Control]


static func _on_screen(item: Control) -> Rect2:
	return item.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, item.size)
