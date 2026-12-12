class_name ImpArgueState
extends ImpState

## ARGUE: the robbed imp walks up to its thief, then the two argue face to face for Argue Time, blind to the man.

var _frames_left: int = 0
## True once the two stand face to face.
var _face_to_face: bool = false


func enter() -> void:
	_frames_left = _imp.stats.get_argue_frames()
	_face_to_face = false


func physics_update(delta: float) -> void:
	var rival: Imp = _imp.get_rival()
	if not is_instance_valid(rival):
		_imp.change_state(Imp.State.RETURN)
		return
	if not _face_to_face:
		var gap: float = rival.global_position.x - _imp.global_position.x
		if absf(gap) > _imp.stats.argue_gap:
			if _imp.walk_toward(rival.global_position.x, _imp.stats.return_speed, delta):
				_imp.change_state(Imp.State.RETURN)
			return
		_imp.velocity.x = 0.0
		_imp.turn_to(gap)
		if not rival.argue_with(_imp):
			_imp.change_state(Imp.State.RETURN)
			return
		_face_to_face = true
	_imp.velocity.x = 0.0
	_frames_left -= 1
	if _frames_left <= 0:
		_imp.change_state(Imp.State.RETURN)
