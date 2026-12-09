extends "res://tests/support/base_test.gd"

const Lesson = preload("res://scenes/levels/crucifix_lesson/crucifix_lesson.gd")
const AnswerContrast = preload("res://tests/support/answer_contrast.gd")
const SCENE_PATH: String = "res://scenes/levels/lust/level1.tscn"
const VELVET_PATH: NodePath = ^"Tutorial/TutorialDemon"
const QUESTIONS_CUE: String = "velvet"
const MAN_FROM_HER: float = -150.0
const ABOVE_THE_FLOOR: float = 1.0
const SETTLE_FRAMES: int = 30
const MOST_FRAMES: int = 900
const HALF_TAP_FRAMES: int = 3


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var size: float = float(args[1])
	await process_frame
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.set_text_size(size)
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.reset()
	progress.opening_due = false
	progress.mark_event(Lesson.PASSED_EVENT)
	var level: Level = (load(SCENE_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	await physics_frame
	level.get_node(^"Dogs").process_mode = Node.PROCESS_MODE_DISABLED
	var velvet: TutorialDemon = level.get_node(VELVET_PATH) as TutorialDemon
	velvet.first_cue = QUESTIONS_CUE
	var floor_y: float = (level.get_node(^"Tutorial/WakePoint") as Node2D).global_position.y
	level.player.global_position = Vector2(velvet.global_position.x + MAN_FROM_HER, floor_y - ABOVE_THE_FLOOR)
	level.player.velocity = Vector2.ZERO
	var camera: GameCamera = level.get_node(^"GameCamera") as GameCamera
	var framing: TalkFraming = camera.get_node(^"TalkFraming") as TalkFraming
	var frames: int = 0
	while _balloon_of(velvet) == null and frames < MOST_FRAMES:
		await physics_frame
		frames += 1
	var balloon: DialogueBalloon = _balloon_of(velvet)
	if balloon == null:
		print("no talk after %d frames: man at %s" % [frames, level.player.global_position])
		quit(1)
		return
	var tag: String = "%d" % roundi(size * 100.0)
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	if args.size() > 2:
		wheel.unpointed_plate_darkness = float(args[2])
	await wait_frames(ceili(framing.enter_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	_shoot(out_dir, "velvet_%s_line" % tag, level, velvet, camera, framing, balloon)
	frames = 0
	while is_instance_valid(balloon) and not balloon.is_at_a_choice() and frames < MOST_FRAMES:
		await _tap(balloon.next_action)
		frames += HALF_TAP_FRAMES * 2
	frames = 0
	while is_instance_valid(balloon) and not balloon.is_mans_turn() and frames < MOST_FRAMES:
		await physics_frame
		frames += 1
	if not is_instance_valid(balloon) or not balloon.is_mans_turn():
		print("no answers after %d frames" % frames)
		quit(1)
		return
	await wait_frames(ceili(framing.lean_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	_shoot(out_dir, "velvet_%s_answers" % tag, level, velvet, camera, framing, balloon)
	for line: String in await AnswerContrast.of_answers(self, wheel):
		print("velvet_%s_answers, mist %.2f not pointed at: %s" % [tag, wheel.unpointed_plate_darkness, line])
	quit(0)


func _shoot(out_dir: String, shot: String, level: Level, velvet: TutorialDemon, camera: GameCamera,
		framing: TalkFraming, balloon: DialogueBalloon) -> void:
	var image: Image = root.get_texture().get_image()
	image.save_png("%s/%s.png" % [out_dir, shot])
	var to_window: float = float(image.get_size().y) / camera.get_viewport_rect().size.y
	var man: Rect2 = _on_screen(level.player.get_node(^"Sprite") as Node2D)
	var her: Rect2 = _on_screen(velvet.get_figure())
	var wheel: Rect2 = balloon.get_answers_rect()
	print(("%s: image %s (%.3f of the view); zoom %.3f; man y %.1f to %.1f, x %.1f to %.1f; her y %.1f to %.1f,"
			+ " x %.1f to %.1f; bars %.1f px; wheel y %.1f to %.1f, x %.1f to %.1f") % [shot, image.get_size(),
			to_window, camera.zoom.x, man.position.y, man.end.y, man.position.x, man.end.x, her.position.y,
			her.end.y, her.position.x, her.end.x, framing.get_bar_height(), wheel.position.y, wheel.end.y,
			wheel.position.x, wheel.end.x])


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
