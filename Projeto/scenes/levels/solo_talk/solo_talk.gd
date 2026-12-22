class_name SoloTalk
extends RefCounted

## The man talking to himself in a level's scripted moment.

const Framing = preload("res://scenes/others/camera/scene_framing.gd")

var _host: Node
var _player: Player
var _crucifix: Crucifix
## Name of its change to his movement, and of what keeps his crucifix down.
var _source: StringName
## No walk and no jump while he is held.
var _modifier: MovementModifier = MovementModifier.new(0.0, 1.0, true)
var _framing: Framing = null


func _init(host: Node, player: Player, crucifix: Crucifix, source: StringName) -> void:
	_host = host
	_player = player
	_crucifix = crucifix
	_source = source


## Stops him where he stands, with no walk and no jump.
func hold(at_once: bool = false) -> void:
	_player.add_movement_modifier(_source, _modifier)
	_player.hold_still()
	block_crucifix(true, true)
	_host.get_tree().call_group(DialogueBalloon.TALK_WATCHERS, &"hold_bars", _source, at_once)


## Keeps the crucifix down, or lets it go up again, while he stays held.
func block_crucifix(blocked: bool, silent: bool = false) -> void:
	if not is_instance_valid(_crucifix):
		return
	if blocked:
		_crucifix.block(_source, silent)
	else:
		_crucifix.unblock(_source)


## Opens his balloon on the host, from cue, with next_action to go on and to skip the typing;
## the lines also reach what extra_game_states hold.
func talk(balloon_scene: PackedScene, dialogue: DialogueResource, cue: String,
		next_action: StringName, extra_game_states: Array = []) -> bool:
	var balloon: DialogueBalloon = balloon_scene.instantiate()
	balloon.next_action = next_action
	balloon.skip_action = next_action
	_host.add_child(balloon)
	balloon.start(dialogue, cue, extra_game_states)
	await balloon.tree_exited
	return is_instance_valid(_host) and _host.is_inside_tree() and not _host.is_queued_for_deletion()


func pull_back() -> void:
	_framing = _find_framing()
	if _framing != null and not _framing.pull_back(_source):
		_framing = null


func frame_with(other: Node2D) -> void:
	_framing = _find_framing()
	if _framing != null and not _framing.frame_pair(_source, other):
		_framing = null


## Takes the bars out and frees him once the camera is back on him, crucifix and all.
func let_go() -> bool:
	_host.get_tree().call_group(DialogueBalloon.TALK_WATCHERS, &"release_bars", _source)
	if not await _camera_back():
		return false
	await _host.get_tree().physics_frame
	if not is_instance_valid(_player):
		return false
	_player.remove_movement_modifier(_source)
	_player.let_go()
	block_crucifix(false)
	return true


func _camera_back() -> bool:
	if not is_instance_valid(_framing):
		return true
	_framing.end_scene(_source)
	while is_instance_valid(_framing) and _framing.is_framing(_source):
		await _framing.released
	_framing = null
	return is_instance_valid(_host) and _host.is_inside_tree() and not _host.is_queued_for_deletion()


func _find_framing() -> Framing:
	for node: Node in _host.get_tree().get_nodes_in_group(Framing.GROUP):
		var framing: Framing = node as Framing
		if framing != null and framing.frames(_player):
			return framing
	return null
