extends CanvasLayer

## What the music does, written on the screen, for testing.

const ABOVE_ALL: int = 90
const PLACE: Vector2 = Vector2(32.0, 900.0)
const FONT_SIZE: int = 28

var _label: Label = Label.new()


func _init() -> void:
	layer = ABOVE_ALL
	_label.position = PLACE
	_label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	add_child(_label)


func show_music(player: MusicPlayer) -> void:
	var deck: MusicDeck = player.get_deck()
	if deck == null:
		_label.text = "No music"
		return
	var area: MusicArea = player.get_area()
	_label.text = "Bar %d  Beat %d  (%.2f BPM)\nArea: %s\nStems: %s\nEvents: %s" % [
		deck.clock.bar(), deck.clock.beat_in_bar(), deck.song.bpm,
		String(area.name) if area != null else "none, fading out",
		", ".join(deck.playing_names()), ", ".join(player.get_events())]
