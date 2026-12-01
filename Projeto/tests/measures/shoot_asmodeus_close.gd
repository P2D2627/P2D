# Screenshots and numbers of Asmodeus's first talk with the man in level 1 (asmodeus_offer), with the
# level's own camera, limits and director: the man is put at phase 2's save point, she appears as in
# play, and the shot is taken once the camera settles on her first line, again once the answers show,
# and with the first answer pointed at. It prints, in px of the 1920 x 1080 screen, the zoom, the
# figures' top and bottom, the bars and the answers' wheel. With a window:
# godot --path Projeto --resolution 1920x1080 --script res://tests/measures/shoot_asmodeus_close.gd -- <out dir> <name>
extends "res://tests/support/base_test.gd"

const Lesson = preload("res://scenes/levels/crucifix_lesson/crucifix_lesson.gd")
const SCENE_PATH: String = "res://scenes/levels/lust/level1.tscn"
const SCREEN: Vector2 = Vector2(1920.0, 1080.0)
## Frames past the camera's move before a shot is taken.
const SETTLE_FRAMES: int = 30
## The most frames it waits for her to talk, or for the answers.
const MOST_FRAMES: int = 900
const HALF_TAP_FRAMES: int = 3
## Frames between the two close-ups of the plate: a second at 60 fps.
const DRIFT_FRAMES: int = 60
## How many window pixels each way around a corner of the text are read for the mist.
const CORNER_REACH: int = 2
## How much less than Plate Darkness a corner may read, for the 8 bits of each colour.
const OPACITY_TOLERANCE: float = 0.02


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var shot_name: String = args[1] if args.size() > 1 else "shot"
	await process_frame
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.reset()
	progress.opening_due = false
	progress.mark_event(&"velvet_met")
	progress.mark_event(Lesson.PASSED_EVENT)
	var level: Level = (load(SCENE_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	await physics_frame
	level.get_node(^"Dogs").process_mode = Node.PROCESS_MODE_DISABLED
	# In the save point's area, at its middle across and at the height he respawns at, as when he walks in.
	var area_x: float = (level.get_node(^"Phase2Save/CollisionShape2D") as Node2D).global_position.x
	var respawn_y: float = (level.get_node(^"Phase2Save/Respawn") as Node2D).global_position.y
	level.player.global_position = Vector2(area_x, respawn_y - 1.0)
	level.player.velocity = Vector2.ZERO
	var asmodeus: Asmodeus = level.get_node(^"Asmodeus") as Asmodeus
	var camera: GameCamera = level.get_node(^"GameCamera") as GameCamera
	var framing: TalkFraming = camera.get_node(^"TalkFraming") as TalkFraming
	var frames: int = 0
	while _balloon_of(asmodeus) == null and frames < MOST_FRAMES:
		await physics_frame
		frames += 1
	var balloon: DialogueBalloon = _balloon_of(asmodeus)
	if balloon == null:
		var save: SavePoint = level.get_node(^"Phase2Save") as SavePoint
		var director: Node = level.get_node(^"AsmodeusDirector")
		print("no talk after %d frames: man at %s, on floor %s, dead %s; save reached %s; due cue \"%s\"; room"
				% [frames, level.player.global_position, level.player.is_on_floor(), level.player.is_dead(),
				save.is_reached(), director.get(&"_due_cue")]
				+ " for her %s" % asmodeus.can_appear_next_to(level.player.global_position))
		quit(1)
		return
	await wait_frames(ceili(framing.enter_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	_shoot(out_dir, shot_name + "_line", level, asmodeus, camera, framing, balloon)
	frames = 0
	while is_instance_valid(balloon) and not balloon.is_at_a_choice() and frames < MOST_FRAMES:
		await _tap(balloon.next_action)
		frames += HALF_TAP_FRAMES * 2
	# The wheel shows once the line with the answers is typed and, in the close shot, the camera has leaned
	# to the man. Waited for, not tapped for: a tap with the wheel up would choose.
	frames = 0
	while is_instance_valid(balloon) and not balloon.is_mans_turn() and frames < MOST_FRAMES:
		await physics_frame
		frames += 1
	if not is_instance_valid(balloon) or not balloon.is_mans_turn():
		print("no answers after %d frames" % frames)
		quit(1)
		return
	await wait_frames(ceili(framing.lean_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	_shoot(out_dir, shot_name + "_answers", level, asmodeus, camera, framing, balloon)
	# The first answer pointed at, as the stick held left does, to see its plate.
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	Input.action_press(wheel.aim_left)
	await wait_frames(SETTLE_FRAMES)
	_shoot(out_dir, shot_name + "_pointed", level, asmodeus, camera, framing, balloon)
	_shoot_plate(out_dir, shot_name + "_plate", wheel.slots[0].get_node(^"Plate") as Control)
	if not await _text_corners_dark(wheel, wheel.slots[0].get_node(^"Plate") as Control):
		Input.action_release(wheel.aim_left)
		quit(1)
		return
	# A second later, to see the mist drift.
	await wait_frames(DRIFT_FRAMES)
	_shoot_plate(out_dir, shot_name + "_plate_later", wheel.slots[0].get_node(^"Plate") as Control)
	Input.action_release(wheel.aim_left)
	quit(0)


## A close-up of plate and what fades around it, three times bigger, and the brightness across its left
## edge, at a quarter, the middle and three quarters of its height, from inside it to past its fade, in
## px of the window.
func _shoot_plate(out_dir: String, shot: String, plate: Control) -> void:
	var image: Image = root.get_texture().get_image()
	var to_window: Transform2D = root.get_final_transform() * plate.get_global_transform_with_canvas()
	var rect: Rect2 = to_window * Rect2(Vector2.ZERO, plate.size)
	var margin: float = 60.0 * to_window.get_scale().x
	var area: Rect2i = Rect2i(rect.grow(margin)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var close: Image = image.get_region(area)
	close.resize(area.size.x * 3, area.size.y * 3, Image.INTERPOLATE_NEAREST)
	close.save_png("%s/%s.png" % [out_dir, shot])
	for share: float in [0.25, 0.5, 0.75]:
		var y: int = roundi(rect.position.y + rect.size.y * share)
		var profile: Array[String] = []
		for x: int in range(roundi(rect.position.x + 12.0), roundi(rect.position.x - margin) - 1, -2):
			profile.append("%d:%.2f" % [roundi(rect.position.x) - x, image.get_pixel(x, y).get_luminance()])
		print(("%s: plate %s in the window; at %d%% of its height, brightness from 12 px inside its left"
				+ " edge outwards (px past the edge: luminance) %s") % [shot, rect, roundi(share * 100.0),
				" ".join(profile)])


## Whether the mist is at least Plate Darkness at the four corners of the text's lines, Plate Padding in
## from the plate's, and prints it. Black over the level, its opacity is 1 less the brightness with it
## over the brightness without it. At each corner the darkest of the pixels around is taken, so a
## letter's stroke on the corner, as bright with the mist as without, never counts.
func _text_corners_dark(wheel: DialogueWheel, plate: Control) -> bool:
	var to_window: Transform2D = root.get_final_transform() * plate.get_global_transform_with_canvas()
	var text: Rect2 = to_window * Rect2(wheel.plate_padding, plate.size - wheel.plate_padding * 2.0)
	var with_mist: Image = root.get_texture().get_image()
	var shadow: CanvasItem = plate.get_node(^"Shadow") as CanvasItem
	shadow.hide()
	await wait_frames(2)
	var without: Image = root.get_texture().get_image()
	shadow.show()
	var dark: bool = true
	var seen: Array[String] = []
	for corner: Vector2 in [text.position, Vector2(text.end.x, text.position.y),
			Vector2(text.position.x, text.end.y), text.end]:
		var opacity: float = 0.0
		for dx: int in range(-CORNER_REACH, CORNER_REACH + 1):
			for dy: int in range(-CORNER_REACH, CORNER_REACH + 1):
				var x: int = roundi(corner.x) + dx
				var y: int = roundi(corner.y) + dy
				var bare: float = without.get_pixel(x, y).get_luminance()
				if bare > 0.0:
					opacity = maxf(opacity, 1.0 - with_mist.get_pixel(x, y).get_luminance() / bare)
		dark = dark and opacity >= wheel.plate_darkness - OPACITY_TOLERANCE
		seen.append("%.2f" % opacity)
	print("mist at the text's corners (top left, top right, bottom left, bottom right): %s; at least %.2f %s"
			% [" ".join(seen), wheel.plate_darkness, dark])
	return dark


func _shoot(out_dir: String, shot: String, level: Level, asmodeus: Asmodeus, camera: GameCamera,
		framing: TalkFraming, balloon: DialogueBalloon) -> void:
	var image: Image = root.get_texture().get_image()
	image.save_png("%s/%s.png" % [out_dir, shot])
	var man: Rect2 = _on_screen(level.player.get_node(^"Sprite") as Node2D)
	var her: Rect2 = _on_screen(asmodeus.get_figure())
	var figures: Rect2 = man.merge(her)
	var bar: float = framing.get_bar_height()
	var wheel: Rect2 = balloon.get_answers_rect()
	var view: Vector2 = camera.get_screen_center_position()
	print(("%s: image %s; zoom %.3f; camera at %s, view centre %s (limits %d..%d x %d..%d); figures y %.1f to"
			+ " %.1f (%.1f tall; man %.1f to %.1f, her %.1f to %.1f), x %.1f to %.1f; bars %.1f px (picture"
			+ " y %.1f to %.1f); wheel y %.1f to %.1f, x %.1f to %.1f") % [shot, image.get_size(),
			camera.zoom.x, camera.global_position, view, camera.limit_left, camera.limit_right,
			camera.limit_top, camera.limit_bottom, figures.position.y, figures.end.y, figures.size.y,
			man.position.y, man.end.y, her.position.y, her.end.y, figures.position.x, figures.end.x, bar,
			bar, SCREEN.y - bar, wheel.position.y, wheel.end.y, wheel.position.x, wheel.end.x])


## figure's drawn rect on the screen, through the canvas transform, so the camera's limits count.
func _on_screen(figure: Node2D) -> Rect2:
	var rect: Rect2 = TalkFraming.drawn_rect(figure)
	var to_screen: Transform2D = figure.get_viewport().get_canvas_transform()
	var top_left: Vector2 = to_screen * rect.position
	return Rect2(top_left, to_screen * rect.end - top_left)


func _balloon_of(talker: Node) -> DialogueBalloon:
	for child: Node in talker.get_children():
		if child is DialogueBalloon and not child.is_queued_for_deletion():
			return child as DialogueBalloon
	return null


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_frames(HALF_TAP_FRAMES)


func wait_frames(count: int) -> void:
	for _frame: int in count:
		await physics_frame
