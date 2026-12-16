extends Resource

@export_group("Reach")
@export_range(0.5, 4.0, 0.05) var plume_share: float = 2.0
@export_range(0.0, 400.0, 1.0, "suffix:px") var floor_band: float = 96.0
@export_range(0.0, 96.0, 1.0, "suffix:px") var floor_sink: float = 36.0
@export_range(0.0, 48.0, 1.0, "suffix:px") var rock_depth: float = 24.0
@export_range(0.0, 1.0, 0.01) var floor_lift: float = 0.25
@export_range(0.0, 2.0, 0.05) var lit_plume_share: float = 0.25

@export_group("Look")
@export_range(0.0, 1.0, 0.01) var floor_dark: float = 0.6
@export_range(0.0, 1.0, 0.01) var rock_dark: float = 0.45
@export_range(0.0, 1.0, 0.01) var object_dark: float = 0.6
@export_range(0.0, 1.0, 0.01) var hazard_dark: float = 1.0
@export_range(0.01, 1.0, 0.01) var dark_reach: float = 0.6
@export_range(0.0, 0.5, 0.01) var flicker_depth: float = 0.15
@export_custom(PROPERTY_HINT_RANGE, "0.0,3.0,0.01,suffix:Hz") var flicker_hz: Vector2 = Vector2(0.32, 0.54)
