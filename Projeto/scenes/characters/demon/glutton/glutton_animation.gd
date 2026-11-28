extends AnimatedSprite2D

## The glutton's drawing (S3.36): its walk while it walks its patrol, and the walk's Stand Frame,
## standing in for every other pose until their art comes (S3.37 to S3.39). The art faces left, so
## it is mirrored while the glutton faces right. It is tinted by what the glutton does, so its
## warning and its vomit read before their art: lighter while it warns, sick green while it vomits,
## dark while the crucifix holds it. It only listens to the glutton, which never touches it.

## The walk.
const WALK: StringName = &"walk"

@export var glutton: Glutton
## The frame of the walk that stands in for every pose but the walk.
@export_range(0, 8) var stand_frame: int = 2
## Tints, over the art's own colours, while it warns, vomits and is stunned.
@export var warning_tint: Color = Color(1.35, 1.25, 1.0)
@export var vomit_tint: Color = Color(0.75, 1.15, 0.55)
@export var stunned_tint: Color = Color(0.45, 0.45, 0.5)


func _ready() -> void:
	assert(glutton != null, "GluttonAnimation: assign the Glutton to Glutton.")
	glutton.state_changed.connect(_on_glutton_state_changed)
	_stand()


## Walks while it walks its patrol, stands otherwise, and faces as the glutton faces.
func _process(_delta: float) -> void:
	flip_h = glutton.get_facing() > 0.0
	var walking: bool = glutton.get_state() == Glutton.State.PATROL and glutton.velocity.x != 0.0
	if walking and not is_playing():
		play(WALK)
	elif not walking and is_playing():
		_stand()


func _stand() -> void:
	stop()
	animation = WALK
	frame = stand_frame


func _on_glutton_state_changed(_previous: Glutton.State, current: Glutton.State) -> void:
	match current:
		Glutton.State.WARNING:
			self_modulate = warning_tint
		Glutton.State.SPIT, Glutton.State.POUR:
			self_modulate = vomit_tint
		Glutton.State.STUNNED:
			self_modulate = stunned_tint
		_:
			self_modulate = Color.WHITE
