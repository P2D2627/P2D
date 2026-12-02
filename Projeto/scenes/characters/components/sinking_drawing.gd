class_name SinkingDrawing
extends Node

## Sinks a character's drawing into the floor while the rest stays where it is: the body.

const SHADER: Shader = preload("res://scenes/others/shaders/sink.gdshader")
const DEPTH_PARAMETER: StringName = &"sink_depth"
const FLASH_PARAMETER: StringName = &"flash"

@export var drawing: CanvasItem
## World px the drawing goes down when fully sunk: its height on screen, so none of it shows.
@export_range(0.0, 400.0, 1.0, "suffix:px") var depth: float = 96.0

var _material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	assert(drawing != null, "SinkingDrawing: assign the drawing to Drawing.")
	_material.shader = SHADER
	drawing.material = _material
	set_sink(0.0)


## Sinks the drawing, from 0 (all of it shows) to 1 (Depth down).
func set_sink(sink: float) -> void:
	var scale_y: float = absf(drawing.get_global_transform().get_scale().y)
	var own_depth: float = depth / scale_y if scale_y > 0.0 else depth
	_material.set_shader_parameter(DEPTH_PARAMETER, clampf(sink, 0.0, 1.0) * own_depth)


## Whitens the drawing, from 0 (as drawn) to 1 (all white, its shape kept).
func set_flash(amount: float) -> void:
	_material.set_shader_parameter(FLASH_PARAMETER, clampf(amount, 0.0, 1.0))
