class_name SoloTalk
extends RefCounted

## The man talking to himself in a level's scripted moment, such as its opening or the crucifix's
## lesson. hold() stops him where he stands, with no walk, no jump and the crucifix down, silently,
## and brings the talk bars in; talk() opens his balloon on the host, the node that uses it, and
## returns once the balloon goes; let_go() takes the bars out and frees him on the next physics frame, so the press
## that ended his last line does not also make him jump. While he is held, block_crucifix(false) lets
## the crucifix go up, and he still can't move.
## The bars are held from hold() to let_go(), through the camera's TalkFraming, so they stay between
## his talks, as while the crucifix's lesson waits. The balloon tells the camera its talker is the
## host: a host whose frames_its_own_talks() answers true keeps the camera on him, with no shot, as
## a talk to himself should.

var _host: Node
var _player: Player
var _crucifix: Crucifix
## Name of its change to his movement, and of what keeps his crucifix down.
var _source: StringName
## No walk and no jump while he is held.
var _modifier: MovementModifier = MovementModifier.new(0.0, 1.0, true)


func _init(host: Node, player: Player, crucifix: Crucifix, source: StringName) -> void:
	_host = host
	_player = player
	_crucifix = crucifix
	_source = source


## Stops him where he stands, with no walk and no jump, keeps the crucifix down and brings the bars
## in: sliding, or with at_once all in at once, as under a black screen.
func hold(at_once: bool = false) -> void:
	_player.add_movement_modifier(_source, _modifier)
	_player.hold_still()
	block_crucifix(true, true)
	_host.get_tree().call_group(DialogueBalloon.TALK_WATCHERS, &"hold_bars", _source, at_once)


## Keeps the crucifix down, or lets it go up again, while he stays held. A press of Crucifix while it
## is kept down is not kept, so the key held since then raises nothing until it is pressed again;
## silent, as in his lines, it is not refused aloud either (Crucifix.block()). A crucifix already lost
## is left be.
func block_crucifix(blocked: bool, silent: bool = false) -> void:
	if not is_instance_valid(_crucifix):
		return
	if blocked:
		_crucifix.block(_source, silent)
	else:
		_crucifix.unblock(_source)


## Opens his balloon on the host, from cue, with next_action to go on and to skip the typing, and
## returns once the balloon frees itself after his last line. False when the host left the tree with
## it, as when the level goes: nothing should follow then.
func talk(balloon_scene: PackedScene, dialogue: DialogueResource, cue: String,
		next_action: StringName) -> bool:
	var balloon: DialogueBalloon = balloon_scene.instantiate()
	balloon.next_action = next_action
	balloon.skip_action = next_action
	_host.add_child(balloon)
	balloon.start(dialogue, cue)
	await balloon.tree_exited
	return is_instance_valid(_host) and _host.is_inside_tree() and not _host.is_queued_for_deletion()


## Takes the bars out and frees him on the next physics frame, crucifix and all. False when the man
## is gone by then, as when the level goes in that frame: nothing should follow then.
func let_go() -> bool:
	_host.get_tree().call_group(DialogueBalloon.TALK_WATCHERS, &"release_bars", _source)
	await _host.get_tree().physics_frame
	if not is_instance_valid(_player):
		return false
	_player.remove_movement_modifier(_source)
	_player.let_go()
	block_crucifix(false)
	return true
