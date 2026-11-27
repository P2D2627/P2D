extends Polygon2D

## The glutton's stand-in drawing until its art comes (S3.36 to S3.39): a square, orange as
## gluttony is, with its mouth on the side it faces, coloured by what the glutton does: lighter
## while it warns, sick green while it vomits, dark while the crucifix holds it. It only listens to
## the glutton, which never touches it.

@export var glutton: Glutton
## The dot of its mouth, drawn as for a glutton facing right and turned with it.
@export var mouth: Node2D
## Its colour while it walks or stands.
@export var walk_color: Color = Color(0.9, 0.45, 0.12)
## Its colour while it warns that it is about to vomit.
@export var warning_color: Color = Color(1.0, 0.78, 0.35)
## Its colour while it spits or pours.
@export var vomit_color: Color = Color(0.62, 0.7, 0.18)
## Its colour while the crucifix holds it still.
@export var stunned_color: Color = Color(0.4, 0.22, 0.12)


func _ready() -> void:
	assert(glutton != null, "GluttonPlaceholder: assign the Glutton to Glutton.")
	glutton.state_changed.connect(_on_glutton_state_changed)
	color = walk_color


## Turns the mouth to the side the glutton faces.
func _process(_delta: float) -> void:
	if mouth != null:
		mouth.position.x = absf(mouth.position.x) * glutton.get_facing()


func _on_glutton_state_changed(_previous: Glutton.State, current: Glutton.State) -> void:
	match current:
		Glutton.State.WARNING:
			color = warning_color
		Glutton.State.SPIT, Glutton.State.POUR:
			color = vomit_color
		Glutton.State.STUNNED:
			color = stunned_color
		_:
			color = walk_color
