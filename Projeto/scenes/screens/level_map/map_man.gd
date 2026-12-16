extends Control

@export_range(6.0, 80.0, 0.5, "suffix:px") var icon_size: float = 21.0:
	set(value):
		if value != icon_size:
			icon_size = value
			queue_redraw()
@export_range(0.0, 1.0, 0.05) var lift: float = 0.3:
	set(value):
		lift = value
		queue_redraw()
@export_group("Look")
@export var color: Color = Color(0.18, 0.902, 0.875):
	set(value):
		color = value
		queue_redraw()
@export var edge_color: Color = Color.BLACK:
	set(value):
		edge_color = value
		queue_redraw()
@export_range(0.0, 0.5, 0.01) var edge: float = 0.09:
	set(value):
		edge = value
		queue_redraw()
@export var glow: Texture2D:
	set(value):
		glow = value
		queue_redraw()
@export_range(0.0, 1.0, 0.01) var glow_alpha: float = 0.38:
	set(value):
		glow_alpha = value
		queue_redraw()
@export_range(0.0, 4.0, 0.05) var glow_reach: float = 1.7:
	set(value):
		glow_reach = value
		queue_redraw()
@export_group("Shape")
@export_range(0.05, 0.6, 0.01) var head_radius: float = 0.34:
	set(value):
		head_radius = value
		queue_redraw()
@export_range(-1.0, 1.0, 0.01) var head_height: float = 0.28:
	set(value):
		head_height = value
		queue_redraw()
@export_range(-1.0, 1.0, 0.01) var body_top: float = 0.02:
	set(value):
		body_top = value
		queue_redraw()
@export_range(-1.0, 1.0, 0.01) var body_bottom: float = 0.66:
	set(value):
		body_bottom = value
		queue_redraw()
@export_range(0.0, 0.5, 0.01) var shoulder_width: float = 0.17:
	set(value):
		shoulder_width = value
		queue_redraw()
@export_range(0.0, 0.5, 0.01) var foot_width: float = 0.1:
	set(value):
		foot_width = value
		queue_redraw()

var moved_by: Vector2 = Vector2.ZERO:
	set(value):
		if value != moved_by:
			moved_by = value
			queue_redraw()


func _draw() -> void:
	var middle: Vector2 = size / 2.0 + moved_by + Vector2.UP * lift * icon_size
	if glow != null:
		var reach: Vector2 = Vector2.ONE * glow_reach * icon_size
		draw_texture_rect(glow, Rect2(middle - reach, reach * 2.0), false, Color(color, glow_alpha))
	var head: Vector2 = middle + Vector2.UP * head_height * icon_size
	var body: PackedVector2Array = PackedVector2Array([
		middle + Vector2(-shoulder_width, body_top) * icon_size,
		middle + Vector2(shoulder_width, body_top) * icon_size,
		middle + Vector2(foot_width, body_bottom) * icon_size,
		middle + Vector2(-foot_width, body_bottom) * icon_size,
	])
	var outline: PackedVector2Array = body.duplicate()
	outline.append(body[0])
	outline.append(body[1])
	draw_polyline(outline, edge_color, edge * 2.0 * icon_size, true)
	draw_circle(head, (head_radius + edge) * icon_size, edge_color, true, -1.0, true)
	draw_colored_polygon(body, color)
	draw_polyline(outline, color, 1.0, true)
	draw_circle(head, head_radius * icon_size, color, true, -1.0, true)
