class_name FireLight
extends PointLight2D

## The light of a fire or of a gate statue: edit this node; its Rock Light follows it, weaker, on the rock.

## The rock's light, of this one's radius and energy.
const ROCK_SHARE: float = 0.5

var _full_energy: float = 0.0

@onready var _rock_light: PointLight2D = %RockLight


func _ready() -> void:
	_full_energy = energy
	_rock_light.color = color
	_rock_light.texture_scale = texture_scale * ROCK_SHARE
	set_flicker(1.0)
	set_on(enabled)


func set_on(on: bool) -> void:
	enabled = on
	_rock_light.enabled = on


## Its energy now, as a share of the one it has in the scene.
func set_flicker(share: float) -> void:
	energy = _full_energy * share
	_rock_light.energy = energy * ROCK_SHARE


func get_radius() -> float:
	return texture_scale * float(texture.get_width()) * 0.5
