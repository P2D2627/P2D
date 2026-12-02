class_name CrucifixLesson
extends Area2D

## The crucifix's lesson, in a level's tutorial: a dog blocks the way, and the man learns to raise the
## crucifix at it. Until then the dog is held back, so it does not notice him, and the crucifix stays
## down from the level's start, its Hint kept out of the band (TutorialHints), so nothing teaches it
## before, and a press of it is refused aloud, so the key says it is not his yet; in his lines it is
## kept down silently, with no refusal. No dog comes before this one. The area sits where the
## crucifix reaches the dog: coming into it, he stops, held, and talks to himself, Blocking Cue, in
## the talk bars, with the crucifix down.
## Then the crucifix is free and he is still held, in the bars, and the band shows only the crucifix's
## Hint for as long as it takes; a key held through his lines raises nothing until it is pressed again
## (Crucifix.block()). One press throws the dog off; Cleared Delay later he talks again, Cleared Cue,
## the crucifix down once more, and then the bars go, he walks on, the dog is its own again, and
## GameState keeps Event, so it plays once a run; finished tells Main to save it. The band is the
## tutorial's: TutorialHints follows stage_changed. Nothing plays, and the crucifix is free, with
## Event kept, with no crucifix or with no dog. The dog gone, or the crucifix lost, before the dog is
## thrown ends it there, with Event not kept: the crucifix is free, he walks on, and the dog, if any,
## is its own again.

## The lesson went on to stage, for the tutorial's band.
signal stage_changed(stage: Stage)
## Event is kept: for Main, to save the game.
signal finished

enum Stage {
	## Waiting for the man to come into its area.
	READY,
	## His lines on the dog in his way.
	BLOCKED,
	## The band shows the crucifix's key, and the game waits for the dog to be thrown.
	WAITING,
	## The dog was thrown: a beat, and his last lines.
	CLEARED,
	## Over, or never to play.
	DONE,
}

const Solo = preload("res://scenes/levels/solo_talk/solo_talk.gd")

## The group Main looks in for the lessons of the level it adds.
const GROUP: StringName = &"crucifix_lessons"
## The GameState event that keeps the lesson done for the rest of the run.
const EVENT: StringName = &"crucifix_lesson"
## The tutorial save point's event: with it, the man starts after the lesson's area, so the lesson
## counts as done even with no mark of its own, as in a game saved before it had one, or after a debug
## jump to a later phase, which marks the save points' events.
const PASSED_EVENT: StringName = &"tutorial_done"
## Name of what it holds: the man's movement, his crucifix and the dog.
const SOURCE: StringName = &"crucifix_lesson"

## The man it holds.
@export var player: Player
## The man's crucifix.
@export var crucifix: Crucifix
## The dog in his way, kept from noticing him until the lesson is over.
@export var demon: Demon
## The tutorial's hint of the crucifix, the only one the band shows while it waits.
@export var hint: Node2D
@export var dialogue_resource: DialogueResource
## The balloon his lines show in.
@export var balloon_scene: PackedScene
## His lines on the dog in his way.
@export var blocking_cue: String = "dog_blocking"
## His lines once the dog is gone.
@export var cleared_cue: String = "dog_cleared"
## Advances his lines, and skips the typing of one.
@export var next_action: StringName = &"jump"
## From the throw to his last lines, so the dog's flight is seen first: a guess, to check in a
## playtest.
@export_range(0.0, 5.0, 0.1, "suffix:s") var cleared_delay: float = 1.0

var _stage: Stage = Stage.READY
## His talk to himself, which holds him from his first line to his last.
var _solo: Solo

@onready var _progress: GameProgress = get_node(^"/root/GameState") as GameProgress


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	assert(player != null, "CrucifixLesson: assign the man to Player.")
	assert(crucifix != null, "CrucifixLesson: assign the man's Crucifix to Crucifix.")
	assert(hint != null, "CrucifixLesson: assign the crucifix's hint in the Tutorial to Hint.")
	assert(dialogue_resource != null, "CrucifixLesson: assign a .dialogue file to Dialogue Resource.")
	assert(balloon_scene != null, "CrucifixLesson: assign the balloon's scene to Balloon Scene.")
	_solo = Solo.new(self, player, crucifix, SOURCE)
	# With no dog, as when a test takes it out, there is nothing in his way to teach with.
	if (_progress.has_event(EVENT) or _progress.has_event(PASSED_EVENT) or not _progress.has_crucifix
			or demon == null):
		_set_stage(Stage.DONE)
		return
	_solo.block_crucifix(true)
	demon.keep_from_noticing(SOURCE)
	demon.repelled.connect(_on_demon_repelled)
	demon.tree_exiting.connect(_on_teaching_gone)
	crucifix.lost.connect(_on_teaching_gone)
	body_entered.connect(_on_body_entered)


func get_stage() -> Stage:
	return _stage


## His lines are his alone: the camera's talk framing leaves them be, with no shot; the bars are his
## SoloTalk's, in from his first line to his last, through the wait.
func frames_its_own_talks() -> bool:
	return true


## Off once it leaves Ready: only the man's way in counts. Done, the crucifix is free and the dog its
## own again.
func _set_stage(stage: Stage) -> void:
	_stage = stage
	if stage != Stage.READY:
		set_deferred(&"monitoring", false)
	if stage == Stage.DONE:
		_solo.block_crucifix(false)
		if is_instance_valid(demon):
			demon.let_notice(SOURCE)
	stage_changed.emit(stage)


## Whether the dog is still there to throw, and the crucifix to throw it with.
func _can_teach() -> bool:
	return (is_instance_valid(demon) and demon.is_inside_tree() and not demon.is_queued_for_deletion()
			and is_instance_valid(crucifix) and _progress.has_crucifix)


## Holds him and says his lines, then waits for the crucifix.
func _block() -> void:
	_set_stage(Stage.BLOCKED)
	_solo.hold()
	if not await _solo.talk(balloon_scene, dialogue_resource, blocking_cue, next_action):
		return
	if not _can_teach():
		_stop()
		return
	_solo.block_crucifix(false)
	_set_stage(Stage.WAITING)


## The dog is off: a beat, his last lines, and he walks on.
func _clear() -> void:
	_set_stage(Stage.CLEARED)
	await get_tree().create_timer(cleared_delay, false, true).timeout
	if not is_inside_tree():
		return
	_solo.block_crucifix(true, true)
	if not await _solo.talk(balloon_scene, dialogue_resource, cleared_cue, next_action):
		return
	if not await _solo.let_go():
		return
	_end()


## Kept done for the run, and saved.
func _end() -> void:
	_progress.mark_event(EVENT)
	_set_stage(Stage.DONE)
	finished.emit()


## Nothing left to teach with: over, with Event not kept, and he walks on.
func _stop() -> void:
	_set_stage(Stage.DONE)
	_solo.let_go()


## The dog or the crucifix going while the lesson waits ends it. Going with the level, it is gone
## first, and nothing follows.
func _on_teaching_gone() -> void:
	if is_inside_tree() and _stage == Stage.WAITING:
		_stop()


func _on_body_entered(body: Node2D) -> void:
	if body != player or _stage != Stage.READY:
		return
	if not _can_teach():
		_set_stage(Stage.DONE)
		return
	_block()


## Thrown while it waits, it clears. Before, the crucifix is down and can't throw it.
func _on_demon_repelled() -> void:
	if _stage == Stage.WAITING:
		_clear()
