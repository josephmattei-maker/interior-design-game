# The game's own tunes for the piano, the record player and the speaker. Each song is a tempo, a
# melody of "note:beats" and one chord for every bar.
class_name Songs
extends RefCounted

const SONGS: Array[Dictionary] = [
	{"name": "Morning Porch", "bpm": 104, "beats": 4,
		"chords": ["C", "Am", "F", "G", "C", "Am", "F", "C"],
		"melody": "E4:1 G4:1 C5:1.5 B4:.5 A4:1 E4:1 C4:2 F4:1 A4:1 C5:1 A4:1 G4:3 -:1 E4:1 G4:1 C5:1.5 D5:.5 E5:1 C5:1 A4:2 F4:1 G4:1 A4:1 B4:1 C5:4"},
	{"name": "Rainy Window", "bpm": 72, "beats": 4,
		"chords": ["Am", "F", "C", "G", "Am", "F", "Em", "Am"],
		"melody": "A4:1.5 B4:.5 C5:2 A4:1 G4:1 F4:2 E4:1 G4:1 C5:1.5 B4:.5 B4:1 A4:1 G4:2 A4:1 C5:1 E5:2 D5:1 C5:1 A4:2 B4:1 G4:1 E4:1 G4:1 A4:4"},
	{"name": "Waltz for the New House", "bpm": 132, "beats": 3,
		"chords": ["C", "F", "G", "C", "Am", "Dm", "G", "C"],
		"melody": "G4:1 C5:1 E5:1 F5:2 C5:1 D5:1 B4:1 G4:1 E5:3 C5:1 B4:1 A4:1 F4:1 A4:1 D5:1 B4:2 D5:1 C5:3"},
	{"name": "Up the Little Stairs", "bpm": 138, "beats": 4,
		"chords": ["C", "G", "Am", "F", "C", "G", "F", "C"],
		"melody": "C4:.5 D4:.5 E4:.5 G4:.5 C5:1 G4:1 D4:.5 E4:.5 G4:.5 B4:.5 D5:1 B4:1 E4:.5 A4:.5 C5:.5 E5:.5 A4:1 C5:1 F4:.5 A4:.5 C5:.5 F5:.5 A4:2 G4:.5 C5:.5 E5:.5 G5:.5 E5:1 C5:1 D5:.5 B4:.5 G4:.5 B4:.5 D5:2 F5:.5 E5:.5 D5:.5 C5:.5 A4:1 B4:1 C5:4"},
	{"name": "Night Lights", "bpm": 60, "beats": 4,
		"chords": ["F", "C", "Dm", "Am", "F", "C", "G", "C"],
		"melody": "A4:2 C5:2 G4:3 E4:1 F4:2 A4:1 D5:1 C5:4 A4:1 C5:1 F5:2 E5:2 C5:2 D5:2 B4:2 C5:4"},
]
const CHORDS: Dictionary[String, Array] = {
	"C": ["C3", "E3", "G3"], "Am": ["A2", "C3", "E3"], "F": ["F2", "A2", "C3"],
	"G": ["G2", "B2", "D3"], "Dm": ["D3", "F3", "A3"], "Em": ["E3", "G3", "B3"],
}
const STEPS := {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}

static var _made: Dictionary[int, AudioStreamWAV] = {}


static func hz(note: String) -> float:
	return 440.0 * pow(2.0, (STEPS[note[0]] + (int(note.right(1)) - 4) * 12) / 12.0)


## The song as a sound. Made the first time it is asked for.
static func stream(index: int) -> AudioStreamWAV:
	if not _made.has(index):
		_made[index] = Sfx.render(parts(index))
	return _made[index]


static func parts(index: int) -> Array:
	var song: Dictionary = SONGS[index]
	var beat: float = 60.0 / song.bpm
	var found: Array = []
	var at := 0.0
	for token: String in (song.melody as String).split(" "):
		var pair := token.split(":")
		var length := float(pair[1]) * beat
		if pair[0] != "-":
			found.append([Sfx.PLUCK, at, length + 0.5, hz(pair[0]), hz(pair[0]), 0.3])
		at += length
	var bar: float = beat * song.beats
	for i in (song.chords as Array).size():
		var notes: Array = CHORDS[song.chords[i]]
		found.append([Sfx.PLUCK, i * bar, bar, hz(notes[0]), hz(notes[0]), 0.2])
		for step in range(1, song.beats):
			for note: String in notes.slice(1):
				found.append([Sfx.PLUCK, i * bar + step * beat, beat * 1.3, hz(note), hz(note), 0.07])
	return found
