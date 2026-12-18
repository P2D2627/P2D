class_name DebugOverlay
extends CanvasLayer

## Text in a corner of the screen that helps tune the game while playing, in pages.

## The pages, in the order Toggle Debug Overlay goes through them.
enum Page { HIDDEN, NUMBERS, LIGHTING }

const TOGGLE_ACTION: StringName = &"toggle_debug_overlay"
const DAMAGE_ACTION: StringName = &"debug_damage"
const GOD_MODE_ACTION: StringName = &"debug_god_mode"
const NOCLIP_ACTION: StringName = &"debug_noclip"
const CAMERA_NEXT_ACTION: StringName = &"debug_camera_next"
const CHECKPOINT_ACTION: StringName = &"debug_set_checkpoint"
## What the cheats' label says for each, and between the two when both are on.
const GOD_MODE_TEXT: String = "GOD MODE"
const NOCLIP_TEXT: String = "NOCLIP"
## What the same label says for a while after Debug Set Checkpoint (F11), and for how long.
const CHECKPOINT_TEXT: String = "CHECKPOINT SET"
const CHECKPOINT_TEXT_TIME: float = 1.5
const CHEAT_SEPARATOR: String = "   "
# TEMPORARY, debug only: Debug Accept Offer (F7), Debug Refuse Offer (F8) and Debug Reset Run.
const ACCEPT_OFFER_ACTION: StringName = &"debug_accept_offer"
const REFUSE_OFFER_ACTION: StringName = &"debug_refuse_offer"
const RESET_RUN_ACTION: StringName = &"debug_reset_run"
## Debug Phase 1, 2 and 3, in that order: the phase is the place in the list plus one.
const PHASE_ACTIONS: Array[StringName] = [&"debug_phase_1", &"debug_phase_2", &"debug_phase_3"]
const MS_PER_SECOND: float = 1000.0
const SECONDS_PER_MINUTE: int = 60
## The group of the node that gives the lighting page its text and takes its keys, the lighting rig.
const LIGHTING_GROUP: StringName = &"debug_lighting"
## Above each shown page: its name, then where F3 goes next.
const PAGE_TITLES: Dictionary[Page, String] = {
	Page.NUMBERS: "numbers   (F3: lighting and shaders)",
	Page.LIGHTING: "lighting and shaders   (F3: hide)",
}
## The lighting page's text in a level with no lighting rig.
const NO_LIGHTING_TEXT: String = "no lighting rig in this level"
## Frames between two looks for the lighting rig while the lighting page shows without one.
const LIGHTING_LOOKUP_FRAMES: int = 30

## The page last chosen with F3 in this session, and the scene of the level it was chosen in.
static var _chosen_page: Page = Page.HIDDEN
static var _chosen_in: String = ""
## Whether God Mode (F1) and Noclip (F2) are on.
static var god_mode: bool = false
static var noclip: bool = false
## The way of framing the man last chosen with F10 in this session, by name.
static var camera_mode: String = ""

## On, the overlay starts on the numbers page; off, hidden.
@export var start_visible: bool = true
## SP a press of Debug Damage takes from the player, as a hit would.
@export_range(0.0, 100.0, 1.0, "suffix:SP") var debug_damage: float = 10.0
## The player whose state, velocity, SP and jumps the text shows.
@export var player: Player
## The camera whose zone, look ahead and look down the text shows.
@export var camera: GameCamera
## How fast the man flies in noclip (F2), in px/s.
@export_range(100.0, 4000.0, 10.0, "suffix:px/s") var noclip_speed: float = (
		Player.DEFAULT_NOCLIP_SPEED)

## The last jump, as text, kept until the next one.
var _last_jump: String = ""
## The y the last jump took off from, and the smallest y it has reached since, in px.
var _take_off_y: float = 0.0
var _peak_y: float = 0.0
var _page: Page = Page.HIDDEN
## The node in Lighting Group, kept once found; null until then.
var _lighting: Node = null
## Frames left before the next look for the lighting rig; 0 looks at the next need.
var _frames_to_lookup: int = 0

@onready var _page_label: Label = %PageLabel
@onready var _label: Label = %Label
## The cheats' label, empty while both are off.
@onready var _cheat_label: Label = %CheatLabel
@onready var _offers: GameOffers = get_node_or_null(^"/root/Offers") as GameOffers
@onready var _moral: GameMoral = get_node_or_null(^"/root/Moral") as GameMoral
@onready var _progress: GameProgress = get_node_or_null(^"/root/GameState") as GameProgress
@onready var _run_stats: GameRunStats = get_node_or_null(^"/root/RunStats") as GameRunStats
## The level's ActivityTracker, which its camera has; without one, there is no activity line.
@onready var _activity: ActivityTracker = get_tree().get_first_node_in_group(
		ActivityTracker.TRACKER_GROUP) as ActivityTracker


func _ready() -> void:
	if not _is_debug_build():
		queue_free()
		return
	var level_scene: String = _level_scene()
	if not level_scene.is_empty() and level_scene == _chosen_in:
		show_page(_chosen_page)
	else:
		show_page(Page.NUMBERS if start_visible else Page.HIDDEN)
	# _physics_process only follows a jump up, so it starts off.
	set_physics_process(false)
	if is_instance_valid(player):
		player.jumped.connect(_on_jumped)
		player.wall_jumped.connect(_on_wall_jumped)
	_give_the_cheats()
	if not camera_mode.is_empty() and is_instance_valid(camera):
		# Deferred: the camera takes in its brains in its own _ready, which may come after this one.
		_give_the_camera_mode.call_deferred()


## On the lighting page, the lighting rig gets each key first, F3 alone excepted.
func _shortcut_input(event: InputEvent) -> void:
	if (_page == Page.LIGHTING and not event.is_action(TOGGLE_ACTION, true)
			and _lighting_takes(event)):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE_ACTION):
		show_page(((_page + 1) % Page.size()) as Page)
		_chosen_page = _page
		_chosen_in = _level_scene()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(DAMAGE_ACTION):
		_hurt_player()
		get_viewport().set_input_as_handled()
	elif _is_pressed(event, GOD_MODE_ACTION):
		god_mode = not god_mode
		_give_the_cheats()
		get_viewport().set_input_as_handled()
	elif _is_pressed(event, NOCLIP_ACTION):
		noclip = not noclip
		_give_the_cheats()
		get_viewport().set_input_as_handled()
	elif _is_pressed(event, CAMERA_NEXT_ACTION) and is_instance_valid(camera):
		camera.cycle_framing()
		camera_mode = camera.get_framing_name()
		get_viewport().set_input_as_handled()
	elif _is_pressed(event, CHECKPOINT_ACTION):
		_set_checkpoint()
		get_viewport().set_input_as_handled()
	elif _is_pressed(event, ACCEPT_OFFER_ACTION):
		_answer_offer(true)
		get_viewport().set_input_as_handled()
	elif _is_pressed(event, REFUSE_OFFER_ACTION):
		_answer_offer(false)
		get_viewport().set_input_as_handled()
	elif _is_pressed(event, RESET_RUN_ACTION) and _progress != null:
		_progress.reset()
		Level.forget_debug_checkpoint()
		if _offers != null:
			_offers.clear()
		get_viewport().set_input_as_handled()
	elif _page == Page.NUMBERS and _jump_to_phase(event):
		get_viewport().set_input_as_handled()


## Rewrites the text on every frame while it shows, with new strings each time.
func _process(_delta: float) -> void:
	if _page == Page.LIGHTING:
		_frames_to_lookup = maxi(_frames_to_lookup - 1, 0)
		_label.text = _lighting_text()
		return
	var text: String = _performance_section()
	if is_instance_valid(player):
		text += "\n" + _player_section()
	if is_instance_valid(player) and is_instance_valid(player.soul_points):
		text += "\n" + _soul_points_section()
	if is_instance_valid(camera):
		text += "\n" + _camera_section()
	if is_instance_valid(_activity):
		text += "\n" + _activity_section()
	if is_instance_valid(player) and not _last_jump.is_empty():
		text += "\n" + _jump_section()
	if is_instance_valid(player) and _offers != null and _moral != null:
		text += "\n" + _offers_section()
	if is_instance_valid(player) and _run_stats != null:
		text += "\n" + _run_section()
	_label.text = text


## Follows the last jump up, one physics frame at a time, and stops once it no longer rises.
func _physics_process(_delta: float) -> void:
	if not is_instance_valid(player):
		set_physics_process(false)
		return
	_peak_y = minf(_peak_y, player.global_position.y)
	if player.velocity.y >= 0.0:
		set_physics_process(false)


## Shows page, with its title.
func show_page(page: Page) -> void:
	_page = page
	var shown: bool = page != Page.HIDDEN
	visible = shown
	set_process(shown)
	_page_label.text = PAGE_TITLES.get(page, "")
	_frames_to_lookup = 0


func get_page() -> Page:
	return _page


## Takes Debug Damage SP from the player, as a hit would, unless the game is paused.
func _hurt_player() -> void:
	if get_tree().paused or not is_instance_valid(player) or not is_instance_valid(player.soul_points):
		return
	player.soul_points.take_damage(debug_damage)


## He comes back where he is now, in the level that runs, until he reaches a save point.
func _set_checkpoint() -> void:
	var level: Level = get_tree().get_first_node_in_group(Level.GROUP) as Level
	if level == null or not level.set_debug_checkpoint():
		return
	_cheat_label.text = CHECKPOINT_TEXT
	get_tree().create_timer(CHECKPOINT_TEXT_TIME).timeout.connect(_give_the_cheats)


## Gives God Mode and Noclip as they are to the man, with Noclip Speed.
func _give_the_cheats() -> void:
	var names: PackedStringArray = []
	if is_instance_valid(player):
		player.god_mode = god_mode
		player.noclip_speed = noclip_speed
		player.noclip = noclip
		if god_mode:
			names.append(GOD_MODE_TEXT)
		if noclip:
			names.append(NOCLIP_TEXT)
	_cheat_label.text = CHEAT_SEPARATOR.join(names)


## Whether the game runs as a debug build, where the overlay works.
func _is_debug_build() -> bool:
	return OS.is_debug_build()


## Accepts or refuses the offer the debug keys answer, unless the game is paused.
func _answer_offer(accept: bool) -> void:
	var offer: OfferData = _offer_to_answer()
	if get_tree().paused or offer == null:
		return
	if accept:
		_offers.accept(offer.id)
	else:
		_offers.refuse(offer.id)


## The last offer made, or else the first in the catalog not yet accepted.
func _offer_to_answer() -> OfferData:
	if _offers == null:
		return null
	if _offers.last_presented != null:
		return _offers.last_presented
	for offer: OfferData in GameOffers.get_catalog().offers:
		if offer != null and not _moral.has_taken(offer.id):
			return offer
	return null


## The phase a Debug Phase key pressed in event asks for; 0 for any other event.
func _phase_of(event: InputEvent) -> int:
	for index: int in PHASE_ACTIONS.size():
		if _is_pressed(event, PHASE_ACTIONS[index]):
			return index + 1
	return 0


## The level that runs starts over at the phase a Debug Phase key in event asks for.
func _jump_to_phase(event: InputEvent) -> bool:
	var phase: int = _phase_of(event)
	if phase == 0 or _is_a_control(event):
		return false
	var level: Level = get_tree().get_first_node_in_group(Level.GROUP) as Level
	return level != null and level.jump_to_phase(phase)


## Whether event is also one of the actions the controls screen gives the player.
func _is_a_control(event: InputEvent) -> bool:
	for action: StringName in InputProfiles.ACTIONS:
		if event.is_action(action):
			return true
	return false


## Whether event presses action, and false, with no error, while the Input Map lacks it.
func _is_pressed(event: InputEvent, action: StringName) -> bool:
	return InputMap.has_action(action) and event.is_action_pressed(action)


## The lighting rig's text, or that the level has none.
func _lighting_text() -> String:
	var lighting: Node = _lighting_node()
	return lighting.call(&"get_debug_text") as String if lighting != null else NO_LIGHTING_TEXT


## Whether the lighting rig changed a setting with the key in event; false with no rig.
func _lighting_takes(event: InputEvent) -> bool:
	var lighting: Node = _lighting_node()
	return lighting != null and lighting.call(&"handle_debug_key", event) == true


## The node in Lighting Group.
func _lighting_node() -> Node:
	if is_instance_valid(_lighting):
		return _lighting
	if _frames_to_lookup > 0:
		return null
	_lighting = get_tree().get_first_node_in_group(LIGHTING_GROUP)
	_frames_to_lookup = LIGHTING_LOOKUP_FRAMES
	return _lighting


## The scene of the level the overlay is in, which owns it; empty outside a level's scene.
func _level_scene() -> String:
	return owner.scene_file_path if owner != null else ""


## Frames per second, and the slowest process step and slowest physics step.
func _performance_section() -> String:
	return "%d FPS   worst process %.2f ms   worst physics %.2f ms" % [
			roundi(Engine.get_frames_per_second()),
			_monitor_ms(Performance.TIME_PROCESS),
			_monitor_ms(Performance.TIME_PHYSICS_PROCESS)]


## How many of the ActivityTracker's members are awake.
func _activity_section() -> String:
	return "activity: %d of %d awake" % [_activity.get_awake_count(), _activity.get_member_count()]


## The player's state, by its name in Player.State, and its velocity in px/s.
func _player_section() -> String:
	return "state %s   velocity (%+.0f, %+.0f) px/s" % [
			Player.State.find_key(player.get_state()), player.velocity.x, player.velocity.y]


## The man's SP out of Max SP, with a tenth so regeneration shows, the speed regeneration gives.
func _soul_points_section() -> String:
	var soul_points: SoulPoints = player.soul_points
	var status: String = ""
	if soul_points.is_depleted():
		status = "   run out"
	elif soul_points.is_low():
		status = "   low"
	return "SP %.1f / %.0f   regen %.1f SP/s%s" % [soul_points.get_sp(),
			soul_points.get_max_sp(), soul_points.get_regen_rate(), status]


## Gives the camera the way of framing the man last chosen with F10, as the overlay gets ready.
func _give_the_camera_mode() -> void:
	if is_instance_valid(camera):
		camera.use_framing(camera_mode, true)


## The way the camera frames the man, on a line of its own; then the camera zone he is in, or none.
func _camera_section() -> String:
	return "camera mode %s   (F10: next)\ncamera zone %s   look ahead %+.0f px   look down %+.0f px" % [
			camera.get_framing_name(), camera.get_zone_name(), camera.get_look_ahead(),
			camera.get_look_down()]


## The last jump and its peak, in px above where it took off.
func _jump_section() -> String:
	return "%s   peak %.0f px" % [_last_jump, _take_off_y - _peak_y]


## The offer the debug keys answer and whether it was accepted, the moral stage and the points.
func _offers_section() -> String:
	var offer: OfferData = _offer_to_answer()
	var answered: String = "every offer accepted"
	if offer != null:
		answered = "offer %s (%s)   refused %d" % [offer.id,
				"accepted" if _moral.has_taken(offer.id) else "open", _moral.get_refusal_count(offer.id)]
	var crucifix: String = ""
	if _progress != null:
		crucifix = "   crucifix %s" % ("held" if _progress.has_crucifix else "lost")
	return "%s   moral stage %d%s" % [answered, _moral.stage(), crucifix]


## The run's hidden numbers, which the player never sees: the phase he is in, his deaths there.
func _run_section() -> String:
	var pacer: DeathOfferPacer = _run_stats.get_death_offer_pacer()
	var offer: String = "open"
	if pacer.is_closed():
		offer = "closed"
	elif pacer.has_pending():
		var zones: PackedStringArray = []
		for zone: StringName in pacer.get_pending_zones():
			zones.append(String(zone))
		offer = "waits at %s" % ", ".join(zones)
	var last_zone: StringName = _run_stats.last_zone()
	var seconds: int = floori(_run_stats.phase_seconds())
	@warning_ignore("integer_division")
	return ("run phase %d   deaths %d phase, %d level, %d run   last death %s   time %d:%02d   "
			+ "death offer %.1f / %.1f %s") % [_run_stats.get_phase(), _run_stats.deaths_in_phase(),
			_run_stats.deaths_in_level(), _run_stats.total_deaths(),
			last_zone if not last_zone.is_empty() else &"none",
			seconds / SECONDS_PER_MINUTE, seconds % SECONDS_PER_MINUTE, pacer.get_pressure(),
			pacer.get_threshold(), offer]


## One of the engine's time monitors, in ms instead of seconds.
func _monitor_ms(monitor: Performance.Monitor) -> float:
	return Performance.get_monitor(monitor) * MS_PER_SECOND


func _on_jumped(late_frames: int, buffered_frames: int) -> void:
	_remember_jump("the floor", late_frames, buffered_frames)


func _on_wall_jumped(late_frames: int, buffered_frames: int) -> void:
	_remember_jump("a wall", late_frames, buffered_frames)


## Keeps what the jump was for the text and starts following it up from where it took off.
func _remember_jump(jumped_off: String, late_frames: int, buffered_frames: int) -> void:
	var tolerances: PackedStringArray = []
	if late_frames > 0:
		tolerances.append("coyote %d/%d frames late"
				% [late_frames, player.stats.get_coyote_frames()])
	if buffered_frames > 0:
		tolerances.append("buffer %d/%d frames early"
				% [buffered_frames, player.stats.get_jump_buffer_frames()])
	if tolerances.is_empty():
		tolerances.append("on time")
	_last_jump = "jump off %s   %s" % [jumped_off, "   ".join(tolerances)]
	_take_off_y = player.global_position.y
	_peak_y = _take_off_y
	set_physics_process(true)
