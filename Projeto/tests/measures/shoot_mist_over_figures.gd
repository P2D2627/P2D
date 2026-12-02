# Numbers and screenshots of the pointed answer's mist against the two figures of a talk, with each answer
# pointed in turn. "normal": the shot under the wheel, with Asmodeus (the tallest figure, so her head
# comes closest to the wheel) and level 1's four longest answers, then three. "close": her first meeting's
# close shot (asmodeus_offer), with its own answers, once the camera has leaned to the man. For each answer
# it prints, in px of the 1920 x 1080 viewport, the plate, the furthest the mist's rect reaches down, and
# over each figure's drawn rect the most opacity the mist adds and how far under the figure's top it still
# adds at least VISIBLE. Opacity is 1 less the brightness with the mist over the brightness without it, the
# game paused between the two shots so only the mist differs. As a control, the same reading over the plate
# must find the mist's core; on its darkest pixels the 8 bits put it a few hundredths over the shader's
# most, Plate Darkness plus Depth (0.85). Run with a 1280 x 720 window:
# godot --path Projeto --resolution 1280x720 --script res://tests/measures/shoot_mist_over_figures.gd -- <out dir> <normal|close>
extends "res://tests/support/player_test.gd"

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const CAMERA_SCENE: PackedScene = preload("res://scenes/others/camera/game_camera.tscn")
const ASMODEUS_SCENE: PackedScene = preload("res://scenes/characters/demon/asmodeus.tscn")
const LONGEST: Array[String] = ["(Say you're not weak like them)", "(Admit you might be like them)",
		"(Say you've earned a reward)", "(Ask what happened to them)"]
const FIRST_CUE: String = "asmodeus_offer"
## Where she stands from the man, in px: her Appear Offset.
const ASMODEUS_AT: float = 300.0
const SETTLE_FRAMES: int = 30
const MOST_FRAMES: int = 900
## The least opacity counted as mist over a figure: above the 8 bits' noise.
const VISIBLE: float = 0.03
## Under this brightness, a pixel without the mist is too dark to read the mist's opacity on.
const LEAST_BARE: float = 0.05
## Where the stick is held, one after the other, to point at every answer once.
const AIMS: Array[Vector2] = [Vector2(-1.0, -0.5), Vector2(1.0, -0.5), Vector2(-1.0, 0.5), Vector2(1.0, 0.5),
		Vector2(0.0, 1.0)]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var close: bool = args.size() > 1 and args[1] == "close"
	await process_frame
	make_platform(-4000.0, 4000.0)
	var player: Player = await spawn_on_floor(Vector2(0.0, -2.0))
	if player == null:
		print("the man never landed")
		quit(1)
		return
	var camera: GameCamera = CAMERA_SCENE.instantiate() as GameCamera
	camera.player = player
	root.add_child(camera)
	camera.make_current()
	await physics_frame
	put_a_stand_in(player)
	print("window %s, viewport %s" % [root.size, root.get_visible_rect().size])
	if close:
		await _measure(player, camera, out_dir, "close", 0)
	else:
		for count: int in [4, 3]:
			await _measure(player, camera, out_dir, "normal", count)
	quit(0)


## One talk: count of level 1's longest answers in the normal shot, or with count 0 her first meeting.
func _measure(player: Player, camera: GameCamera, out_dir: String, shot: String, count: int) -> void:
	var framing: TalkFraming = camera.get_node(^"TalkFraming") as TalkFraming
	var asmodeus: Asmodeus = ASMODEUS_SCENE.instantiate() as Asmodeus
	asmodeus.player = player
	asmodeus.position = Vector2(player.global_position.x + ASMODEUS_AT, 0.0)
	root.add_child(asmodeus)
	var balloon: DialogueBalloon
	if count == 0:
		asmodeus.talk(FIRST_CUE)
		balloon = _balloon_of(asmodeus)
		await wait_frames(ceili(framing.enter_time * Engine.physics_ticks_per_second))
		balloon.skip_to_the_next_choice()
		var label: DialogueLabel = balloon.get_node(^"%DialogueLabel") as DialogueLabel
		var typing_waited: int = 0
		while not (balloon.is_at_a_choice() and label.is_typing) and typing_waited < SETTLE_FRAMES:
			await process_frame
			typing_waited += 1
		label.skip_typing()
	else:
		var text: String = "~ start\nAsmodeus: Choose.\n"
		for index: int in count:
			text += "- %s\n" % LONGEST[index]
		text += "=> END\n"
		var dialogue: DialogueResource = root.get_node(^"DialogueManager").call(&"create_resource_from_text", text)
		balloon = BALLOON_SCENE.instantiate() as DialogueBalloon
		asmodeus.add_child(balloon)
		balloon.start(dialogue, "start")
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	var frames: int = 0
	while not wheel.visible and frames < MOST_FRAMES:
		await physics_frame
		frames += 1
	# In the normal shot the first shot holds Hold Time before the lean to the man; in the close one the
	# answers show once that lean is over.
	var still: float = framing.lean_time if count == 0 else framing.enter_time + framing.hold_time + framing.lean_time
	await wait_frames(ceili(still * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	var to_window: Transform2D = root.get_final_transform()
	var seen: Array[int] = []
	for aim: Vector2 in AIMS:
		_hold_aim(wheel, aim)
		await wait_frames(SETTLE_FRAMES)
		var pointed: int = wheel.selected
		if pointed < 0 or pointed in seen:
			continue
		seen.append(pointed)
		paused = true
		await process_frame
		var plate: Control = wheel.slots[pointed].get_node(^"Plate") as Control
		var shadow: CanvasItem = plate.get_node(^"Shadow") as CanvasItem
		var with_mist: Image = root.get_texture().get_image()
		shadow.hide()
		await wait_frames(2)
		var without: Image = root.get_texture().get_image()
		shadow.show()
		paused = false
		with_mist.save_png("%s/%s%d_pointed%d.png" % [out_dir, shot, count, pointed])
		var to_canvas: Transform2D = plate.get_global_transform_with_canvas()
		var plate_rect: Rect2 = to_canvas * Rect2(Vector2.ZERO, plate.size)
		var reach: float = plate_rect.end.y + wheel.plate_feather * to_canvas.get_scale().y
		var line: String = ("%s shot, %d answers, answer %d pointed: plate y %.1f to %.1f, x %.1f to %.1f; mist"
				+ " rect down to y %.1f; zoom %.3f") % [shot, wheel.get(&"_count"), pointed, plate_rect.position.y,
				plate_rect.end.y, plate_rect.position.x, plate_rect.end.x, reach, camera.zoom.x]
		line += "\n  control, over the plate: %s" % _mist_over(plate_rect, to_window, with_mist, without)
		for figure: Node2D in [player.get_node(^"Sprite") as Node2D, asmodeus.get_figure()]:
			var on_screen: Rect2 = root.get_canvas_transform() * TalkFraming.drawn_rect(figure)
			line += "\n  %s" % _mist_over(on_screen, to_window, with_mist, without)
		print(line)
	_hold_aim(wheel, Vector2.ZERO)
	balloon.queue_free()
	await wait_frames(ceili((framing.bars_out_time + framing.return_time) * Engine.physics_ticks_per_second)
			+ SETTLE_FRAMES)
	asmodeus.queue_free()
	await wait_frames(2)


## Holds the wheel's aim actions as a stick held towards aim would; zero lets them all go.
func _hold_aim(wheel: DialogueWheel, aim: Vector2) -> void:
	for action: StringName in [wheel.aim_left, wheel.aim_right, wheel.aim_up, wheel.aim_down]:
		Input.action_release(action)
	if aim.x < 0.0:
		Input.action_press(wheel.aim_left, -aim.x)
	elif aim.x > 0.0:
		Input.action_press(wheel.aim_right, aim.x)
	if aim.y < 0.0:
		Input.action_press(wheel.aim_up, -aim.y)
	elif aim.y > 0.0:
		Input.action_press(wheel.aim_down, aim.y)


## The mist over rect, in px of the viewport: the most opacity it adds there, and the lowest row, from
## the rect's top, where it adds at least VISIBLE.
func _mist_over(rect: Rect2, to_window: Transform2D, with_mist: Image, without: Image) -> String:
	var in_window: Rect2i = Rect2i(to_window * rect).intersection(Rect2i(Vector2i.ZERO, with_mist.get_size()))
	var most: float = 0.0
	var lowest: int = -1
	for y: int in range(in_window.position.y, in_window.end.y):
		for x: int in range(in_window.position.x, in_window.end.x):
			var bare: float = without.get_pixel(x, y).get_luminance()
			if bare < LEAST_BARE:
				continue
			var opacity: float = 1.0 - with_mist.get_pixel(x, y).get_luminance() / bare
			most = maxf(most, opacity)
			if opacity >= VISIBLE:
				lowest = y
	var depth: float = (float(lowest - in_window.position.y) / to_window.get_scale().y) if lowest >= 0 else -1.0
	return ("y %.1f to %.1f, x %.1f to %.1f: most opacity %.2f; at least %.2f down to %.1f px under its top"
			+ " (-1: nowhere)") % [rect.position.y, rect.end.y, rect.position.x, rect.end.x, most, VISIBLE, depth]


func _balloon_of(talker: Node) -> DialogueBalloon:
	for child: Node in talker.get_children():
		if child is DialogueBalloon:
			return child as DialogueBalloon
	return null
