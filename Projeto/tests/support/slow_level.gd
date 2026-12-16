extends Node2D

const PARTS: int = 24
const PART_MS: int = 50


func _ready() -> void:
	_build(PARTS / 2)
	_build.call_deferred(PARTS / 2)


func _build(parts: int) -> void:
	for _part: int in parts:
		OS.delay_msec(PART_MS)
		add_child(Node2D.new())
