# The game's own piano pieces, written and rendered by assets/audio/make_sounds.py.
class_name Songs
extends RefCounted

const SONGS: Array[Dictionary] = [
	{"name": "Morning Porch", "file": &"morning_porch"},
	{"name": "Rainy Window", "file": &"rainy_window"},
	{"name": "Lamp Left On", "file": &"lamp_left_on"},
	{"name": "Sunday Pancakes", "file": &"sunday_pancakes"},
]


static func stream(index: int) -> AudioStreamWAV:
	return Sfx.stream(SONGS[index].file)
