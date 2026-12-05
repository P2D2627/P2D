extends "res://tests/support/player_test.gd"

const DrawOrder := preload("res://tests/support/draw_order.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/lust/level1_lit.tscn")
const SETUP_FRAMES: int = 10
const DRAWN_ALPHA: float = 0.06
const MAX_KEY_GAP: float = 32.0


func _initialize() -> void:
	var level: Node = LEVEL_SCENE.instantiate()
	root.add_child(level)
	await wait_frames(SETUP_FRAMES)
	var statues: Array[Sprite2D] = []
	var keys: Array[Node2D] = []
	for child: Node in level.get_node(^"GateUnlockers").get_children():
		if child is GateUnlocker:
			statues.append(child.get_node(^"%Statue") as Sprite2D)
			keys.append(child.get_node(^"%UseKey") as Node2D)
	var characters: Array[CanvasItem] = [level.get_node(^"Player") as CanvasItem]
	for dog: Node in level.get_node(^"Dogs").get_children():
		if dog is CanvasItem:
			characters.append(dog as CanvasItem)
	var behind: Array[CanvasItem] = [level.get_node(^"Background") as CanvasItem,
			level.get_node(^"Backdrop") as CanvasItem]
	var results: Array[bool] = []
	results.append(_characters_over_the_statues(statues, characters))
	results.append(_statues_over_the_backdrop(statues, behind))
	results.append(_keys_just_over_the_statues(statues, keys))
	level.queue_free()
	await physics_frame
	finish(results)


func _characters_over_the_statues(statues: Array[Sprite2D], characters: Array[CanvasItem]) -> bool:
	var under: Array[String] = []
	for statue: Sprite2D in statues:
		for character: CanvasItem in characters:
			if not DrawOrder.drawn_over(character, statue):
				under.append("%s under %s" % [character.name, statue.get_parent().name])
	return report(not statues.is_empty() and under.is_empty(),
			"The man and %d dogs drawn over each of %d statues; under one: %s"
			% [characters.size() - 1, statues.size(), under.slice(0, 6)])


func _statues_over_the_backdrop(statues: Array[Sprite2D], behind: Array[CanvasItem]) -> bool:
	var hidden: Array[String] = []
	for statue: Sprite2D in statues:
		for item: CanvasItem in behind:
			if not DrawOrder.drawn_over(statue, item):
				hidden.append("%s under %s" % [statue.get_parent().name, item.name])
	return report(not statues.is_empty() and hidden.is_empty(),
			"Each statue drawn over the background and the backdrop; under them: %s" % [hidden])


func _keys_just_over_the_statues(statues: Array[Sprite2D], keys: Array[Node2D]) -> bool:
	var wrong: Array[String] = []
	var gaps: Array[float] = []
	for index: int in statues.size():
		var statue: Sprite2D = statues[index]
		var key: Node2D = keys[index]
		var glyph: Control = key.get_node(^"%Glyph") as Control
		var key_bottom: float = glyph.get_global_rect().end.y - (key.get_parent() as Node2D).global_position.y
		var gap: float = _drawn_top(statue) - key_bottom
		gaps.append(snappedf(gap, 0.1))
		if gap < 0.0 or gap > MAX_KEY_GAP:
			wrong.append(statue.get_parent().name)
	return report(not statues.is_empty() and wrong.is_empty(),
			"Each statue's key between 0 and %.0f px over the top of its drawing: gaps %s px; wrong: %s"
			% [MAX_KEY_GAP, gaps, wrong])


func _drawn_top(statue: Sprite2D) -> float:
	var image: Image = statue.texture.get_image()
	if image.is_compressed():
		image.decompress()
	var frame_width: int = floori(float(image.get_width()) / statue.hframes)
	var top: int = image.get_height()
	for y: int in image.get_height():
		if _row_drawn(image, GateUnlocker.UNLIT_CELL * frame_width, frame_width, y):
			top = y
			break
	var sheet_top: float = statue.offset.y - image.get_height() / 2.0
	return statue.position.y + (sheet_top + top) * statue.scale.y


func _row_drawn(image: Image, from_x: int, width: int, y: int) -> bool:
	for x: int in range(from_x, from_x + width):
		if image.get_pixel(x, y).a > DRAWN_ALPHA:
			return true
	return false
