# Checks the pour's art against its hitbox: under the head, where the Drop takes SP, a full stream is drawn.
extends "res://tests/support/player_test.gd"

const POUR_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/vomit_pour.tscn")
const STATS_PATH: String = "res://scenes/characters/demon/glutton/glutton_stats.tres"
## A high fall, where the old art showed the stream late and lost it early.
const FLOOR_Y: float = 600.0
const POUR_SECONDS: float = 1.5
## How far off, in px of the game, the drawn stream may be from the Drop.
const TOLERANCE: float = 1.5
## The sheet's loop frames, whose body and splash bands are full.
const LOOP_FIRST: int = 6
const LOOP_LAST: int = 10


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(await _the_art_covers_the_drop_from_start_to_end())
	finish(results)


func _the_art_covers_the_drop_from_start_to_end() -> bool:
	make_platform(-1000.0, 1000.0, FLOOR_Y)
	var stats: GluttonStats = load(STATS_PATH) as GluttonStats
	var pour: VomitPour = POUR_SCENE.instantiate() as VomitPour
	root.add_child(pour)
	await physics_frame
	pour.start(stats, 1.0)
	var art: Node2D = pour.get_node("Art") as Node2D
	var head_depth: float = ((art.get("head_bottom") as float)
			- (art.get("mouth_in_frame") as Vector2).y) / 2.0
	var stop_frame: int = roundi(POUR_SECONDS * Engine.physics_ticks_per_second)
	var frames: int = 0
	var bad_frames: int = 0
	var first_bad: String = ""
	while is_instance_valid(pour) and frames < MAX_FRAMES:
		await physics_frame
		if not is_instance_valid(pour):
			break
		frames += 1
		if frames == stop_frame:
			pour.stop()
		var problem: String = _problem(pour, art, head_depth)
		if problem != "":
			bad_frames += 1
			if first_bad == "":
				first_bad = "frame %d: %s" % [frames, problem]
	return report(bad_frames == 0 and frames < MAX_FRAMES,
			"Pour %.0f px high: %d of %d frames with art off its hitbox%s"
			% [FLOOR_Y, bad_frames, frames, "" if first_bad == "" else " (first, " + first_bad + ")"])


## What is wrong with the art this frame, or "" if it covers the Drop under the head.
func _problem(pour: VomitPour, art: Node2D, head_depth: float) -> String:
	var drop: Rect2 = pour.get_world_pieces()[1]
	if drop.size.y <= 0.0:
		return ""
	var hit_top: float = maxf(drop.position.y - pour.global_position.y, head_depth)
	var hit_bottom: float = drop.end.y - pour.global_position.y
	if hit_bottom - VomitPour.CONTACT_DEPTH <= hit_top + TOLERANCE:
		return ""
	var spans: Array[Vector2] = []
	for piece_name: String in ["Body", "Splash"]:
		var piece: Sprite2D = art.get_node(piece_name) as Sprite2D
		if not piece.visible:
			continue
		var frame: int = int(piece.region_rect.position.x / (art.get("frame_size") as Vector2).x)
		if frame < LOOP_FIRST or frame > LOOP_LAST:
			return "%s drawn with frame %d, not a full one" % [piece_name, frame]
		var top: float = piece.position.y * art.scale.y
		var bottom: float = (piece.position.y + piece.region_rect.size.y * piece.scale.y) * art.scale.y
		spans.append(Vector2(top, bottom))
		if piece_name == "Body" and top < hit_top - TOLERANCE:
			return "body drawn from %.1f, above the hitbox's tail at %.1f" % [top, hit_top]
	var covered: float = hit_top
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for span: Vector2 in spans:
		if span.x > covered + TOLERANCE:
			break
		covered = maxf(covered, span.y)
	if covered < hit_bottom - VomitPour.CONTACT_DEPTH - TOLERANCE:
		return "hitbox %.1f to %.1f, drawn only to %.1f" % [hit_top, hit_bottom, covered]
	return ""
