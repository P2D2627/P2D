class_name MusicPlayer
extends Node

## A level's music: the stems of the MusicArea the man is in, changed by the MusicEvents, on the bar.
## It belongs to the level, so a death starts the song over with the new copy.

const GROUP: StringName = &"music_players"
const ClockView := preload("res://scenes/others/music/music_clock_view.gd")
const Metronome := preload("res://scenes/others/music/metronome.gd")
## How long before a beat, in s, on top of a frame, the stems open: a mix late would clip the note.
const EARLY: float = 0.015

@export var bus: StringName = &"Music"
## Whose place picks the area, if not the man of the level it is in.
@export var ear: Node2D
@export_group("Testing")
## A click on each beat, higher on the first of the bar.
@export var metronome: bool = false
## The bar, the beat, the area, the stems and the events, written on the screen.
@export var show_clock: bool = false

## The area whose music plays; null for none.
var _area: MusicArea
## The song that plays, and the ones before it on their way out.
var _deck: MusicDeck
var _leaving: Array[MusicDeck] = []
var _areas: Array[MusicArea] = []
var _listeners: Array[MusicEvent] = []
## The events started from code, and those the stems follow now.
var _called: Array[StringName] = []
var _events: Array[StringName] = []
var _metronome: Metronome
var _view: ClockView
var _found: bool = false


func _enter_tree() -> void:
	add_to_group(GROUP)


func _process(delta: float) -> void:
	if not _found:
		_find_the_level()
	if _deck != null:
		_deck.clock.step(_deck.position())
	_follow_the_events(delta)
	_follow_the_man(delta)
	_fade(delta)
	_show_the_clock()


# Every stem at once: see MusicDeck.set_held.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PAUSED and what != NOTIFICATION_UNPAUSED:
		return
	for deck: MusicDeck in _leaving + ([_deck] if _deck != null else []):
		deck.set_held(what == NOTIFICATION_PAUSED)


## For code: turns an event on, until stop_event.
func start_event(event: StringName) -> void:
	if not _called.has(event):
		_called.append(event)


func stop_event(event: StringName) -> void:
	_called.erase(event)


## The area whose music plays, null for none.
func get_area() -> MusicArea:
	return _area


## The song that plays, null for none.
func get_deck() -> MusicDeck:
	return _deck


func get_events() -> Array[StringName]:
	return _events.duplicate()


## The smallest area around point, or null.
func area_at(point: Vector2) -> MusicArea:
	var best: MusicArea = null
	for area: MusicArea in _areas:
		if area.has_point(point) and (best == null or area.get_area() < best.get_area()):
			best = area
	return best


func _find_the_level() -> void:
	_found = true
	var level: Node = owner if owner != null else get_parent()
	for node: Node in get_tree().get_nodes_in_group(Level.GROUP):
		if node.is_ancestor_of(self):
			level = node
	if ear == null and level is Level:
		ear = (level as Level).player
	if ear == null:
		push_warning("MusicPlayer %s: no Ear and no level, so no music." % name)
	var told: Array[MusicSong] = []
	for node: Node in get_tree().get_nodes_in_group(MusicArea.GROUP):
		var area: MusicArea = node as MusicArea
		if area == null or not level.is_ancestor_of(area):
			continue
		if area.song == null:
			push_warning("MusicArea %s: no Song, so no music there." % area.name)
			continue
		_areas.append(area)
		if not told.has(area.song):
			told.append(area.song)
			for problem: String in area.song.problems():
				push_warning("MusicArea %s: %s" % [area.name, problem])
	for node: Node in get_tree().get_nodes_in_group(MusicEvent.GROUP):
		if node is MusicEvent and level.is_ancestor_of(node):
			_listeners.append(node as MusicEvent)


func _follow_the_man(delta: float) -> void:
	var wanted: MusicArea = area_at(ear.global_position) if is_instance_valid(ear) else null
	if wanted == _area:
		return
	# A new song starts on the bar itself; stems that already run open a little before it.
	var new_song: bool = wanted != null and _deck != null and wanted.song != _deck.song
	var lead: float = delta / 2.0 if new_song else EARLY + delta
	if _deck == null or _is_time(MusicEventRule.Timing.NEXT_BAR, lead):
		_enter(wanted)


func _enter(area: MusicArea) -> void:
	var fade_time: float = 0.0
	if area == null:
		fade_time = _area.fade_time
	elif area.crossfade:
		fade_time = area.fade_time
	_area = area
	if area != null and (_deck == null or _deck.song != area.song):
		if _deck != null:
			_deck.play_only(PackedStringArray(), fade_time)
			_leaving.append(_deck)
		_deck = MusicDeck.new(area.song, bus)
		add_child(_deck)
		_deck.start()
		_deck.clock.step(0.0)
	_play_the_stems(fade_time)


func _follow_the_events(delta: float) -> void:
	var on: Array[StringName] = _called.duplicate()
	for listener: MusicEvent in _listeners:
		if not is_instance_valid(listener):
			continue
		listener.step(delta, _deck.clock.bar_length() if _deck != null else 0.0)
		if listener.is_active() and not on.has(listener.event):
			on.append(listener.event)
	for event: StringName in on:
		if not _events.has(event) and _is_time_for(event, delta):
			_events.append(event)
			_play_the_event(event)
	for event: StringName in _events.duplicate():
		if not on.has(event) and _is_time_for(event, delta):
			_events.erase(event)
			_play_the_event(event)


## Whether an event that starts or ends may change the stems now, by its rule in this area.
func _is_time_for(event: StringName, delta: float) -> bool:
	var rule: MusicEventRule = _area.rule_for(event) if _area != null else null
	return rule == null or _is_time(rule.timing, EARLY + delta)


func _is_time(timing: MusicEventRule.Timing, lead: float) -> bool:
	match timing:
		MusicEventRule.Timing.NEXT_BEAT:
			return _deck.clock.new_beat or _deck.clock.time_to_beat() <= lead
		MusicEventRule.Timing.NEXT_BAR:
			return _deck.clock.new_bar or _deck.clock.time_to_bar() <= lead
	return true


func _play_the_event(event: StringName) -> void:
	var rule: MusicEventRule = _area.rule_for(event) if _area != null else null
	if rule != null:
		_play_the_stems(rule.fade_time)


func _play_the_stems(fade_time: float) -> void:
	if _deck != null:
		_deck.play_only(_area.stems_with(_events) if _area != null else PackedStringArray(), fade_time)


func _fade(delta: float) -> void:
	for deck: MusicDeck in _leaving.duplicate():
		deck.fade(delta)
		if not deck.is_sounding():
			_leaving.erase(deck)
			deck.queue_free()
	if _deck == null:
		return
	_deck.fade(delta)
	# Out of every area and quiet: the song is over, and the next area starts its own from the top.
	if _area == null and not _deck.is_sounding():
		_deck.queue_free()
		_deck = null


func _show_the_clock() -> void:
	if metronome and _deck != null and _deck.clock.new_beat:
		if _metronome == null:
			_metronome = Metronome.new()
			_metronome.bus = bus
			add_child(_metronome)
		_metronome.click(_deck.clock.beat_in_bar() == 1)
	if show_clock and _view == null:
		_view = ClockView.new()
		add_child(_view)
	if _view != null:
		_view.visible = show_clock
		_view.show_music(self)
