extends SceneTree

## When the man lands on a glutton, it is crushed like a spring and then stretched, and goes back to its own scale.

var _failed: bool = false


func _initialize() -> void:
	await process_frame
	var glutton: Node2D = (load("res://scenes/characters/demon/glutton/glutton.tscn") as PackedScene).instantiate()
	root.add_child(glutton)
	var man: Player = (load("res://scenes/characters/player/player.tscn") as PackedScene).instantiate()
	root.add_child(man)
	var sprite: AnimatedSprite2D = glutton.get_node(^"Sprite") as AnimatedSprite2D
	var pad: BouncePad = glutton.get_node(^"%BouncePad") as BouncePad
	var rest: Vector2 = sprite.scale
	for i: int in 5:
		await physics_frame
	pad.touched.emit(man)
	await physics_frame
	await physics_frame
	_check("crushed: wider and shorter than at rest (%s)" % (sprite.scale / rest), sprite.scale.x > rest.x and sprite.scale.y < rest.y)
	for i: int in 14:
		await physics_frame
	_check("then stretched taller than at rest (%s)" % (sprite.scale / rest), sprite.scale.y > rest.y)
	for i: int in 60:
		await physics_frame
	_check("back to its own scale (%s, was %s)" % [sprite.scale, rest], sprite.scale.is_equal_approx(rest))
	_check("the man is not squashed", man.get_node(^"Sprite").scale.is_equal_approx(Vector2(0.268229, 0.268229)))
	quit(1 if _failed else 0)


func _check(label: String, ok: bool) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		_failed = true
