# Every sound effect: its takes and its level. Each play picks a take and shifts its pitch and
# loudness a little, so none repeats exactly. The files come from assets/audio/make_audio.py.
class_name Sfx
extends RefCounted

const FOLDER := "res://assets/audio/sfx/%s.wav"
## Sounds with numbered files (step_1, step_2 ...). The rest are one file.
const TAKES: Dictionary[StringName, int] = {
	&"step": 12, &"door_open": 3, &"door_close": 3,
	&"thud": 3, &"switch": 3,
}
## How loud each one plays, in decibels.
const VOLUME_DB: Dictionary[StringName, float] = {
	&"step": -14.0, &"door_open": -6.0, &"door_close": -9.0,
	&"ui_tick": -16.0, &"ui_select": -14.0, &"refused": -9.0,
	&"thud": -10.0, &"gold": -10.0, &"level_up": -8.0, &"switch": -8.0, &"fire": 0.0,
}
const PITCH_SPREAD := 1.06
const VOLUME_SPREAD_DB := 1.5

static var _made: Dictionary[StringName, AudioStream] = {}


static func stream(sound: StringName) -> AudioStream:
	if not _made.has(sound):
		var picker := AudioStreamRandomizer.new()
		picker.random_pitch = PITCH_SPREAD
		picker.random_volume_offset_db = VOLUME_SPREAD_DB
		if TAKES.has(sound):
			for take in TAKES[sound]:
				picker.add_stream(-1, load(FOLDER % ("%s_%d" % [sound, take + 1])))
		else:
			picker.add_stream(-1, load(FOLDER % sound))
		_made[sound] = picker
	return _made[sound]


## Makes a long file (music, room tone) start over when it ends.
static func looped(path: String) -> AudioStreamWAV:
	var made: AudioStreamWAV = load(path)
	made.loop_mode = AudioStreamWAV.LOOP_FORWARD
	made.loop_end = int(made.get_length() * made.mix_rate)
	return made
