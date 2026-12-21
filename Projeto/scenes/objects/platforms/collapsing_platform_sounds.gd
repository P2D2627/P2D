class_name CollapsingPlatformSounds
extends Node2D

## The collapsing platform heard: it starts to break, and it comes back.
## Each sound is a SoundEmitter child that plays only when told, heard from the man, as the glutton's.

@export var platform: CollapsingPlatform
## Plays once as the platform starts to break: not when the man hops off before it does.
@export var collapse: SoundEmitter
## Plays once as the platform comes back.
@export var regen: SoundEmitter


func _ready() -> void:
	assert(platform != null, "CollapsingPlatformSounds: assign its CollapsingPlatform.")
	assert(collapse != null and regen != null, "CollapsingPlatformSounds: assign Collapse and Regen.")
	# From its middle: the platform's own origin is its left end.
	position.x = platform.width_tiles * CollapsingPlatform.TILE / 2.0
	platform.collapsing.connect(collapse.play_one_shot.bind(0.0))
	platform.came_back.connect(regen.play_one_shot.bind(0.0))
