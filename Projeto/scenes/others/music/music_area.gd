@tool
class_name MusicArea
extends Area2D

## A part of a level with its own music, made of rectangle shapes: the stems of a song that play there.

const GROUP: StringName = &"music_areas"
const STEM_PREFIX: String = "stems/"
const EDGE_WIDTH: float = 6.0
const FONT_SIZE: int = 48
const FILL_ALPHA: float = 0.12

@export var song: MusicSong:
	set(value):
		if song != null and song.changed.is_connected(_on_song_changed):
			song.changed.disconnect(_on_song_changed)
		song = value
		if song != null:
			song.changed.connect(_on_song_changed)
		_on_song_changed()
## On: coming in here, the stems that change fade over Fade Time. Off: they switch on the bar.
@export var crossfade: bool = true
## Also how long the music takes to go quiet when he leaves for a place with no area.
@export_range(0.0, 10.0, 0.05, "suffix:s") var fade_time: float = 1.5
## What events do here, the first one winning; they go before the song's own rules.
@export var event_rules: Array[MusicEventRule] = []:
	set(value):
		event_rules = value
		_name_the_stems_to_the_rules()
## Its colour in the editor.
@export var color: Color = Color(0.8, 0.4, 1.0):
	set(value):
		color = value
		queue_redraw()
## The stems that play here, set by the boxes under Stems.
@export_storage var playing: PackedStringArray = PackedStringArray()

var _rects: Array[Rect2] = []
## In the editor, what the drawing was made from.
var _drawn_from: String = ""


func _enter_tree() -> void:
	add_to_group(GROUP)
	# Only its shapes are read: nothing has to touch it.
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = false


func _ready() -> void:
	set_process(Engine.is_editor_hint())


func _process(_delta: float) -> void:
	var from: String = "%s%s%s" % [CameraZone.read_rects(self), name, playing]
	if from != _drawn_from:
		_drawn_from = from
		queue_redraw()
		update_configuration_warnings()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	draw_set_transform_matrix(global_transform.affine_inverse())
	for rect: Rect2 in CameraZone.read_rects(self):
		draw_rect(rect, Color(color, FILL_ALPHA))
		draw_rect(rect, color, false, EDGE_WIDTH)
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(FONT_SIZE, FONT_SIZE) * 0.5
				+ Vector2(0.0, FONT_SIZE), "%s: %s" % [name, ", ".join(playing)],
				HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - FONT_SIZE, FONT_SIZE, color)


func _get_property_list() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if song != null:
		for stem_name: String in song.stem_names():
			list.append({"name": STEM_PREFIX + stem_name, "type": TYPE_BOOL, "usage": PROPERTY_USAGE_EDITOR})
	return list


func _get(property: StringName) -> Variant:
	if not property.begins_with(STEM_PREFIX):
		return null
	return playing.has(property.trim_prefix(STEM_PREFIX))


func _set(property: StringName, value: Variant) -> bool:
	if not property.begins_with(STEM_PREFIX):
		return false
	set_playing(property.trim_prefix(STEM_PREFIX), value as bool)
	return true


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if song == null:
		warnings.append("Choose a Song, or this area is as silent as no area.")
	else:
		warnings.append_array(song.problems())
		for stem_name: String in playing:
			if not song.stem_names().has(stem_name):
				warnings.append("The song has no stem called %s any more." % stem_name)
	if CameraZone.read_rects(self).is_empty():
		warnings.append("Add a CollisionShape2D with a RectangleShape2D, not rotated.")
	return warnings


func set_playing(stem_name: String, plays: bool) -> void:
	var stems: PackedStringArray = playing.duplicate()
	var at: int = stems.find(stem_name)
	if plays and at < 0:
		stems.append(stem_name)
	elif not plays and at >= 0:
		stems.remove_at(at)
	playing = stems


func has_point(point: Vector2) -> bool:
	for rect: Rect2 in _get_rects():
		if rect.has_point(point):
			return true
	return false


## The total area, in px².
func get_area() -> float:
	var total: float = 0.0
	for rect: Rect2 in _get_rects():
		total += rect.get_area()
	return total


## The rule for event here: this area's own, or else the song's; null if none.
func rule_for(event: StringName) -> MusicEventRule:
	for rule: MusicEventRule in _rules():
		if rule.event == event:
			return rule
	return null


## The stems to play here with those events on: Playing, changed by their rules, the first winning.
func stems_with(events: Array[StringName]) -> PackedStringArray:
	var stems: PackedStringArray = playing.duplicate()
	var rules: Array[MusicEventRule] = _rules()
	rules.reverse()
	for rule: MusicEventRule in rules:
		if not events.has(rule.event) or rule_for(rule.event) != rule:
			continue
		for stem_name: String in rule.adds:
			if not stems.has(stem_name):
				stems.append(stem_name)
		for stem_name: String in rule.removes:
			if stems.has(stem_name):
				stems.remove_at(stems.find(stem_name))
	return stems


## This area's rules, then the song's.
func _rules() -> Array[MusicEventRule]:
	var rules: Array[MusicEventRule] = []
	for rule: MusicEventRule in event_rules + (song.event_rules if song != null else []):
		if rule != null:
			rules.append(rule)
	return rules


## Read once in the game, where areas do not move.
func _get_rects() -> Array[Rect2]:
	if _rects.is_empty() or Engine.is_editor_hint():
		_rects = CameraZone.read_rects(self)
	return _rects


func _on_song_changed() -> void:
	_name_the_stems_to_the_rules()
	if Engine.is_editor_hint():
		notify_property_list_changed()
		update_configuration_warnings()


func _name_the_stems_to_the_rules() -> void:
	for rule: MusicEventRule in event_rules:
		if rule != null:
			rule.set_stem_names(song.stem_names() if song != null else PackedStringArray())
