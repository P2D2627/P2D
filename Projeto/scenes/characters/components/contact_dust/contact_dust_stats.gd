class_name ContactDustStats
extends Resource

@export_group("Look")
## The colours, by name in the level's palette (LevelPalette).
@export var puff_color: StringName = &"puff"
@export_range(0.0, 1.0, 0.05) var puff_alpha: float = 0.4
@export_range(0.1, 3.0, 0.05, "suffix:s") var puff_lifetime: float = 0.6
@export_range(0.0, 1.0, 0.05) var dust_erosion: float = 0.75
@export_range(0.0, 64.0, 1.0, "suffix:px") var feet_lift: float = 14.0
@export_range(0.0, 400.0, 5.0, "suffix:px/s²") var puff_rise: float = 45.0

@export_group("Landing")
@export_range(1, 8) var land_amount: int = 2
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var land_size: Vector2 = Vector2(14.0, 28.0)
@export_range(0.0, 1.0, 0.05) var soft_land_size: float = 0.6
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var land_speed: Vector2 = Vector2(60.0, 170.0)
@export_range(0.0, 1.0, 0.05) var debris_from: float = 0.8
@export_range(1, 16) var debris_amount: int = 4
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var debris_size: Vector2 = Vector2(2.0, 4.0)
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var debris_speed: Vector2 = Vector2(120.0, 240.0)
@export var debris_color: StringName = &"debris"
@export_range(0.1, 3.0, 0.05, "suffix:s") var debris_lifetime: float = 0.6
@export_range(0.0, 3000.0, 10.0, "suffix:px/s²") var debris_fall: float = 900.0

@export_group("Jump")
@export_range(1, 8) var jump_amount: int = 1
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var jump_size: Vector2 = Vector2(12.0, 22.0)
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var jump_speed: Vector2 = Vector2(50.0, 110.0)
@export_range(1, 8) var wall_jump_amount: int = 2
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var wall_jump_speed: Vector2 = Vector2(50.0, 120.0)

@export_group("Wall slide")
@export_range(0.0, 600.0, 5.0, "suffix:px/s") var slide_min_speed: float = 60.0
@export_range(1, 16) var slide_amount: int = 4
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var slide_size: Vector2 = Vector2(8.0, 14.0)
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var slide_speed: Vector2 = Vector2(15.0, 40.0)
@export_range(0.0, 1.0, 0.05) var slide_alpha_share: float = 0.6

@export_group("Dogs")
@export_range(1, 8) var warn_amount: int = 3
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var warn_speed: Vector2 = Vector2(60.0, 130.0)
@export_range(0.0, 1.0, 0.05) var warn_alpha: float = 0.3
@export_range(1, 8) var dog_land_amount: int = 1

@export_group("Smoke")
@export var smoke_color: StringName = &"smoke"
@export_range(0.0, 1.0, 0.05) var smoke_alpha: float = 0.35
@export_range(1, 32) var smoke_amount: int = 8
@export_range(0.1, 5.0, 0.05, "suffix:s") var smoke_lifetime: float = 1.4
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var smoke_size: Vector2 = Vector2(20.0, 40.0)
@export_custom(PROPERTY_HINT_NONE, "suffix:px/s") var smoke_speed: Vector2 = Vector2(20.0, 45.0)
@export_range(0.0, 400.0, 5.0, "suffix:px/s²") var smoke_rise: float = 25.0
@export_range(0.0, 1.0, 0.05) var smoke_erosion: float = 0.9
