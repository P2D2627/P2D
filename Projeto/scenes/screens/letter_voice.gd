class_name LetterVoice
extends AudioStreamPlayer

signal said(pitch: float)

const Synth := preload("res://scenes/screens/menu_sound_synth.gd")
const SEMITONES_PER_OCTAVE: float = 12.0
const LETTER_STEPS: int = 5

@export var letter_stream: AudioStream
@export var pitches: Dictionary[String, float] = {}
@export_range(0.3, 3.0, 0.05) var player_pitch: float = 0.8
@export_range(0.3, 3.0, 0.05) var default_pitch: float = 1.0
@export_range(0.0, 6.0, 0.25, "suffix:semitones") var letter_spread: float = 1.5
@export_range(0.0, 0.3, 0.005, "suffix:s") var letter_gap: float = 0.06

static var _made: AudioStream

var speaker_pitch: float = 1.0

var _since_last: float = INF


func _ready() -> void:
	if letter_stream == null:
		if _made == null:
			_made = Synth.letter()
		letter_stream = _made
	stream = letter_stream


func _process(delta: float) -> void:
	_since_last += delta


func speak_as(speaker: String, is_player: bool) -> void:
	speaker_pitch = player_pitch if is_player else pitches.get(speaker, default_pitch)
	_since_last = INF


func say(letter: String) -> void:
	if _since_last < letter_gap:
		return
	_since_last = 0.0
	pitch_scale = pitch_for(letter)
	play()
	said.emit(pitch_scale)


func pitch_for(letter: String) -> float:
	var step: int = letter.to_lower().unicode_at(0) % LETTER_STEPS
	var share: float = 2.0 * step / float(LETTER_STEPS - 1) - 1.0
	return speaker_pitch * pow(2.0, share * letter_spread / SEMITONES_PER_OCTAVE)
