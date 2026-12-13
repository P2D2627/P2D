class_name DemonLungeState
extends DemonState

## LUNGE: from take-off until the attack's Recover Time after landing.

## Physics frames the demon has stood on the floor since it landed.
var _frames: int = 0
## True for a leap at a man on another floor (Demon.leap, #284): its arc is the demon's jump.
var leaping: bool = false
var _leap_speed_x: float = 0.0


func enter() -> void:
	_frames = 0
	leaping = false


func aim_leap(speed_x: float) -> void:
	leaping = true
	_leap_speed_x = speed_x


func physics_update(delta: float) -> void:
	if not _demon.is_on_floor():
		if leaping:
			_demon.velocity.x = _leap_speed_x
		return
	_demon.velocity.x = 0.0
	_frames += 1
	if _frames >= _demon.get_attack().get_recover_frames():
		_demon.back_off_or_chase(delta)


func get_gravity() -> Vector2:
	if leaping:
		return Vector2.DOWN * _demon.stats.get_jump_gravity()
	return Vector2.DOWN * _demon.get_attack().get_lunge_gravity()


func can_land_hit() -> bool:
	return not _demon.is_on_floor()
