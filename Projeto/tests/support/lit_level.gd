extends RefCounted

const LIT_SCENE: String = "res://scenes/levels/lust/level1_lit.tscn"
const RIG_PATH: NodePath = ^"LightingRig"
const READY_WAIT_FRAMES: int = 600
const BUILD_FRAMES: int = 5


static func open(tree: SceneTree) -> Node2D:
	var level := (load(LIT_SCENE) as PackedScene).instantiate() as Node2D
	tree.root.add_child(level)
	var rig: Node = level.get_node_or_null(RIG_PATH)
	for _frame: int in READY_WAIT_FRAMES:
		await tree.process_frame
		if rig != null and bool(rig.call(&"is_ready")):
			break
	for _frame: int in BUILD_FRAMES:
		await tree.process_frame
	return level


static func near(level: Node) -> CanvasItem:
	var layer := level.get_node_or_null(^"Backdrop/Near") as CanvasItem
	return layer if layer != null else level.get_node_or_null(^"Near") as CanvasItem


static func close(tree: SceneTree, level: Node) -> void:
	level.queue_free()
	await tree.process_frame
	await tree.process_frame
