@tool
class_name MusicSong
extends Resource

## A piece of music in stems, always in 4/4, with the tempo its clock counts by.

const TempoFinder := preload("res://scenes/others/music/tempo_finder.gd")
## How much the lengths of two stems may differ, in s, and still loop together.
const LENGTH_TOLERANCE: float = 0.01
## How far from a whole number of bars the song may be, in bars.
const BAR_TOLERANCE: float = 0.02

@export var stems: Array[MusicStem] = []:
	set(value):
		stems = value
		_follow_the_stems()
## The tempo, the one of the FL Studio project.
@export_range(30.0, 300.0, 0.01, "suffix:BPM") var bpm: float = 120.0:
	set(value):
		bpm = value
		emit_changed()
## Listens to the stems and sets Bpm. It may take a tempo for its half or its double.
@export_tool_button("Find BPM", "AudioStreamPlayer") var find_bpm_button: Callable = _on_find_bpm
## What events do to this song in every area; an area's own rule for an event goes first.
@export var event_rules: Array[MusicEventRule] = []:
	set(value):
		event_rules = value
		_name_the_stems_to_the_rules()


## The stems' names, in order, the unnamed left out.
func stem_names() -> PackedStringArray:
	var names := PackedStringArray()
	for stem: MusicStem in stems:
		if stem != null and not stem.name.is_empty():
			names.append(stem.name)
	return names


## The length of a beat and of a bar, in s.
func beat_length() -> float:
	return 60.0 / maxf(bpm, 1.0)


func bar_length() -> float:
	return beat_length() * MusicClock.BEATS_PER_BAR


## The length of the longest stem, in s.
func length() -> float:
	var longest: float = 0.0
	for stem: MusicStem in stems:
		if stem != null and stem.stream != null:
			longest = maxf(longest, stem.stream.get_length())
	return longest


## The tempo heard in the stems, or 0 if there is no beat to hear.
func find_bpm() -> float:
	var streams: Array[AudioStream] = []
	for stem: MusicStem in stems:
		if stem != null and stem.stream != null:
			streams.append(stem.stream)
	return TempoFinder.find(streams)


## What would keep the song from playing in time, in words, for the Inspector and the log.
func problems() -> PackedStringArray:
	var found := PackedStringArray()
	if stems.is_empty():
		found.append("The song has no stems.")
	var seen: Dictionary[String, bool] = {}
	var longest: float = length()
	for index: int in stems.size():
		var stem: MusicStem = stems[index]
		if stem == null or stem.stream == null or stem.name.is_empty():
			found.append("Stem %d needs a name and a file." % index)
			continue
		if seen.has(stem.name):
			found.append("Two stems are called %s." % stem.name)
		seen[stem.name] = true
		if not stem.stream is AudioStreamOggVorbis:
			# Godot reads a WAV one sample past its loop, and an MP3 has silence at its ends.
			found.append("%s is not an OGG, so it clicks or gaps each time it loops." % stem.name)
		if longest - stem.stream.get_length() > LENGTH_TOLERANCE:
			found.append("%s is %.2f s long and the longest stem %.2f s: they drift apart when they loop."
					% [stem.name, stem.stream.get_length(), longest])
	var bars: float = longest / bar_length()
	if longest > 0.0 and absf(bars - roundf(bars)) > BAR_TOLERANCE:
		found.append("At %.2f BPM the song is %.2f bars long, not a whole number: check the BPM and the export."
				% [bpm, bars])
	return found


func _follow_the_stems() -> void:
	for stem: MusicStem in stems:
		if stem != null and not stem.changed.is_connected(_on_stem_changed):
			stem.changed.connect(_on_stem_changed)
	_on_stem_changed()


func _on_stem_changed() -> void:
	_name_the_stems_to_the_rules()
	emit_changed()


func _name_the_stems_to_the_rules() -> void:
	for rule: MusicEventRule in event_rules:
		if rule != null:
			rule.set_stem_names(stem_names())


## In the editor, through its undo, so the file is marked to be saved.
func _on_find_bpm() -> void:
	var found: float = find_bpm()
	if found <= 0.0:
		push_warning("Find BPM: no clear beat in the stems, so Bpm stays at %.2f." % bpm)
		return
	print("Find BPM: %.2f BPM" % found)
	if not Engine.has_singleton("EditorInterface"):
		bpm = found
		return
	var undo: Object = Engine.get_singleton("EditorInterface").call("get_editor_undo_redo")
	undo.call("create_action", "Find BPM")
	undo.call("add_do_property", self, &"bpm", found)
	undo.call("add_undo_property", self, &"bpm", bpm)
	undo.call("commit_action")
	notify_property_list_changed()
