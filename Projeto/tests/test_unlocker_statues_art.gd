# Checks each level's gate statues carry its own sin's sheet (level 3's under its toll and cheap gates), standing on their feet.
extends "res://tests/support/player_test.gd"

const LEVELS: Dictionary[String, String] = {
	"res://scenes/levels/lust/level1.tscn": "res://assets/sprites/gates/unlocker_statue_lust_sheet.png",
	"res://scenes/levels/gluttony/level2.tscn": "res://assets/sprites/gates/unlocker_statue_gluttony_sheet.png",
	"res://scenes/levels/greed/level3.tscn": "res://assets/sprites/gates/unlocker_statue_greed_sheet.png",
}
## The statue's cells: the unlit one and nine of the flame.
const CELLS: int = 10
## How far the sheet's bottom may sit from the statue's origin, in the sheet's px.
const FOOT_SLACK: float = 1.0


func _initialize() -> void:
	var results: Array[bool] = []
	for level_path: String in LEVELS:
		results.append(_its_statues_are_its_own(level_path, LEVELS[level_path]))
	finish(results)


func _its_statues_are_its_own(level_path: String, sheet_path: String) -> bool:
	var level: Node = (load(level_path) as PackedScene).instantiate()
	var statues: int = 0
	var wrong: PackedStringArray = []
	for node: Node in level.find_children("*", "Node2D", true, false):
		var unlocker := node as GateUnlocker
		if unlocker == null:
			continue
		statues += 1
		var statue := unlocker.get_node(^"Statue") as Sprite2D
		var art: String = statue.texture.resource_path if statue.texture != null else ""
		var foot: float = statue.offset.y + float(statue.texture.get_height()) * 0.5 if statue.texture != null else INF
		if art != sheet_path or statue.hframes != CELLS or absf(foot) > FOOT_SLACK:
			wrong.append("%s (%s, %d cells, foot %.1f)" % [unlocker.name, art.get_file(), statue.hframes, foot])
	level.free()
	return report(statues > 0 and wrong.is_empty(),
			"%s: %d statues, wrong: %s" % [level_path.get_file(), statues, ", ".join(wrong)])
