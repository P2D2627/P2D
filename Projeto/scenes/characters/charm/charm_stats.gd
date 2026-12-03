class_name CharmStats
extends Resource


@export_group("Charm")
@export_range(0.5, 15.0, 0.5, "suffix:s") var charm_time: float = 8.0
@export_range(40.0, 1500.0, 10.0, "suffix:px") var radius: float = 480.0:
	set(value):
		radius = value
		emit_changed()
@export_range(0.5, 60.0, 0.5, "suffix:s") var recharge_time: float = 12.0

@export_group("Wave")
@export_range(0.05, 1.0, 0.05, "suffix:s") var spread_time: float = 0.25


func get_recharge_frames() -> int:
	return maxi(1, roundi(recharge_time * Engine.physics_ticks_per_second))


func get_spread_frames() -> int:
	return maxi(1, roundi(spread_time * Engine.physics_ticks_per_second))
