extends Resource

@export var random_seed: int = 257

@export_group("Where")
@export_range(0, 40, 1, "suffix:tiles") var start_gap: int = 6
@export_range(1, 10, 1, "suffix:tiles") var open_above: int = 3
@export_range(0, 10, 1, "suffix:tiles") var spike_margin: int = 2
@export var on_walls: bool = true
@export_range(1, 10, 1, "suffix:tiles") var wall_open: int = 2
@export_range(2, 100, 1, "suffix:tiles") var tunnel_max_width: int = 30

@export_group("Groups")
@export var group_gap: Vector2 = Vector2(3.0, 8.0)
@export var group_weights: PackedFloat32Array = PackedFloat32Array([0.55, 0.3, 0.15])
@export var size_range: Vector2 = Vector2(0.12, 0.32)
@export var companion_size: Vector2 = Vector2(0.6, 0.85)
@export var companion_reach: Vector2 = Vector2(0.5, 1.5)
@export_range(0.0, 16.0, 0.5, "suffix:px") var sink_margin: float = 1.0

@export_group("Big light")
@export_range(1.0, 60.0, 1.0, "suffix:tiles") var lit_spacing: float = 20.0
