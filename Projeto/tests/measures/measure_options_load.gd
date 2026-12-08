extends SceneTree

const OPTIONS_PATH: String = "res://scenes/screens/options_menu.tscn"
const ROOM_PATH: String = "res://assets/sprites/backgrounds/level1_cave_map.png"
const WATCHED: Array[String] = ["res://scenes/levels/prototypes/lighting/lighting_rig.gd", ROOM_PATH]


func _initialize() -> void:
	var start: int = Time.get_ticks_usec()
	var scene: PackedScene = ResourceLoader.load(OPTIONS_PATH) as PackedScene
	var loaded_ms: float = (Time.get_ticks_usec() - start) / 1000.0
	var cached: Array[String] = []
	for path: String in WATCHED:
		cached.append("%s %s" % [path.get_file(), ResourceLoader.has_cached(path)])
	start = Time.get_ticks_usec()
	var room: Texture2D = load(ROOM_PATH) as Texture2D
	var room_ms: float = (Time.get_ticks_usec() - start) / 1000.0
	print("options menu loaded in %.1f ms (%s); in the cache after: %s; the calibration's room then in %.1f ms (%s)"
			% [loaded_ms, scene != null, ", ".join(cached), room_ms, room != null])
	quit(0)
