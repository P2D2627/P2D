extends AudioStreamPlayer

## A click on each beat of the music, made in code, to hear whether the clock is in time.

const RATE: int = 22050
const LENGTH: float = 0.04
const BAR_PITCH: float = 1760.0
const BEAT_PITCH: float = 880.0
const DECAY: float = 90.0
const PEAK: float = 12000.0

var _bar_click: AudioStreamWAV = _make(BAR_PITCH)
var _beat_click: AudioStreamWAV = _make(BEAT_PITCH)


func click(on_the_bar: bool) -> void:
	stream = _bar_click if on_the_bar else _beat_click
	play()


static func _make(pitch: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var count: int = int(LENGTH * RATE)
	data.resize(count * 2)
	for index: int in count:
		var at: float = float(index) / RATE
		data.encode_s16(index * 2, int(PEAK * exp(-DECAY * at) * sin(TAU * pitch * at)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
