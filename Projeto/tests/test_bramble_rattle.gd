# Checks the brambles' rattle: a gust rattles the strip nearest the man, after its delay, once,
# and shakes every strip within hearing: their sway runs faster for a while, then as before.
extends "res://tests/support/base_test.gd"

const RATTLE_SCENE: PackedScene = preload("res://scenes/others/ambience/bramble_rattle.tscn")
const SPIKES_SCENE: PackedScene = preload("res://scenes/objects/traps/lethal_spikes.tscn")
const LAYER_SCENE: PackedScene = preload("res://scenes/others/ambience/ambience_layer.tscn")
const AMBIENCE_PATH: String = "res://scenes/levels/lust/lust_ambience.tscn"
const TILE: float = 48.0
## Two strips, 2 tiles wide: one near the man, one far, both within hearing.
const NEAR_STRIP: Vector2 = Vector2(400.0, 0.0)
const FAR_STRIP: Vector2 = Vector2(-700.0, 0.0)
const WIDTH_TILES: int = 2
## Where the man is heard from, and where he goes out of hearing of both.
const EAR_AT: Vector2 = Vector2(0.0, -40.0)
const EAR_AWAY: Vector2 = Vector2(0.0, -5000.0)
## The length of a frame with --fixed-fps 60, and room for rounding in the delay.
const FRAME_TIME: float = 1.0 / 60.0
const DELAY_FRAMES_ROOM: int = 2
## The least share of Gust Speed's extra the sway's speed averages over a gust.
const MIN_AVERAGE_SHARE: float = 0.4

var _rattle: BrambleRattle
var _ear: Node2D
var _layer: AmbienceLayer
var _strips: Array[LethalSpikes] = []


func _initialize() -> void:
	_ear = Node2D.new()
	_ear.position = EAR_AT
	root.add_child(_ear)
	for at: Vector2 in [NEAR_STRIP, FAR_STRIP]:
		var spikes: LethalSpikes = SPIKES_SCENE.instantiate() as LethalSpikes
		spikes.width_tiles = WIDTH_TILES
		spikes.position = at
		root.add_child(spikes)
		_strips.append(spikes)
	_layer = LAYER_SCENE.instantiate() as AmbienceLayer
	_layer.autostart = false
	root.add_child(_layer)
	_rattle = RATTLE_SCENE.instantiate() as BrambleRattle
	_rattle.wind_layer = _layer
	_rattle.emitter.ear = _ear
	root.add_child(_rattle)
	await physics_frame
	var results: Array[bool] = []
	results.append(await _a_gust_rattles_the_nearest_strip_after_the_delay())
	results.append(await _the_gust_shakes_every_strip_in_hearing_faster())
	results.append(_out_of_hearing_nothing_rattles())
	results.append(_every_level_has_the_rattle())
	finish(results)


func _a_gust_rattles_the_nearest_strip_after_the_delay() -> bool:
	var played: Array[int] = [0]
	var counter: Callable = func(_at: Vector2, _side: float) -> void: played[0] += 1
	_rattle.emitter.one_shot_played.connect(counter)
	_layer.sound_played.emit(Vector2.ZERO, 1)
	var delay_frames: int = roundi(_rattle.delay / FRAME_TIME)
	for _i: int in delay_frames - DELAY_FRAMES_ROOM:
		await process_frame
	var early: int = played[0]
	for _i: int in 2 * DELAY_FRAMES_ROOM:
		await process_frame
	var on_time: int = played[0]
	# The point of the near strip's base nearest the man: its left end.
	var expected: Vector2 = NEAR_STRIP - Vector2(WIDTH_TILES * TILE / 2.0, 0.0)
	var at: Vector2 = _rattle.emitter.global_position
	var player: AudioStreamPlayer2D = _rattle.emitter.one_shot_player
	_rattle.emitter.one_shot_played.disconnect(counter)
	return report(early == 0 and on_time == 1 and at.is_equal_approx(expected) and player.playing,
			"Gust: %d rattle(s) before the delay, %d after, from %s (%s expected), playing %s"
			% [early, on_time, at, expected, player.playing])


## Right after the rattle: both strips shake, their sway runs faster than the clock, and it ends.
func _the_gust_shakes_every_strip_in_hearing_faster() -> bool:
	var shaking: int = 0
	var sway_before: Array[float] = []
	for strip: LethalSpikes in _strips:
		if strip.is_gusting():
			shaking += 1
		sway_before.append(strip.get_sway_time())
	var stats: Resource = _strips[0].motion_stats
	var frames: int = ceili(stats.get(&"gust_time") / FRAME_TIME) + DELAY_FRAMES_ROOM
	for _i: int in frames:
		await process_frame
	var fastest: float = 0.0
	var still_shaking: int = 0
	for index: int in _strips.size():
		var strip: LethalSpikes = _strips[index]
		fastest = maxf(fastest, (strip.get_sway_time() - sway_before[index]) / (frames * FRAME_TIME))
		if strip.is_gusting():
			still_shaking += 1
	# Over the whole gust the sway's speed averages between 1 and Gust Speed: well above 1.
	var top: float = float(stats.get(&"gust_speed"))
	var least: float = 1.0 + (top - 1.0) * MIN_AVERAGE_SHARE
	return report(shaking == _strips.size() and still_shaking == 0 and fastest >= least and fastest < top,
			"Shake: %d of %d strips shaking, the sway ran x%.2f the clock (x%.2f to x%.2f expected), %d still after"
			% [shaking, _strips.size(), fastest, least, top, still_shaking])


func _out_of_hearing_nothing_rattles() -> bool:
	_ear.position = EAR_AWAY
	var rattled: bool = _rattle.rattle()
	_ear.position = EAR_AT
	return report(not rattled, "Away: rattled %s with the man %.0f px off" % [rattled, EAR_AWAY.length()])


## Level 2 and 3's ambiences inherit level 1's, so its rattle, tied to its gusts, is in all three.
func _every_level_has_the_rattle() -> bool:
	var ambience: Node = (load(AMBIENCE_PATH) as PackedScene).instantiate()
	var rattle: BrambleRattle = ambience.get_node_or_null(^"BrambleRattle") as BrambleRattle
	var tied: bool = rattle != null and rattle.wind_layer == ambience.get_node_or_null(^"PassingWind")
	ambience.free()
	return report(tied, "Levels: the ambience has a rattle tied to PassingWind: %s" % tied)


## Prints the verdict and what was measured, and hands the verdict back.
func report(passed: bool, what: String) -> bool:
	print("%s: %s" % ["PASS" if passed else "FAIL", what])
	return passed


## Quits with exit code 0 if every case passed, and 1 otherwise.
func finish(results: Array[bool]) -> void:
	quit(1 if results.has(false) else 0)
