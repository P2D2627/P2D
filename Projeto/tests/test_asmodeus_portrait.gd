extends "res://tests/support/player_test.gd"

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const SPEAKER: String = "Asmodeus"
const FACE_ROWS: Vector2i = Vector2i(84, 110)
const HORNS_TOP: int = 20
const MIN_ALPHA: float = 0.5
const OFF_CENTRE_SHARE: float = 0.08


func _initialize() -> void:
	await process_frame
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate() as DialogueBalloon
	root.add_child(balloon)
	balloon.show_portrait(SPEAKER)
	await process_frame
	var results: Array[bool] = [
		_her_face_is_in_the_middle_of_the_frame(balloon),
		_her_horns_are_in_the_picture(balloon),
	]
	balloon.queue_free()
	await process_frame
	finish(results)


func _her_face_is_in_the_middle_of_the_frame(balloon: DialogueBalloon) -> bool:
	var atlas: AtlasTexture = balloon.portraits[SPEAKER] as AtlasTexture
	var face: Vector2 = _opaque_span(atlas.atlas.get_image(), FACE_ROWS)
	var portrait: TextureRect = balloon.get_node(^"%Portrait") as TextureRect
	var vignette: Control = balloon.get_node(^"%Vignette") as Control
	var to_frame: float = portrait.size.x / atlas.region.size.x
	var from_left: float = (face.x + face.y) / 2.0 - atlas.region.position.x
	var face_x: float = portrait.position.x + to_frame * (atlas.region.size.x - from_left if portrait.flip_h
			else from_left)
	var off: float = absf(face_x - vignette.size.x / 2.0) / vignette.size.x
	return report(off <= OFF_CENTRE_SHARE,
			"Her face is %.0f %% of the frame's width off its middle (at most %.0f %%)"
			% [off * 100.0, OFF_CENTRE_SHARE * 100.0])


func _her_horns_are_in_the_picture(balloon: DialogueBalloon) -> bool:
	var atlas: AtlasTexture = balloon.portraits[SPEAKER] as AtlasTexture
	var horns: Vector2 = _opaque_span(atlas.atlas.get_image(), Vector2i(HORNS_TOP, FACE_ROWS.x))
	var region: Rect2 = atlas.region
	return report(region.position.x <= horns.x and region.end.x >= horns.y and region.position.y <= HORNS_TOP,
			"Both horns are in the picture: x %.0f to %.0f from y %d, region %s" % [horns.x, horns.y, HORNS_TOP, region])


func _opaque_span(image: Image, rows: Vector2i) -> Vector2:
	if image.is_compressed():
		image.decompress()
	var span: Vector2 = Vector2(image.get_width(), 0.0)
	for y: int in range(rows.x, rows.y):
		for x: int in image.get_width():
			if image.get_pixel(x, y).a >= MIN_ALPHA:
				span = Vector2(minf(span.x, x), maxf(span.y, x))
	return span
