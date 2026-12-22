class_name GluttonSquash
extends Node

## The glutton crushed like a spring when the man lands on it, then stretched as it throws him.

@export var bounce_pad: BouncePad
@export var sprite: AnimatedSprite2D
@export_group("Squash")
## Its scale as he lands, as a share of its own: wider and shorter.
@export var crushed: Vector2 = Vector2(1.2, 0.65)
@export_range(0.01, 0.5, 0.01, "suffix:s") var crush_time: float = 0.05
@export_group("Stretch")
## Its scale as it throws him: narrower and taller.
@export var stretched: Vector2 = Vector2(0.9, 1.15)
@export_range(0.01, 0.5, 0.01, "suffix:s") var stretch_time: float = 0.1
@export_range(0.01, 1.0, 0.01, "suffix:s") var settle_time: float = 0.2

var _rest: Vector2 = Vector2.ONE
var _tween: Tween


func _ready() -> void:
	assert(bounce_pad != null and sprite != null, "GluttonSquash: assign Bounce Pad and Sprite.")
	_rest = sprite.scale
	bounce_pad.touched.connect(_on_touched)


func _on_touched(_man: Player) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	sprite.scale = _rest * crushed
	_tween = create_tween()
	_tween.tween_property(sprite, ^"scale", _rest * stretched, crush_time + stretch_time).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(sprite, ^"scale", _rest, settle_time).set_trans(Tween.TRANS_SINE)
