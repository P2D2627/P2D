extends "res://tests/support/base_test.gd"

const LitLevel = preload("res://tests/support/lit_level.gd")
const SceneSignature = preload("res://tests/support/scene_signature.gd")
const OUT_ARG: String = "--out="
const FIRE_FOLDERS: PackedStringArray = ["res://scenes/others/backdrop_fires/", "res://scenes/others/fire_field/"]
const MOVING: Array[StringName] = [&"layer_offset", &"lean", &"phase"]
const BACKDROP_PATH: NodePath = ^"Backdrop"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(OUT_ARG):
			out = argument.trim_prefix(OUT_ARG)
	if out.is_empty():
		push_error("dump_fire_looks: give --out=<file>")
		quit(1)
		return
	var level: Node2D = await LitLevel.open(self)
	var uses: Dictionary[ShaderMaterial, int] = {}
	var lines := PackedStringArray()
	var backdrop: Node = level.get_node(BACKDROP_PATH)
	for node: Node in level.find_children("*", "", true, false):
		var item := node as CanvasItem
		if item == null:
			continue
		var look := item.material as ShaderMaterial
		if look != null and look.shader != null and _is_fire(look.shader.resource_path):
			uses[look] = uses.get(look, 0) + 1
		var embers := node as CPUParticles2D
		if embers != null and backdrop.is_ancestor_of(embers):
			lines.append("embers %s visible %s speed %.2f" % [backdrop.get_path_to(embers), embers.visible,
					embers.speed_scale])
		elif item is ColorRect and backdrop.is_ancestor_of(item) and look != null:
			lines.append("sheet %s visible %s" % [backdrop.get_path_to(item), item.visible])
	for look: ShaderMaterial in uses:
		lines.append("%s x%d %s" % [look.shader.resource_path.get_file(), uses[look],
				SceneSignature.describe_material(look, MOVING)])
	lines.sort()
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("dump_fire_looks: %d looks, %d lines in %s" % [uses.size(), lines.size(), out])
	await LitLevel.close(self, level)
	quit(0)


func _is_fire(path: String) -> bool:
	for folder: String in FIRE_FOLDERS:
		if path.begins_with(folder):
			return true
	return false
