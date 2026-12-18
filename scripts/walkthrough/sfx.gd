# The walking mode's sounds, made by assets/audio/make_sounds.py.
class_name Sfx
extends RefCounted

const FOLDER := "res://assets/audio/walk/%s.wav"


static func stream(sound: StringName) -> AudioStreamWAV:
	return load(FOLDER % sound)
