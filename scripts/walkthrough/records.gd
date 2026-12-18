# The records a music player can play, made by assets/audio/make_audio.py.
class_name Records
extends RefCounted

const FOLDER := "res://assets/audio/music/%s.wav"
## Waiting for Joseph to say which of the new tunes go here; with none, players cannot be used.
const ALL: Array[Dictionary] = []


static func stream(index: int) -> AudioStreamWAV:
	return load(FOLDER % ALL[index].file)
