extends "res://tests/support/player_test.gd"

const POUR_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/vomit_pour.tscn")


func _initialize() -> void:
	await process_frame
	var pour: VomitPour = POUR_SCENE.instantiate() as VomitPour
	var hidden: bool = not pour.show_hitbox
	pour.free()
	finish([report(hidden, "The pour's debug hitbox is off in the shipped scene")])
