# Checks the music in level 1 itself, through the main scene: the pause menu, a dog's chase and a death.
# --headless --path Projeto --script res://tests/test_music_in_level.gd
extends "res://tests/support/map_test.gd"

const SCENE_PATH: String = "user://test_music_level.tscn"
const SCENE: String = '''[gd_scene format=3]
[ext_resource type="PackedScene" path="res://scenes/levels/lust/level1.tscn" id="level"]
[ext_resource type="Resource" path="res://scenes/others/music/music_room_song.tres" id="song"]
[ext_resource type="Script" path="res://scenes/others/music/music_area.gd" id="area"]
[ext_resource type="Script" path="res://scenes/others/music/music_event_rule.gd" id="rule"]
[ext_resource type="Script" path="res://scenes/others/music/music_chase_event.gd" id="chase"]
[ext_resource type="Script" path="res://scenes/others/music/music_player.gd" id="player"]
[sub_resource type="RectangleShape2D" id="shape"]
size = Vector2(100000, 100000)
[sub_resource type="Resource" id="chase_rule"]
script = ExtResource("rule")
event = &"chase"
adds = PackedStringArray("Drums")
removes = PackedStringArray("Piano")
[node name="Level1" instance=ExtResource("level")]
[node name="MusicArea" type="Area2D" parent="."]
script = ExtResource("area")
song = ExtResource("song")
event_rules = Array[ExtResource("rule")]([SubResource("chase_rule")])
playing = PackedStringArray("Piano", "Bass")
[node name="Shape" type="CollisionShape2D" parent="MusicArea"]
shape = SubResource("shape")
[node name="Chase" type="Node" parent="."]
script = ExtResource("chase")
hold_time = 0.5
event = &"chase"
[node name="MusicPlayer" type="Node" parent="."]
script = ExtResource("player")
'''
const FRAME_MSEC: int = 16
## Real time for the music to play on for, in ms.
const PLAY_MSEC: int = 500
const PAUSE_MSEC: int = 400


func _initialize() -> void:
	await process_frame
	var entry := LevelEntry.new()
	entry.title = "Level"
	entry.scene = _level_with_music()
	var main: Node = await new_main([entry] as Array[LevelEntry])
	main.call(&"_play_level", 0, 0)
	await wait_for_the_change(main)
	await play_through_the_opening(main)
	var results: Array[bool] = []
	results.append(await _the_pause_menu_holds_the_song(main))
	results.append(await _a_chase_is_an_event(main))
	results.append(await _a_death_starts_the_song_over(main))
	main.queue_free()
	await wait_for_the_sounds_to_stop()
	await finish(results)


func _the_pause_menu_holds_the_song(main: Node) -> bool:
	await _play_for(PLAY_MSEC)
	var deck: MusicDeck = _music(main).get_deck()
	if deck == null:
		return report(false, "Level 1 with an area round the man plays its song")
	main.call(&"_pause")
	await _play_for(100)
	var held_at: float = deck.position()
	await _play_for(PAUSE_MSEC)
	var moved: float = absf(deck.position() - held_at)
	main.call(&"_resume")
	await _play_for(PLAY_MSEC)
	var went_on: float = deck.position() - held_at
	return report(moved < 0.05 and went_on > 0.3 and went_on < 1.0,
			"The pause menu holds the song (moved %.3f s), and it goes on from there (%.2f s)" % [moved, went_on])


func _a_chase_is_an_event(main: Node) -> bool:
	var level: Level = level_in(main) as Level
	var before: bool = _music(main).get_events().has(&"chase")
	var dog: Demon = null
	for node: Node in level.find_children("*", "CharacterBody2D", true, false):
		if node is Demon:
			dog = node as Demon
			break
	# Its own logic would end the chase at once, with the man so far away.
	dog.process_mode = Node.PROCESS_MODE_DISABLED
	dog.change_state(Demon.State.CHASE)
	await _play_for(200)
	var on: bool = _music(main).get_events().has(&"chase")
	var stems: PackedStringArray = _music(main).get_deck().playing_names()
	dog.change_state(Demon.State.IDLE)
	await _play_for(200)
	var held: bool = _music(main).get_events().has(&"chase")
	await _play_for(700)
	var off: bool = not _music(main).get_events().has(&"chase")
	return report(not before and on and held and off and stems == PackedStringArray(["Bass", "Drums"]),
			"A dog that chases brings its stems (%s), holds them a while after (%s) and lets go (%s)" % [stems, held, off])


func _a_death_starts_the_song_over(main: Node) -> bool:
	var old: MusicPlayer = _music(main)
	var before: float = old.get_deck().position()
	var level: Level = level_in(main) as Level
	level.player.die()
	var from: int = Time.get_ticks_msec()
	while (is_instance_valid(old) or _music(main) == null or _music(main).get_deck() == null) and Time.get_ticks_msec() - from < 15000:
		await _frame()
	var music: MusicPlayer = _music(main)
	var after: float = music.get_deck().position() if music != null and music.get_deck() != null else -1.0
	return report(before > 1.0 and after >= 0.0 and after < 0.15,
			"The song is at %.2f s when he dies and at %.3f s in the new copy of the level" % [before, after])


## Level 1 with music, as a scene that inherits it, so nothing of the level is written again.
func _level_with_music() -> PackedScene:
	var file: FileAccess = FileAccess.open(SCENE_PATH, FileAccess.WRITE)
	file.store_string(SCENE)
	file.close()
	var scene: PackedScene = load(SCENE_PATH) as PackedScene
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCENE_PATH))
	return scene


func _music(main: Node) -> MusicPlayer:
	var level: Node = level_in(main)
	for node: Node in get_nodes_in_group(MusicPlayer.GROUP):
		if level != null and level.is_ancestor_of(node):
			return node as MusicPlayer
	return null


func _frame() -> void:
	var from: int = Time.get_ticks_msec()
	await process_frame
	OS.delay_msec(maxi(FRAME_MSEC - (Time.get_ticks_msec() - from), 0))


func _play_for(msec: int) -> void:
	var until: int = Time.get_ticks_msec() + msec
	while Time.get_ticks_msec() < until:
		await _frame()
