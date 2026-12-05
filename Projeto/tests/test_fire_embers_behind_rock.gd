extends "res://tests/support/player_test.gd"

const DrawOrder := preload("res://tests/support/draw_order.gd")
const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")
const ROOM: PackedScene = preload("res://scenes/levels/prototypes/lighting/lighting_level1.tscn")
const SETUP_FRAMES: int = 10


func _initialize() -> void:
	LightingRig.depth_on = true
	var room: Node = ROOM.instantiate()
	root.add_child(room)
	for _frame: int in SETUP_FRAMES:
		await process_frame
	var level: Node = (room.get_rig() as Node).get_parent()
	var tiles: CanvasItem = level.get_node(^"Tiles") as CanvasItem
	var rim: CanvasItem = level.get_node(^"Art/StoneRim") as CanvasItem
	var foreground: CanvasItem = level.get_node_or_null(^"ProtoForegroundLayer/ProtoForeground") as CanvasItem
	var embers: Array[RisingEmbers] = []
	_collect_embers(level, embers)
	var results: Array[bool] = []
	results.append(report(not embers.is_empty() and foreground != null,
			"The level has %d fires' rising embers and a foreground: %s" % [embers.size(), foreground != null]))
	var over_rock: Array[String] = []
	var over_foreground: Array[String] = []
	var lit: Array[String] = []
	for ember_layer: RisingEmbers in embers:
		for part: StringName in [&"_canvas", &"_glow"]:
			var drawn: CanvasItem = ember_layer.get(part) as CanvasItem
			var name: String = "%s %s" % [ember_layer.get_parent().get_parent().name, part]
			var look: CanvasItemMaterial = drawn.material as CanvasItemMaterial
			if look == null or look.light_mode != CanvasItemMaterial.LIGHT_MODE_UNSHADED:
				lit.append(name)
			if not _drawn_over(tiles, drawn) or not _drawn_over(rim, drawn):
				over_rock.append(name)
			if foreground != null and not _drawn_over(foreground, drawn):
				over_foreground.append(name)
	results.append(report(over_rock.is_empty(),
			"Rising embers below the rock's tiles and rim; over them: %s" % [over_rock]))
	results.append(report(over_foreground.is_empty(),
			"Rising embers below the foreground's rocks; over them: %s" % [over_foreground]))
	results.append(report(lit.is_empty(),
			"Rising embers drawn unshaded, so the darkness does not dim them; lit: %s" % [lit]))
	room.queue_free()
	await process_frame
	finish(results)


func _collect_embers(node: Node, into: Array[RisingEmbers]) -> void:
	if node is RisingEmbers:
		into.append(node as RisingEmbers)
	for child: Node in node.get_children():
		_collect_embers(child, into)


func _drawn_over(a: CanvasItem, b: CanvasItem) -> bool:
	var layer_a: int = _layer_of(a)
	var layer_b: int = _layer_of(b)
	if layer_a != layer_b:
		return layer_a > layer_b
	var holder_a: CanvasLayer = a.get_canvas_layer_node()
	var holder_b: CanvasLayer = b.get_canvas_layer_node()
	if holder_a != holder_b:
		return holder_a.is_greater_than(holder_b) if holder_a != null and holder_b != null else holder_a != null
	return DrawOrder.drawn_over(a, b)


func _layer_of(item: CanvasItem) -> int:
	var holder: CanvasLayer = item.get_canvas_layer_node()
	return holder.layer if holder != null else 0
