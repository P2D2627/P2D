class_name CharmRules
extends RefCounted

enum Press { USED, REFUSED, IGNORED }

const NO_WAVE: int = -1

var _stats: CharmStats
var _start_radius: float = 0.0
var _recharge_frames_left: int = 0
var _wave_frame: int = NO_WAVE


func _init(stats: CharmStats, start_radius: float = 0.0) -> void:
	assert(stats != null, "CharmRules: give it the CharmStats to use.")
	assert(start_radius >= 0.0, "CharmRules: the wave can't start at a negative radius.")
	_stats = stats
	_start_radius = start_radius


func press(has_charm: bool, blocked: bool) -> Press:
	if blocked:
		return Press.IGNORED
	if not has_charm or not is_ready():
		return Press.REFUSED
	_recharge_frames_left = _stats.get_recharge_frames()
	_wave_frame = 0
	return Press.USED


func advance() -> bool:
	if _wave_frame != NO_WAVE:
		_wave_frame += 1
		if _wave_frame > _stats.get_spread_frames():
			_wave_frame = NO_WAVE
	if _recharge_frames_left == 0:
		return false
	_recharge_frames_left -= 1
	return _recharge_frames_left == 0


func is_ready() -> bool:
	return _recharge_frames_left == 0


func get_recharge_left() -> float:
	return float(_recharge_frames_left) / Engine.physics_ticks_per_second


func is_spreading() -> bool:
	return _wave_frame != NO_WAVE


func get_wave_share() -> float:
	if not is_spreading():
		return 0.0
	return minf(float(_wave_frame) / _stats.get_spread_frames(), 1.0)


func get_wave_radius() -> float:
	if not is_spreading():
		return 0.0
	return lerpf(minf(_start_radius, _stats.radius), _stats.radius, get_wave_share())


func reaches(distance: float) -> bool:
	return is_spreading() and distance <= get_wave_radius()
