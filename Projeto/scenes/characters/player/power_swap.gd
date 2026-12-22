class_name PowerSwap
extends Node

## Previous and Next Power swap the upgrade the crucifix key uses; on only once he has two powers.

## He swapped: -1 to the previous power, 1 to the next.
signal swapped(step: int)

const GAME_STATE_PATH: NodePath = ^"/root/GameState"
## Powers he needs before the keys swap anything.
const SWAP_POWERS: int = 2

@export var player: Player

var _progress: GameProgress


func _ready() -> void:
	assert(player != null, "PowerSwap: assign the Player whose keys it reads.")
	_progress = get_node_or_null(GAME_STATE_PATH) as GameProgress
	if _progress != null:
		_progress.upgrade_granted.connect(_switch.unbind(1))
	_switch()


func _physics_process(_delta: float) -> void:
	var step: int = int(player.input.is_power_next_just_pressed()) \
			- int(player.input.is_power_previous_just_pressed())
	if step == 0 or player.is_dead() or player.is_held_still():
		return
	_progress.select_power(step)
	swapped.emit(step)


func can_swap() -> bool:
	return _progress != null and _progress.count_powers() >= SWAP_POWERS


## On only with two powers: with fewer, it does not read the keys.
func _switch() -> void:
	set_physics_process(can_swap())
