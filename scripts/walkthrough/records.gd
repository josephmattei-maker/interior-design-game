# The records a music player can play, made by assets/audio/make_music.py.
class_name Records
extends RefCounted

const FOLDER := "res://assets/audio/music/%s.wav"
const ALL: Array[Dictionary] = [
	{"name": "Night Shift  ·  trap", "file": &"night_shift"},
	{"name": "Concrete  ·  boom bap", "file": &"concrete"},
	{"name": "Redline  ·  phonk", "file": &"redline"},
	{"name": "After Hours  ·  synthwave", "file": &"after_hours"},
]


static func stream(index: int) -> AudioStreamWAV:
	return load(FOLDER % ALL[index].file)
