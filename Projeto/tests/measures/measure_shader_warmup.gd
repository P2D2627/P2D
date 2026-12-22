extends "res://tests/support/player_test.gd"

const MAIN_PATH: String = "res://main.tscn"
const LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const ROUTE_PATH: String = "res://tests/support/level1_route.json"
const SHADER_DIRS: PackedStringArray = ["res://scenes/others/shaders", "res://scenes/others/camera",
		"res://scenes/others/ambience", "res://scenes/levels/prototypes/lighting"]
const VELVET_MET: StringName = &"velvet_met"
const LESSON_DONE: StringName = &"crucifix_lesson"
const SHOWN_WAIT_FRAMES: int = 600
const START_FRAMES: int = 90
const SPOT_SPACING: float = 600.0
const SPOT_FRAMES: int = 45
const MISSED_MS: float = 16.7
const STALL_MS: float = 33.3
const BLACK_ALPHA: float = 0.999
const LISTED_STALLS: int = 30
const CACHE_DIR: String = "user://shader_cache"
const CANVAS_SHADER: String = "CanvasShaderGLES3"
const SPEC_KINDS: PackedStringArray = ["ninepatch", "primitive", "attributes", "instancing"]
const MS_PER_SECOND: float = 1000.0
const HUD_TAG: String = "hud"
const HUD_HIT: float = 10.0
const GRAB_TAG: String = "grab"
const MistPlateScript = preload("res://scenes/others/mist_plate/mist_plate.gd")

var _tag: String = "start"
var _fade: ColorRect
var _shown_alpha: float = 0.0
var _last_post_draw: int = 0
var _process_start: int = 0
var _draw_start: int = 0
var _process_delta_ms: float = 0.0
var _physics_steps: int = 0
var _physics_at_process: int = 0
var _frames: Array[Array] = []
var _nonced: Array[Shader] = []
var _programs: Dictionary[String, PackedStringArray] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var nonce: String = OS.get_environment("PROBE_NONCE")
	_add_nonce(nonce)
	await process_frame
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.mark_event(VELVET_MET)
	progress.mark_event(LESSON_DONE)
	var main: Node = (load(MAIN_PATH) as PackedScene).instantiate()
	main.set(&"warm_shaders", OS.get_environment("PROBE_WARMUP") != "0")
	root.add_child(main)
	await _rendered(10)
	print(RenderingServer.get_video_adapter_name(), " | window ", DisplayServer.window_get_size(),
			" | nonce '", nonce, "' | warm-up ", main.get(&"warm_shaders"),
			" | max physics steps per frame ", Engine.max_physics_steps_per_frame)
	_physics_at_process = Engine.get_physics_frames()
	RenderingServer.frame_post_draw.connect(_on_post_draw)
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	process_frame.connect(_on_process_frame)
	_programs = _read_programs()
	_fade = main.get_node(^"%Fade") as ColorRect
	_shown_alpha = _fade.color.a
	_last_post_draw = Time.get_ticks_usec()
	main.get_node(^"%MainMenu").hide()
	var level: PackedScene = load(LEVEL_PATH) as PackedScene
	var entry_start: int = Time.get_ticks_usec()
	await main.call(&"_enter_level", level)
	var black_ms: float = (Time.get_ticks_usec() - entry_start) / 1000.0
	await main.call(&"_wake_the_level", main.get(&"menu_hold_time"))
	var entered_ms: float = (Time.get_ticks_usec() - entry_start) / 1000.0
	main.call(&"_come_in", main.get(&"menu_fade_time"))
	while main.get(&"_changing_phase"):
		await process_frame
	print("black with the level in after %.0f ms, awake after %.0f ms, faded in after %.0f ms" % [
			black_ms, entered_ms, (Time.get_ticks_usec() - entry_start) / 1000.0])
	await _rendered(START_FRAMES)
	var spots: Array[Vector2] = _spots()
	for pass_index: int in 2:
		for spot_index: int in spots.size():
			_tag = "pass %d spot %d" % [pass_index + 1, spot_index]
			var player: Player = _player_of(main)
			if player == null:
				await wait_frames(SPOT_FRAMES)
				continue
			player.global_position = spots[spot_index]
			player.velocity = Vector2.ZERO
			await wait_frames(SPOT_FRAMES)
	await _fire_the_soul_bar(main)
	await _fire_the_grab_prompt(main)
	RenderingServer.frame_post_draw.disconnect(_on_post_draw)
	RenderingServer.frame_pre_draw.disconnect(_on_pre_draw)
	process_frame.disconnect(_on_process_frame)
	var leftover: String = _new_programs()
	print("%d spots %d px apart or more, %d physics frames each" % [spots.size(), SPOT_SPACING, SPOT_FRAMES])
	_print_part("start", "start")
	_print_part("pass 1", "pass 1 ")
	_print_part("pass 2", "pass 2 ")
	_print_part("soul bar", HUD_TAG + " ")
	_print_part("grab", GRAB_TAG + " ")
	var listed: int = 0
	for index: int in _frames.size():
		var frame: Array = _frames[index]
		var after: Array = _frames[index + 1] if index + 1 < _frames.size() else frame
		var compiled: String = frame[5]
		if (frame[1] > STALL_MS or not compiled.is_empty()) and listed < LISTED_STALLS:
			print(("  %6.1f ms at %s, %s (before %.0f, process %.0f, draw %.0f; delta %.0f ms in %d"
					+ " physics steps, the next frame's %.0f ms in %d)%s") % [frame[1], frame[0],
					"behind black" if frame[6] else "ON SCREEN", frame[2], frame[3], frame[4], frame[7],
					frame[8], after[7], after[8], "" if compiled.is_empty() else "; compiled " + compiled])
			listed += 1
	print("compiled in no slow frame: ", leftover if not leftover.is_empty() else "none")
	quit(0)


func _on_process_frame() -> void:
	_process_start = Time.get_ticks_usec()
	_process_delta_ms = root.get_process_delta_time() * MS_PER_SECOND
	_physics_steps = Engine.get_physics_frames() - _physics_at_process
	_physics_at_process = Engine.get_physics_frames()


func _on_pre_draw() -> void:
	_draw_start = Time.get_ticks_usec()


func _on_post_draw() -> void:
	var now: int = Time.get_ticks_usec()
	var ms: float = (now - _last_post_draw) / 1000.0
	var compiled: String = (_new_programs() if ms > MISSED_MS or _tag.begins_with(HUD_TAG)
			or _tag.begins_with(GRAB_TAG) else "")
	_frames.append([_tag, ms, (_process_start - _last_post_draw) / 1000.0,
			(_draw_start - _process_start) / 1000.0, (now - _draw_start) / 1000.0, compiled,
			_shown_alpha >= BLACK_ALPHA, _process_delta_ms, _physics_steps])
	_shown_alpha = _fade.color.a
	_last_post_draw = Time.get_ticks_usec()


func _new_programs() -> String:
	var now: Dictionary[String, PackedStringArray] = _read_programs()
	var found: PackedStringArray = []
	for file: String in now:
		var before: PackedStringArray = _programs.get(file, PackedStringArray())
		for spec: String in now[file]:
			if not before.has(spec):
				found.append("%s %s" % [file, spec])
	_programs = now
	return ", ".join(found)


func _read_programs() -> Dictionary[String, PackedStringArray]:
	var programs: Dictionary[String, PackedStringArray] = {}
	for shader: String in DirAccess.get_directories_at(CACHE_DIR):
		for base: String in DirAccess.get_directories_at(CACHE_DIR.path_join(shader)):
			var dir: String = CACHE_DIR.path_join(shader).path_join(base)
			for file: String in DirAccess.get_files_at(dir):
				programs["%s/%s" % [shader.trim_suffix("ShaderGLES3"), file.left(8)]] = _specs_in(
						dir.path_join(file), shader == CANVAS_SHADER)
	return programs


func _specs_in(path: String, canvas: bool) -> PackedStringArray:
	var specs: PackedStringArray = []
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 12:
		return specs
	file.seek(8)
	var variants: int = file.get_32()
	for variant: int in variants:
		for _spec: int in file.get_32():
			var key: int = file.get_64()
			var size: int = file.get_32()
			if size > 0:
				file.seek(file.get_position() + 4 + size)
			specs.append(_spec_name(key) if canvas else "v%d #%x" % [variant, key])
	return specs


func _spec_name(key: int) -> String:
	var spec_name: String = "unlit" if key & 1 else "lit"
	for bit: int in SPEC_KINDS.size():
		if key & (4 << bit):
			spec_name += "+" + SPEC_KINDS[bit]
	return spec_name


func _fire_the_soul_bar(main: Node) -> void:
	var player: Player = _player_of(main)
	var hud: SoulHud = main.get_node(^"%LevelSlot").find_child("SoulHud", true, false) as SoulHud
	var crucifix: Crucifix = player.get_node_or_null(^"Crucifix") as Crucifix if player != null else null
	if hud == null or crucifix == null:
		print("soul bar: no player, crucifix or soul bar in the level")
		return
	_tag = "bar settling"
	var shown: bool = await wait_until(func() -> bool: return hud.get_opacity() >= 1.0, SHOWN_WAIT_FRAMES)
	print("soul bar: shown at %.2f when the crucifix first goes up%s"
			% [hud.get_opacity(), "" if shown else ", never in full after %d physics frames" % SHOWN_WAIT_FRAMES])
	_tag = HUD_TAG + " first raise"
	crucifix.raised.emit()
	await wait_frames(SPOT_FRAMES)
	_tag = HUD_TAG + " cross light"
	crucifix.cooldown_finished.emit()
	var light: CanvasItem = hud.get_node(^"%CrossLight") as CanvasItem
	print("soul bar: the cross's light %s on the crucifix's ready signal" % ("lit" if light.visible else "never lit"))
	await wait_frames(SPOT_FRAMES)
	_tag = HUD_TAG + " hit"
	player.soul_points.take_damage(HUD_HIT)
	await wait_frames(SPOT_FRAMES)


func _fire_the_grab_prompt(main: Node) -> void:
	var player: Player = _player_of(main)
	var prompt: GrabPrompt = player.get_node_or_null(^"GrabPrompt") as GrabPrompt if player != null else null
	if prompt == null:
		print("grab prompt: no player or prompt in the level")
		return
	var escape: GrabEscape = player.get_node(^"GrabEscape") as GrabEscape
	var plate: MistPlateScript = prompt.get_node_or_null(^"%Plate") as MistPlateScript
	var mist: ColorRect = plate.get_mist() if plate != null else null
	var mask: String = OS.get_environment("PROBE_MIST_LIGHT_MASK")
	if mist != null and not mask.is_empty():
		mist.light_mask = mask.to_int()
	_tag = GRAB_TAG + " shown"
	escape.grabbed.emit()
	await wait_frames(SPOT_FRAMES)
	print("grab prompt: %s, its mist on light mask %s" % ["shown" if prompt.is_visible_in_tree() else "never shown",
			str(mist.light_mask) if mist != null else "none (no mist)"])
	_tag = GRAB_TAG + " gone"
	escape.broke_free.emit()
	await wait_frames(SPOT_FRAMES)


func _rendered(frames: int) -> void:
	for _frame: int in frames:
		await RenderingServer.frame_post_draw


func _spots() -> Array[Vector2]:
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTE_PATH))
	var spots: Array[Vector2] = []
	for leg: Dictionary in route["legs"]:
		for step: Dictionary in leg["steps"]:
			var move: Dictionary = step["move"]
			var spot := Vector2(float(move["x"]), float(move["y"]) - 2.0)
			if spots.is_empty() or spots.back().distance_to(spot) >= SPOT_SPACING:
				spots.append(spot)
	return spots


func _player_of(main: Node) -> Player:
	var slot: Node = main.get_node(^"%LevelSlot")
	if slot.get_child_count() == 0:
		return null
	var level: Node = slot.get_child(0)
	var player: Player = level.get_node_or_null(^"Player") as Player
	if player != null and not player.has_meta(&"stand_in"):
		put_a_stand_in(player)
		player.set_meta(&"stand_in", true)
		var dogs: Node = level.get_node_or_null(^"Dogs")
		if dogs != null:
			dogs.process_mode = Node.PROCESS_MODE_DISABLED
	return player


func _print_part(title: String, prefix: String) -> void:
	var count: int = 0
	var worst: float = 0.0
	var missed: int = 0
	var stalls: int = 0
	var stalled_ms: float = 0.0
	var worst_on_screen: float = 0.0
	var hidden: int = 0
	var worst_frame: Array = []
	for frame: Array in _frames:
		if not String(frame[0]).begins_with(prefix):
			continue
		count += 1
		if frame[1] > worst:
			worst = frame[1]
			worst_frame = frame
		if not frame[6]:
			worst_on_screen = maxf(worst_on_screen, frame[1])
		missed += 1 if frame[1] > MISSED_MS else 0
		if frame[1] > STALL_MS:
			stalls += 1
			stalled_ms += frame[1]
			hidden += 1 if frame[6] else 0
	print(("%-7s %5d frames, worst %6.1f ms (on screen %6.1f), %3d over %.1f ms, %3d over %.1f ms"
			+ " (%.0f ms in them, %d behind black)") % [title, count, worst, worst_on_screen, missed,
			MISSED_MS, stalls, STALL_MS, stalled_ms, hidden])
	if not worst_frame.is_empty():
		print(("        its worst at %s: before %.1f, process %.1f, draw %.1f ms; delta %.0f ms in %d physics"
				+ " steps%s") % [worst_frame[0], worst_frame[2], worst_frame[3], worst_frame[4], worst_frame[7],
				worst_frame[8], "" if String(worst_frame[5]).is_empty() else "; compiled " + worst_frame[5]])


func _add_nonce(nonce: String) -> void:
	if nonce.is_empty():
		return
	for dir: String in SHADER_DIRS:
		for file: String in ResourceLoader.list_directory(dir):
			if file.ends_with(".gdshader"):
				var shader := load(dir.path_join(file)) as Shader
				shader.code = shader.code.replace("shader_type canvas_item;",
						"shader_type canvas_item;\nconst float PROBE_NONCE = %s;" % nonce)
				_nonced.append(shader)
