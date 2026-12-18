# The walking mode's sounds, made by assets/audio/make_sounds.py. Most have several takes, and
# each play picks one and shifts its pitch and level a little, so none repeats exactly.
class_name Sfx
extends RefCounted

const FOLDER := "res://assets/audio/walk/%s.wav"
const TAKES: Dictionary[StringName, int] = {
	&"switch": 4, &"door_open": 4, &"door_close": 4, &"cue": 4, &"clack": 4, &"pocket": 4,
}
const PITCH_SPREAD := 1.06
const VOLUME_SPREAD_DB := 2.0

static var _made: Dictionary[StringName, AudioStream] = {}


static func stream(sound: StringName) -> AudioStream:
	if not _made.has(sound):
		if not TAKES.has(sound):
			# Jingles stay in tune; the fire is one long loop.
			_made[sound] = load(FOLDER % sound)
		else:
			var picker := AudioStreamRandomizer.new()
			picker.random_pitch = PITCH_SPREAD
			picker.random_volume_offset_db = VOLUME_SPREAD_DB
			for take in TAKES[sound]:
				picker.add_stream(-1, load(FOLDER % ("%s_%d" % [sound, take + 1])))
			_made[sound] = picker
	return _made[sound]
