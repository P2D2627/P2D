extends RefCounted

const SETTLED: float = 6.64
const AT_REST: float = 0.0005

var value: float = 0.0
var speed: float = 0.0
var goal: float = 0.0


func advance(delta: float, time: float) -> void:
	if time <= 0.0:
		settle()
		return
	var rate: float = SETTLED / time
	var away: float = value - goal
	var push: float = speed + rate * away
	var left: float = exp(-rate * delta)
	value = goal + (away + push * delta) * left
	speed = (speed - rate * push * delta) * left
	if absf(value - goal) < AT_REST and absf(speed) < AT_REST * rate:
		settle()


func walk(delta: float, time: float) -> void:
	value = move_toward(value, goal, delta / time) if time > 0.0 else goal
	speed = 0.0


func settle() -> void:
	value = goal
	speed = 0.0


func is_settled() -> bool:
	return value == goal and speed == 0.0
