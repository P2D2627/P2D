# Checks the coins' glint: in level 3 it is drawn above the mazes' dark in the level's own colours; a coin's glint
# flashes at the coin's place, grows and goes out again.
extends "res://tests/support/player_test.gd"

const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")
const COIN_SCENE: PackedScene = preload("res://scenes/objects/coins/coin.tscn")
const LIT_PATH: String = "res://scenes/levels/greed/level3_lit.tscn"
const GLINT: NodePath = ^"GlintLayer/Glint"
## Where the lone coin is put, away from everything.
const LONE_COIN_AT: Vector2 = Vector2(500.0, 300.0)
## Frames for the rig to set up.
const READY_FRAMES: int = 30
## Frames past the glint's longest wait and its flash, at 60 per second.
const SLACK_FRAMES: int = 10


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	var results: Array[bool] = []
	results.append(await _in_level_3_it_shines_above_the_dark_in_its_colours())
	results.append(await _it_flashes_at_the_coin_and_goes_out())
	finish(results)


func _in_level_3_it_shines_above_the_dark_in_its_colours() -> bool:
	(root.get_node(^"/root/GameState") as GameProgress).reset()
	var level: Level = (load(LIT_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	var rig: LightingRig = level.get_node(^"LightingRig") as LightingRig
	await wait_until(rig.is_ready, READY_FRAMES)
	var sight_layer: int = (rig.get_sight_cover().get_parent() as CanvasLayer).layer
	var coins: Array[Node] = level.get_node(^"Coins").get_children()
	var above: bool = not coins.is_empty()
	var colours: bool = not coins.is_empty()
	var palette: LevelPalette = level.palette
	for coin: Node in coins:
		var layer: CanvasLayer = coin.get_node(^"GlintLayer") as CanvasLayer
		var glint: CoinGlint = coin.get_node(GLINT) as CoinGlint
		above = above and layer.layer > sight_layer and layer.follow_viewport_enabled
		colours = colours and glint.star_color == palette.pick(&"lightning") \
				and glint.halo_color == palette.pick(&"lightning", glint.halo_alpha)
	var count: int = coins.size()
	level.queue_free()
	await physics_frame
	await physics_frame
	return report(above and colours, "%d coins' glints above the sight's layer %d, following the camera: %s; "
			% [count, sight_layer, above] + "in the gold palette's yellow, star and halo: %s" % colours)


func _it_flashes_at_the_coin_and_goes_out() -> bool:
	var coin: Coin = COIN_SCENE.instantiate() as Coin
	coin.position = LONE_COIN_AT
	root.add_child(coin)
	var glint: CoinGlint = coin.get_node(GLINT) as CoinGlint
	var longest: int = ceili(glint.gap.y * Engine.physics_ticks_per_second) + SLACK_FRAMES
	var lit: bool = await wait_until(func() -> bool: return glint.visible, longest)
	var at_coin: bool = glint.global_position.is_equal_approx(coin.global_position + glint.offset)
	await wait_frames(ceili(glint.flash_time * Engine.physics_ticks_per_second / 2.0))
	var grown: bool = glint.visible and glint.scale.x > 0.5
	var flash: int = ceili(glint.flash_time * Engine.physics_ticks_per_second) + SLACK_FRAMES
	var out: bool = await wait_until(func() -> bool: return not glint.visible, flash)
	coin.queue_free()
	return report(lit and at_coin and grown and out, "It flashes %s at the coin's place %s, grows %s, goes out %s"
			% [lit, at_coin, grown, out])
