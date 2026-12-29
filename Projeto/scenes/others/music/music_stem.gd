@tool
class_name MusicStem
extends Resource

## One stem of a song: a part exported on its own, as the piano or the drums.

## What the areas and the events call it.
@export var name: String = "":
	set(value):
		name = value
		emit_changed()
## The file. All the stems of a song start together and have the same length.
@export var stream: AudioStream:
	set(value):
		stream = value
		emit_changed()
@export_range(-40.0, 12.0, 0.1, "suffix:dB") var volume_db: float = 0.0


## The file, set to loop: itself if it already does, else a copy, so no import option matters.
func looping_stream() -> AudioStream:
	if stream is AudioStreamOggVorbis and not (stream as AudioStreamOggVorbis).loop:
		var ogg := stream.duplicate() as AudioStreamOggVorbis
		ogg.loop = true
		ogg.loop_offset = 0.0
		return ogg
	if stream is AudioStreamMP3 and not (stream as AudioStreamMP3).loop:
		var mp3 := stream.duplicate() as AudioStreamMP3
		mp3.loop = true
		mp3.loop_offset = 0.0
		return mp3
	if stream is AudioStreamWAV and (stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_DISABLED:
		var wav := stream.duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
		return wav
	return stream
