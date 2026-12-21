extends Resource

@export_group("Flames")
@export_range(10.0, 200.0, 1.0, "suffix:px") var flame_height: float = 40.0
@export_range(-60.0, 60.0, 1.0, "suffix:px") var flame_sink: float = 20.0
@export_range(0.0, 2.0, 0.01) var flame_strength: float = 0.45
@export_range(40.0, 800.0, 5.0, "suffix:px") var tongue_tile: float = 220.0
@export_range(40.0, 800.0, 5.0, "suffix:px") var body_tile: float = 140.0
@export_range(0.0, 200.0, 1.0, "suffix:px/s") var flame_rise: float = 55.0
@export_range(0.0, 1.5, 0.01) var erosion: float = 0.8
@export_range(0.0, 200.0, 1.0, "suffix:px") var contact_band: float = 24.0
@export_range(0.0, 300.0, 1.0, "suffix:px") var min_run: float = 30.0
@export_range(0.0, 300.0, 1.0, "suffix:px") var run_fade: float = 40.0
@export_range(0.0, 500.0, 5.0, "suffix:px") var standing_tolerance: float = 250.0
@export_range(0.0, 0.25, 0.01) var speed_spread: float = 0.25
@export_range(0.0, 0.05, 0.001) var lean_per_wind: float = 0.006
@export_range(0.0, 0.6, 0.01, "suffix:Hz") var flame_flicker_hz: float = 0.55
@export_group("Glow")
@export var glow_color: Color = Color(0.9, 0.28, 0.6)
@export_range(20.0, 600.0, 5.0, "suffix:px") var glow_height: float = 220.0
@export_range(0.0, 800.0, 5.0, "suffix:px") var glow_spread: float = 160.0
@export_range(0.1, 4.0, 0.05) var glow_falloff: float = 1.6
@export_range(0.0, 1.0, 0.01) var back_glow: float = 0.22
@export_range(0.0, 1.0, 0.01) var front_glow: float = 0.06
@export_range(100.0, 3000.0, 10.0, "suffix:px") var glow_tile: float = 700.0
@export_range(0.0, 0.5, 0.01) var glow_flicker: float = 0.25
@export_range(0.0, 0.75, 0.01, "suffix:Hz") var glow_flicker_hz: float = 0.7
@export_group("Smoke")
@export_range(20.0, 1000.0, 5.0, "suffix:px") var smoke_height: float = 320.0
@export_range(0.0, 1000.0, 5.0, "suffix:px") var smoke_spread: float = 260.0
@export_range(0.0, 1.0, 0.01) var back_density: float = 0.3
@export_range(0.0, 1.0, 0.01) var front_density: float = 0.16
@export_range(0.5, 6.0, 0.1) var front_power: float = 2.5
@export var smoke_lit: Color = Color(0.8, 0.38, 0.64)
@export_range(0.0, 1.0, 0.01) var lit_amount: float = 0.9
@export_range(100.0, 3000.0, 10.0, "suffix:px") var smoke_tile: float = 520.0
@export_range(0.0, 200.0, 1.0, "suffix:px/s") var smoke_rise: float = 28.0
@export_range(0.0, 2.0, 0.05) var curl: float = 0.9
@export_group("Heat")
@export_range(0.0, 10.0, 0.1, "suffix:px") var heat_wobble: float = 2.5
@export_range(40.0, 800.0, 5.0, "suffix:px") var heat_tile: float = 160.0
@export_range(0.0, 200.0, 1.0, "suffix:px/s") var heat_rise: float = 45.0
@export_group("Embers")
@export_range(0, 32) var ember_cap_mid: int = 8
@export_range(0, 32) var ember_cap_far: int = 5
@export_range(20.0, 2000.0, 10.0, "suffix:px") var flame_per_ember: float = 100.0
@export_range(0.0, 2.0, 0.05) var ember_wind_mid: float = 0.8
@export_range(0.0, 2.0, 0.05) var ember_wind_far: float = 0.55
@export_range(5.0, 1000.0, 5.0, "suffix:px") var ember_spacing: float = 40.0
@export_range(0.0, 100.0, 1.0, "suffix:px") var ember_base_jitter: float = 12.0
@export_range(0.5, 12.0, 0.1, "suffix:s") var ember_life: float = 8.0
@export_range(0.0, 1.0, 0.005) var ember_life_spread: float = 0.375
@export var ember_size: Vector2 = Vector2(2.0, 4.0)
@export var ember_color: Color = Color(1.0, 0.55, 0.78, 0.35)
@export var ember_hot_color: Color = Color(1.0, 0.82, 0.9, 0.5)
@export_group("Far")
@export_range(0.1, 1.5, 0.01) var far_size: float = 0.7
@export_range(0.0, 1.5, 0.01) var far_strength: float = 0.8
@export_range(0.0, 1.0, 0.01) var far_desaturation: float = 0.3
@export_group("Edges")
@export_range(0.05, 2.0, 0.05) var fade_below: float = 0.6
@export_range(1, 3) var field_blur: int = 2
@export_range(0.0, 400.0, 5.0, "suffix:px") var edge_warp: float = 110.0
@export_range(100.0, 3000.0, 10.0, "suffix:px") var warp_tile: float = 900.0
@export_range(0.0, 200.0, 1.0, "suffix:px/s") var warp_rise: float = 20.0
@export_range(0.0, 1.0, 0.01) var edge_fray: float = 0.5
@export_range(40.0, 1500.0, 10.0, "suffix:px") var fray_tile: float = 300.0
@export_group("Seating")
@export_range(0.0, 64.0, 1.0, "suffix:px") var seat_gap: float = 16.0
@export_group("Rock light")
@export_range(0.0, 6.0, 0.05) var rock_light: float = 0.55
@export_range(0.3, 4.0, 0.05) var rock_light_falloff: float = 1.2
@export_group("Fade")
@export_range(0.0, 1.0, 0.01) var fade_floor_far: float = 0.0
@export_range(0.0, 1.0, 0.01) var fade_floor_mid: float = 0.08
@export_range(0.0, 1.0, 0.01) var fade_peak_far: float = 0.35
@export_range(0.0, 1.0, 0.01) var fade_peak_mid: float = 1.0
@export_range(0.0, 1.0, 0.01) var fade_top: float = 0.1
@export_range(0.0, 1.0, 0.01) var fade_bottom: float = 0.85
@export_group("Dark backdrop")
@export_range(0.0, 1.0, 0.01) var dark_far: float = 0.6
@export_range(0.0, 1.0, 0.01) var dark_mid: float = 0.85
@export_group("Near")
@export_range(0.0, 1.0, 0.01) var near_fade_floor: float = 0.35
@export_range(0.0, 1.0, 0.01) var near_fade_top: float = 0.0
@export_range(0.0, 1.0, 0.01) var near_fade_bottom: float = 1.0
@export_range(0.0, 4.0, 0.05) var near_fire_light: float = 0.15
@export_range(0.0, 8.0, 0.1) var near_fire_lift: float = 1.5
@export_group("Thunder rooms")
@export var thunder_rooms: PackedStringArray = PackedStringArray()
@export_range(0.0, 2.0, 0.05, "suffix:screens") var thunder_margin: float = 0.5
