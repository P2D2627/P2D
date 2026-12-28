# Checks the coins' glint: in level 3 it is drawn above the mazes' dark in the level's own colours; a coin's glint
# flashes at the coin's place, grows and goes out again.
extends "res://tests/support/player_test.gd"

const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")
const PathCover := preload("res://scenes/others/path_cover/path_cover.gd")
const COIN_SCENE: PackedScene = preload("res://scenes/objects/coins/coin.tscn")
const LIT_PATH: String = "res://scenes/levels/greed/level3_lit.tscn"
const GLINT: NodePath = ^"GlintLayer/Glint"
## Where the lone coin is put, away from everything.
const LONE_COIN_AT: Vector2 = Vector2(500.0, 300.0)
## Frames for the rig to set up.
const READY_FRAMES: int = 30
## Frames past the glint's longest wait and its flash, at 60 per second.
const SLACK_FRAMES: int = 10
const QUICK_GAP: Vector2 = Vector2(0.1, 0.2)
const LONG_FLASH: float = 4.0
const WATCHED_FRAMES: int = 60
const NOT_TOUCHING_TILES: float = 3.0
const NEAR_TILES: float = 7.0
const FAR_TILES: float = 100.0


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	var results: Array[bool] = []
	results.append(await _in_level_3_it_shines_above_the_dark_in_its_colours())
	results.append(await _it_flashes_at_the_coin_and_goes_out())
	results.append(await _it_shines_only_in_a_stretch_that_shows())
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


func _it_shines_only_in_a_stretch_that_shows() -> bool:
	(root.get_node(^"/root/GameState") as GameProgress).reset()
	var level: Level = (load(LIT_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	level.player.god_mode = true
	await wait_frames(READY_FRAMES)
	var cover: PathCover = level.get_path_cover()
	var rocks: RockMap = RockMap.new(level.get_rock_tiles())
	var walled_in: int = 0
	for coin: Node in level.get_node(^"Coins").get_children():
		walled_in += int(level.stretches.label_at(rocks.cell_at((coin as Coin).global_position) - rocks.origin) == 0)
	var his: Vector2i = rocks.cell_at(level.get_man_body().global_position) - rocks.origin
	var near: CoinGlint = _drop_a_coin(level, _a_floor(level, rocks, his, 1.0, NOT_TOUCHING_TILES, NEAR_TILES))
	var hidden_floor: Vector2 = _a_floor(level, rocks, his, 0.0, FAR_TILES, INF)
	var hidden: CoinGlint = _drop_a_coin(level, hidden_floor)
	var near_shone: bool = false
	var hidden_shone: bool = false
	for _frame: int in WATCHED_FRAMES:
		await physics_frame
		near_shone = near_shone or (near.visible and near.modulate.a == 1.0)
		hidden_shone = hidden_shone or hidden.visible
	var home: Vector2 = level.player.global_position
	level.player.global_position = hidden_floor - Vector2(NOT_TOUCHING_TILES * rocks.tiles.tile_set.tile_size.x, 0.0)
	var shone_when_near: bool = await wait_until(func() -> bool: return hidden.visible and hidden.modulate.a == 1.0, WATCHED_FRAMES)
	level.player.global_position = home
	await wait_frames(2)
	var went_dark: bool = hidden.modulate.a == 0.0 and cover.amount_at((hidden.coin as Node2D).global_position) == 0.0
	level.queue_free()
	await physics_frame
	await physics_frame
	return report(walled_in == 0 and near_shone and not hidden_shone and shone_when_near and went_dark,
			"level 3's coins in the rock %d; near him one shines %s, in the black %s, once he comes near %s, and goes dark with its stretch %s"
			% [walled_in, near_shone, hidden_shone, shone_when_near, went_dark])


func _drop_a_coin(level: Level, at: Vector2) -> CoinGlint:
	var coin: Coin = COIN_SCENE.instantiate() as Coin
	var glint: CoinGlint = coin.get_node(GLINT) as CoinGlint
	glint.gap = QUICK_GAP
	glint.flash_time = LONG_FLASH
	coin.position = at
	level.add_child(coin)
	return glint


func _a_floor(level: Level, rocks: RockMap, his: Vector2i, amount: float, nearest: float, farthest: float) -> Vector2:
	for y: int in level.stretches.size.y - 1:
		for x: int in level.stretches.size.x:
			var cell: Vector2i = Vector2i(x, y)
			var away: float = Vector2(cell - his).length()
			var label: int = level.stretches.label_at(cell)
			if label > 0 and away >= nearest and away <= farthest and level.get_path_cover().amount_of(label) == amount \
					and level.stretches.label_at(cell + Vector2i.DOWN) == 0 and level.stretches.label_at(cell + Vector2i.LEFT * int(NOT_TOUCHING_TILES)) == label:
				return rocks.tiles.to_global(rocks.tiles.map_to_local(cell + rocks.origin))
	return Vector2.INF
