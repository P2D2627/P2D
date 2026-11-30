class_name LevelOpening
extends Node

## A level's opening, played once, at the start of a new game, and the level's name screen. The
## screen comes out of black in Fade Time, with the man standing still where he woke; then he talks
## to himself, from Opening Cue, alone: his balloon brings no bars and the camera stays on him. When
## his last line goes he can move, the opening is no longer due, and it says finished, so Main saves.
## While it plays he can't walk, jump or raise the crucifix.
## The name screen is for the lines to open: a talk that has this node among its game states can call
## ask_name(), which opens it once Next Action is up and waits for the answer, and read Name Given. A
## name goes to GameState; Done with nothing leaves Name Given false, for the lines to ask again.
## Velvet's first talk does so (lust.dialogue, velvet_first), with her balloon open behind it.
## A new game asks for the opening through GameState's Opening Due, which the save keeps: quitting
## before his last line and Continue play it again. A level played any other way, as with F6 or in the
## tests, starts with the man free; the name screen is there all the same.

## His lines are over and he can move. Main saves on it.
signal finished

enum Stage {
	## Not due: nothing plays.
	IDLE,
	## The screen comes out of black.
	FADING,
	## His balloon is open.
	TALKING,
	## Over: he can move.
	DONE,
}

const Entry = preload("res://scenes/screens/name_entry/name_entry.gd")

## The group Main looks in for the openings of the level it adds.
const GROUP: StringName = &"level_openings"
## Name of its change to the man's movement, and of what keeps his crucifix down.
const SOURCE: StringName = &"level_opening"

## The man it holds and names.
@export var player: Player
## The man's crucifix, kept down while it plays.
@export var crucifix: Crucifix
@export var dialogue_resource: DialogueResource
## The balloon the lines show in.
@export var balloon_scene: PackedScene
## His lines on waking.
@export var opening_cue: String = "opening"
## Advances the lines, and skips the typing of one; the name screen waits for it to be up.
@export var next_action: StringName = &"jump"
## How long the screen takes to come out of black.
@export_range(0.0, 5.0, 0.1, "suffix:s") var fade_time: float = 2.0

## For the lines: true when the last answer to ask_name() was a name, false when it was nothing.
var name_given: bool = false

var _stage: Stage = Stage.IDLE
## True from ask_name() until the answer.
var _asking_name: bool = false
## No walk and no jump while it plays.
var _modifier: MovementModifier = MovementModifier.new(0.0, 1.0, true)

@onready var _cover: ColorRect = %Cover
@onready var _name_entry: Entry = %NameEntry
@onready var _progress: GameProgress = get_node(^"/root/GameState") as GameProgress


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	assert(player != null, "LevelOpening: assign the man to Player.")
	assert(crucifix != null, "LevelOpening: assign the man's Crucifix to Crucifix.")
	assert(dialogue_resource != null, "LevelOpening: assign a .dialogue file to Dialogue Resource.")
	assert(balloon_scene != null, "LevelOpening: assign the balloon's scene to Balloon Scene.")
	set_process(false)
	_cover.hide()
	if _progress.opening_due:
		_begin()


## Opens the name screen once Next Action is up, so the key that ended the line does not type.
func _process(_delta: float) -> void:
	if not Input.is_action_pressed(next_action):
		set_process(false)
		_name_entry.open()


## True from the start of the fade until he can move.
func is_playing() -> bool:
	return _stage == Stage.FADING or _stage == Stage.TALKING


func get_stage() -> Stage:
	return _stage


## His lines are his alone: the camera's talk framing leaves them be, with no bars and no shot.
func frames_its_own_talks() -> bool:
	return true


## For the lines: opens the name screen, once Next Action is up, and waits for the answer. A name goes
## to GameState and makes Name Given true; Done with nothing makes it false. Asked again before the
## answer, it leaves the screen as it is and waits for the same answer.
func ask_name() -> void:
	if not _asking_name:
		_asking_name = true
		set_process(true)
	var typed_name: String = await _name_entry.chosen
	_asking_name = false
	name_given = not typed_name.is_empty()
	if name_given:
		_progress.player_name = typed_name


## True from ask_name() until the answer.
func is_asking_name() -> bool:
	return _asking_name


## Holds him and starts the fade. The cover is black at once, so the level never shows before it.
func _begin() -> void:
	_stage = Stage.FADING
	player.add_movement_modifier(SOURCE, _modifier)
	player.hold_still()
	crucifix.block(SOURCE)
	_cover.color.a = 1.0
	_cover.show()
	var tween: Tween = create_tween()
	tween.tween_property(_cover, ^"color:a", 0.0, fade_time)
	tween.tween_callback(_on_faded_in)


func _talk() -> void:
	_stage = Stage.TALKING
	var balloon: DialogueBalloon = balloon_scene.instantiate()
	balloon.next_action = next_action
	balloon.skip_action = next_action
	balloon.tree_exited.connect(_on_balloon_tree_exited)
	add_child(balloon)
	balloon.start(dialogue_resource, opening_cue)


## He moves again on the next physics frame, so the press of Next Action that ended his last line
## does not also make him jump. If the level goes in that frame, Godot drops the wait with this node
## and nothing after it runs (measured in 4.7.2), so only the man is checked.
func _end() -> void:
	await get_tree().physics_frame
	if not is_instance_valid(player):
		return
	player.remove_movement_modifier(SOURCE)
	player.let_go()
	if is_instance_valid(crucifix):
		crucifix.unblock(SOURCE)
	_progress.opening_due = false
	_stage = Stage.DONE
	finished.emit()


func _on_faded_in() -> void:
	_cover.hide()
	_talk()


## The balloon frees itself after the last line.
func _on_balloon_tree_exited() -> void:
	# The level going away takes the balloon with it: nothing follows then.
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_end()
