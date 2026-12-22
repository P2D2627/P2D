extends "res://tests/support/player_test.gd"

const DOG: PackedScene = preload("res://scenes/characters/demon/demon.tscn")
const GLUTTON: PackedScene = preload("res://scenes/characters/demon/glutton/glutton.tscn")
const IMP: PackedScene = preload("res://scenes/characters/demon/imp/imp.tscn")


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	var pitches: Dictionary[String, float] = {}
	for entry: Array in [["dog", DOG], ["glutton", GLUTTON], ["imp", IMP]]:
		var scene: PackedScene = entry[1]
		var demon: Node = scene.instantiate()
		root.add_child(demon)
		await physics_frame
		var steps: StepSounds = demon.find_child("StepSounds", true, false) as StepSounds
		var heard: bool = false
		if steps != null:
			pitches[entry[0]] = steps.pitch
			steps.sprite.play(&"walk")
			steps.sprite.frame = steps.step_frames[0]
			steps._process(0.0)
			heard = steps.playing
		results.append(report(steps != null and heard, "the %s's step plays on its step frame" % entry[0]))
		demon.queue_free()
		await physics_frame
	var ordered: bool = pitches.size() == 3 and pitches["glutton"] < pitches["dog"] \
			and pitches["dog"] < 1.0 and pitches["imp"] > 1.0
	results.append(report(ordered, "pitches: glutton below dog below the man, imp above %s" % [pitches]))
	finish(results)
