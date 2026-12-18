# The base of every test and measure script.
extends SceneTree


func _init() -> void:
	GameSettings.ignore_player_file = true
	SaveFile.default_path = ""
	GameOffers.default_log_path = ""
	GameRunStats.default_log_path = ""
	GameRunStats.default_events_path = ""


## Whether the player's settings file exists and, if it does.
func player_file_state() -> Array:
	var path: String = GameSettings.DEFAULT_PATH
	if not FileAccess.file_exists(path):
		return [false]
	return [true, FileAccess.get_file_as_string(path), FileAccess.get_modified_time(path)]
