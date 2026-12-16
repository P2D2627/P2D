extends RefCounted

var centre: Vector2 = Vector2.ZERO
var cell_size: float = 1.0
var radius: float = 1.0
var fade: float = 1.0
var icon_size: float = 1.0
var growth: float = 0.0


func spot_of(place: Vector2) -> Vector2:
	return (place - centre) * cell_size


func nearness(spot: Vector2, rim: float) -> float:
	var into_the_rim: float = clampf((spot.length() - radius + rim) / maxf(rim, 0.001), 0.0, 1.0)
	return 1.0 - smootherstep(into_the_rim)


static func smootherstep(t: float) -> float:
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
