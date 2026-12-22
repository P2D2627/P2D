class_name LetterEntrance
extends RichTextEffect

const TAG: String = "enter"

var bbcode: String = TAG
var time: float = 0.18
var rise: float = 12.0
var shout_rise: float = 26.0
var still: bool = false

var _clock: float = 0.0
var _shown_at: PackedFloat32Array = PackedFloat32Array()
var _shouts: Array[Vector2i] = []


static func wrap(text: String) -> String:
	return "[%s]%s[/%s]" % [TAG, text, TAG]


func begin(shouts: Array[Vector2i]) -> void:
	_clock = 0.0
	_shown_at.clear()
	_shouts = shouts


func advance(delta: float) -> void:
	_clock += delta


func show_letter(index: int) -> void:
	while _shown_at.size() <= index:
		_shown_at.append(_clock)


func get_share(index: int) -> float:
	if index >= _shown_at.size() or time <= 0.0:
		return 1.0
	return clampf((_clock - _shown_at[index]) / time, 0.0, 1.0)


func get_drop(index: int) -> float:
	if still:
		return 0.0
	return _left(index) * (shout_rise if _is_shouted(index) else rise)


func _process_custom_fx(char_fx: CharFXTransform) -> bool:
	var index: int = char_fx.range.x
	if get_share(index) >= 1.0:
		return true
	char_fx.offset.y += get_drop(index)
	char_fx.color.a *= 1.0 - _left(index)
	return true


func _left(index: int) -> float:
	return pow(1.0 - get_share(index), 3.0)


func _is_shouted(index: int) -> bool:
	for shout: Vector2i in _shouts:
		if index >= shout.x and index < shout.y:
			return true
	return false
