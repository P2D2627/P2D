@abstract
class_name CameraBrain
extends Node

## Another way for its GameCamera parent to frame the player than the camera's own, with its zones.

## The camera's own limits (its limit_left and the rest), which the camera sets before each begin().
var camera_limits: Rect2 = Rect2()


## Starts framing player from centre at zoom_level, where the screen is now.
@abstract func begin(player: Player, tiles: TileMapLayer, centre: Vector2, zoom_level: float) -> void


## One physics step; get_centre() and get_zoom() then say where the screen goes.
@abstract func advance(delta: float) -> void


## Where the screen's centre goes, in the level.
@abstract func get_centre() -> Vector2


## The zoom the screen goes to.
@abstract func get_zoom() -> float


## The camera stops using the brain, for good or as a cutscene that moved gives the screen back.
func end() -> void:
	pass


## Puts the screen at once where it would settle: as a new copy of the level starts, or as a cutscene cuts back.
func cut_to_framing() -> void:
	pass


## True after a step in which the screen jumped instead of moving.
func has_cut() -> bool:
	return false
