extends "res://tests/support/route_test.gd"

const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")


class Cost:
	var frame: float = 0.0
	var worst_frame: float = 0.0
	var gpu: float = 0.0


const SCENE_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const VELVET_MET: StringName = &"velvet_met"
const DUST_NAME: String = "ContactDust"
const RIG_NAME: String = "LightingRig"
const OFF_ARG: String = "--dust=off"
const STRESS_ARG: String = "--stress"
const SETUP_FRAMES: int = 120
const MEASURED_FRAMES: int = 600
const CAMERA_FRAMES: int = 120
const JUMP_EVERY: int = 50
const SCREEN_HALF := Vector2(960.0, 540.0)
const AHEAD_OF_PACK: float = 700.0
const ABOVE_FLOOR: float = 40.0
const SEED: int = 259
const EVENTS: Array[StringName] = [&"jumps", &"landings", &"dog warnings", &"dog landings", &"repels"]

var _events: Dictionary[StringName, int] = {}
var _stress: bool = false
var _pack: Array[Demon] = []


func _initialize() -> void:
	await process_frame
	(root.get_node(^"GameState") as GameProgress).mark_event(VELVET_MET)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")),
			int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await process_frame
	_stress = OS.get_cmdline_user_args().has(STRESS_ARG)
	quit(0 if await _run(not OS.get_cmdline_user_args().has(OFF_ARG)) else 1)


func _run(dust_on: bool) -> bool:
	seed(SEED)
	_level = (load(SCENE_PATH) as PackedScene).instantiate()
	_see_the_cutscenes(_level)
	root.add_child(_level)
	if not await _rig_ready():
		printerr("The lighting rig never set up.")
		return false
	var dust: Node = _level.find_child(DUST_NAME, true, false)
	if dust == null:
		printerr("The lit level 1 has no %s." % DUST_NAME)
		return false
	if not dust_on:
		dust.queue_free()
	_player = _level.get_node("Player") as Player
	_stand_in = put_a_stand_in(_player)
	_stand_in.hold_jump = true
	_player.god_mode = true
	var dogs: Array[Demon] = _dogs()
	_count_events(dogs)
	var pack: Array[Demon] = _densest_pack(dogs)
	_pack = pack
	var spot: Vector2 = pack[0].global_position + Vector2(AHEAD_OF_PACK, -ABOVE_FLOOR)
	if not await _stand_at(spot):
		printerr("The man never stood at %s." % spot)
		return false
	var on_screen: int = dogs.filter(func(dog: Demon) -> bool:
			return is_instance_valid(dog) and dog.is_on_screen()).size()
	_events.clear()
	var cost: Cost = await _measure()
	print("Contact dust %s%s, %d dogs in the level, %d in the densest screen, %d on the screen as the man stood at %s, %s at the end: whole frame %5.0f us on average, %5.0f us on the worst; GPU %s; %s"
			% ["on" if dust_on else "off", ", the pack smoking and warning" if _stress else "",
			dogs.size(), pack.size(), on_screen, spot.round(),
			_player.global_position.round(), cost.frame, cost.worst_frame, _gpu_text(cost),
			_events_text()])
	_level.queue_free()
	await process_frame
	return true


func _densest_pack(dogs: Array[Demon]) -> Array[Demon]:
	var best: Array[Demon] = []
	for center: Demon in dogs:
		var near: Array[Demon] = dogs.filter(func(dog: Demon) -> bool:
				var offset: Vector2 = (dog.global_position - center.global_position).abs()
				return offset.x <= SCREEN_HALF.x and offset.y <= SCREEN_HALF.y)
		if near.size() > best.size():
			near.erase(center)
			near.push_front(center)
			best = near
	return best


func _rig_ready() -> bool:
	for _frame: int in SETUP_FRAMES:
		await process_frame
		var rig: LightingRig = _level.find_child(RIG_NAME, true, false) as LightingRig
		if rig != null and rig.is_ready():
			return true
	return false


func _dogs() -> Array[Demon]:
	var dogs: Array[Demon] = []
	for node: Node in _level.find_children("*", "CharacterBody2D", true, false):
		if node is Demon:
			dogs.append(node as Demon)
	return dogs


func _count_events(dogs: Array[Demon]) -> void:
	_player.jumped.connect(_count.bind(EVENTS[0]).unbind(2))
	_player.wall_jumped.connect(_count.bind(EVENTS[0]).unbind(2))
	(_player.get_node(^"PlayerSounds") as PlayerSounds).land_played.connect(_count.bind(EVENTS[1]).unbind(1))
	for dog: Demon in dogs:
		dog.warning_started.connect(_count.bind(EVENTS[2]).unbind(1))
		dog.landed.connect(_count.bind(EVENTS[3]))
		dog.repelled.connect(_count.bind(EVENTS[4]))


func _count(event: StringName) -> void:
	_events[event] = _events.get(event, 0) + 1


func _events_text() -> String:
	var parts: PackedStringArray = []
	for event: StringName in EVENTS:
		parts.append("%d %s" % [_events.get(event, 0), event])
	return ", ".join(parts)


func _gpu_text(cost: Cost) -> String:
	if DisplayServer.get_name() == "headless":
		return "not measured without a window"
	return "%.3f ms" % cost.gpu


func _stand_at(spot: Vector2) -> bool:
	_player.global_position = spot - Vector2(0.0, ABOVE_FLOOR)
	_player.velocity = Vector2.ZERO
	var landed: bool = await wait_until_on_floor(_player)
	await wait_frames(CAMERA_FRAMES)
	return landed


func _measure() -> Cost:
	var cost: Cost = Cost.new()
	var viewport: RID = root.get_viewport_rid()
	if _stress:
		for dog: Demon in _pack:
			dog.state_changed.emit(Demon.State.CHASE, Demon.State.REPELLED)
	await physics_frame
	var frame_start: int = Time.get_ticks_usec()
	for frame_index: int in MEASURED_FRAMES:
		if frame_index % JUMP_EVERY == 0:
			_stand_in.press_jump()
			if _stress:
				for dog: Demon in _pack:
					dog.warning_started.emit(dog.stats.attacks[0])
		await physics_frame
		var now: int = Time.get_ticks_usec()
		var frame: float = now - frame_start
		frame_start = now
		cost.frame += frame / MEASURED_FRAMES
		cost.worst_frame = maxf(cost.worst_frame, frame)
		cost.gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport) / MEASURED_FRAMES
	return cost
