# Every sound of the walking mode, made here from short recipes so no sound files are needed.
# A recipe is a list of parts: [wave, start, seconds, from Hz, to Hz, loudness].
class_name Sfx
extends RefCounted

const RATE := 16000
enum { SINE, PLUCK, NOISE, SQUARE, BELL }

## For noise, "from" and "to" are how much hiss gets through (0 dull, 1 sharp).
const RECIPES: Dictionary[StringName, Array] = {
	&"click": [[SQUARE, 0.0, 0.03, 1400, 900, 0.25], [NOISE, 0.0, 0.02, 0.6, 0.6, 0.2]],
	&"whoosh": [[NOISE, 0.0, 0.7, 0.05, 0.4, 0.6], [NOISE, 0.25, 0.5, 0.3, 0.05, 0.35]],
	&"crackle": [[NOISE, 0.0, 2.0, 0.04, 0.04, 0.35], [NOISE, 0.2, 0.03, 0.9, 0.9, 0.5],
			[NOISE, 0.55, 0.02, 0.9, 0.9, 0.35], [NOISE, 0.9, 0.04, 0.8, 0.8, 0.5],
			[NOISE, 1.3, 0.02, 0.9, 0.9, 0.4], [NOISE, 1.7, 0.03, 0.9, 0.9, 0.45]],
	&"tv": [[NOISE, 0.0, 0.25, 0.8, 0.8, 0.25], [SQUARE, 0.25, 0.12, 523, 523, 0.12],
			[SQUARE, 0.37, 0.12, 659, 659, 0.12], [SQUARE, 0.49, 0.25, 784, 784, 0.12]],
	&"arcade": [[SQUARE, 0.0, 0.08, 440, 440, 0.15], [SQUARE, 0.08, 0.08, 660, 660, 0.15],
			[SQUARE, 0.16, 0.08, 880, 880, 0.15], [SQUARE, 0.3, 0.25, 300, 900, 0.15],
			[SQUARE, 0.6, 0.1, 990, 990, 0.15], [SQUARE, 0.75, 0.3, 900, 200, 0.15]],
	&"water": [[NOISE, 0.0, 2.0, 0.35, 0.35, 0.45], [SINE, 0.3, 0.1, 600, 900, 0.12],
			[SINE, 0.9, 0.09, 700, 1100, 0.1], [SINE, 1.5, 0.1, 500, 800, 0.12]],
	&"splash": [[NOISE, 0.0, 0.5, 0.5, 0.1, 0.7], [SINE, 0.1, 0.12, 400, 900, 0.2],
			[SINE, 0.3, 0.1, 600, 1200, 0.15], [SINE, 0.45, 0.1, 500, 1000, 0.1]],
	&"flush": [[NOISE, 0.0, 0.3, 0.5, 0.3, 0.3], [NOISE, 0.2, 1.8, 0.3, 0.03, 0.8],
			[SINE, 1.3, 0.6, 220, 80, 0.2]],
	&"bubble": [[SINE, 0.0, 0.08, 300, 600, 0.25], [SINE, 0.15, 0.07, 400, 800, 0.2],
			[SINE, 0.27, 0.09, 250, 550, 0.25], [SINE, 0.45, 0.07, 450, 900, 0.18],
			[SINE, 0.6, 0.08, 320, 700, 0.22], [NOISE, 0.0, 0.8, 0.1, 0.1, 0.2]],
	&"ding": [[BELL, 0.0, 1.2, 1568, 1568, 0.35]],
	&"toast": [[SQUARE, 0.0, 0.04, 200, 200, 0.3], [BELL, 0.9, 0.8, 1976, 1976, 0.3],
			[NOISE, 0.9, 0.08, 0.6, 0.6, 0.4]],
	&"machine": [[SINE, 0.0, 3.0, 60, 75, 0.4], [NOISE, 0.0, 3.0, 0.06, 0.06, 0.45],
			[BELL, 2.9, 0.6, 1175, 1175, 0.25]],
	&"door_open": [[SINE, 0.0, 0.18, 180, 90, 0.4], [NOISE, 0.0, 0.3, 0.1, 0.2, 0.35],
			[SINE, 0.15, 0.35, 420, 520, 0.08]],
	&"sit": [[NOISE, 0.0, 0.3, 0.08, 0.03, 0.6], [SINE, 0.02, 0.2, 110, 60, 0.3]],
	&"lullaby": [[BELL, 0.0, 0.9, 784, 784, 0.2], [BELL, 0.45, 0.9, 659, 659, 0.2],
			[BELL, 0.9, 0.9, 698, 698, 0.2], [BELL, 1.35, 0.9, 587, 587, 0.2],
			[BELL, 1.8, 1.4, 523, 523, 0.25]],
	&"creak": [[SQUARE, 0.0, 0.3, 140, 190, 0.07], [SQUARE, 0.55, 0.3, 190, 130, 0.07],
			[SQUARE, 1.1, 0.3, 140, 190, 0.06], [SQUARE, 1.65, 0.3, 180, 130, 0.05]],
	&"spin": [[NOISE, 0.0, 1.2, 0.3, 0.02, 0.4], [PLUCK, 0.0, 0.1, 900, 900, 0.15],
			[PLUCK, 0.12, 0.1, 880, 880, 0.14], [PLUCK, 0.27, 0.1, 860, 860, 0.12],
			[PLUCK, 0.46, 0.1, 840, 840, 0.1], [PLUCK, 0.7, 0.1, 820, 820, 0.08]],
	&"squeak": [[SINE, 0.0, 0.12, 900, 1600, 0.35], [SINE, 0.14, 0.16, 1500, 800, 0.3]],
	&"alarm": [[BELL, 0.0, 0.12, 2093, 2093, 0.3], [BELL, 0.14, 0.12, 2093, 2093, 0.3],
			[BELL, 0.28, 0.12, 2093, 2093, 0.3], [BELL, 0.42, 0.5, 2093, 2093, 0.3]],
	&"chime": [[BELL, 0.0, 1.2, 659, 659, 0.3], [BELL, 0.5, 1.2, 523, 523, 0.3],
			[BELL, 1.0, 1.2, 587, 587, 0.3], [BELL, 1.5, 1.6, 392, 392, 0.3]],
	&"sizzle": [[NOISE, 0.0, 2.0, 0.85, 0.85, 0.25], [NOISE, 0.4, 0.05, 1.0, 1.0, 0.5],
			[NOISE, 1.1, 0.05, 1.0, 1.0, 0.45]],
	&"rustle": [[NOISE, 0.0, 0.25, 0.7, 0.4, 0.35], [NOISE, 0.2, 0.3, 0.6, 0.3, 0.3]],
	&"page": [[NOISE, 0.0, 0.18, 0.4, 0.9, 0.35], [NOISE, 0.18, 0.1, 0.9, 0.3, 0.2]],
	&"whistle": [[SINE, 0.0, 0.3, 700, 710, 0.25], [SINE, 0.4, 0.7, 700, 720, 0.25],
			[NOISE, 0.0, 1.1, 0.5, 0.5, 0.08]],
	&"effort": [[SINE, 0.0, 0.15, 120, 80, 0.4], [SINE, 0.55, 0.15, 120, 80, 0.4],
			[SINE, 1.1, 0.15, 120, 80, 0.4], [NOISE, 1.5, 0.4, 0.2, 0.05, 0.3]],
	&"meow": [[SQUARE, 0.0, 0.18, 500, 850, 0.1], [SQUARE, 0.18, 0.45, 850, 450, 0.1]],
	&"woof": [[SQUARE, 0.0, 0.12, 330, 150, 0.2], [NOISE, 0.0, 0.12, 0.2, 0.2, 0.4],
			[SQUARE, 0.25, 0.14, 360, 140, 0.2], [NOISE, 0.25, 0.14, 0.2, 0.2, 0.4]],
	&"honk": [[SQUARE, 0.0, 0.25, 349, 349, 0.15], [SQUARE, 0.0, 0.25, 440, 440, 0.15],
			[SQUARE, 0.35, 0.45, 349, 349, 0.15], [SQUARE, 0.35, 0.45, 440, 440, 0.15]],
	&"bike": [[BELL, 0.0, 0.5, 2349, 2349, 0.3], [BELL, 0.18, 0.8, 2349, 2349, 0.3]],
	&"twinkle": [[BELL, 0.0, 0.6, 1319, 1319, 0.2], [BELL, 0.15, 0.6, 1568, 1568, 0.2],
			[BELL, 0.3, 0.6, 2093, 2093, 0.2], [BELL, 0.45, 1.0, 2637, 2637, 0.15]],
	&"strum": [[PLUCK, 0.0, 2.0, 196, 196, 0.25], [PLUCK, 0.04, 2.0, 247, 247, 0.22],
			[PLUCK, 0.08, 2.0, 294, 294, 0.2], [PLUCK, 0.12, 2.0, 392, 392, 0.2],
			[PLUCK, 1.0, 1.6, 220, 220, 0.25], [PLUCK, 1.04, 1.6, 262, 262, 0.22],
			[PLUCK, 1.08, 1.6, 330, 330, 0.2], [PLUCK, 1.12, 1.6, 440, 440, 0.2]],
	&"harp": [[PLUCK, 0.0, 1.5, 262, 262, 0.2], [PLUCK, 0.1, 1.5, 294, 294, 0.2],
			[PLUCK, 0.2, 1.5, 330, 330, 0.2], [PLUCK, 0.3, 1.5, 392, 392, 0.2],
			[PLUCK, 0.4, 1.5, 440, 440, 0.2], [PLUCK, 0.5, 1.5, 523, 523, 0.2],
			[PLUCK, 0.6, 1.5, 587, 587, 0.2], [PLUCK, 0.7, 1.5, 659, 659, 0.2],
			[PLUCK, 0.8, 1.8, 784, 784, 0.2]],
	&"drums": [[SINE, 0.0, 0.18, 130, 45, 0.7], [NOISE, 0.3, 0.14, 0.7, 0.5, 0.45],
			[SINE, 0.6, 0.18, 130, 45, 0.7], [SINE, 0.75, 0.18, 130, 45, 0.6],
			[NOISE, 0.9, 0.14, 0.7, 0.5, 0.45], [SINE, 1.2, 0.2, 220, 150, 0.45],
			[SINE, 1.35, 0.2, 180, 120, 0.45], [SINE, 1.5, 0.25, 140, 90, 0.45],
			[NOISE, 1.75, 0.9, 0.95, 0.95, 0.35], [SINE, 1.75, 0.3, 120, 40, 0.7]],
	&"cue": [[SINE, 0.0, 0.06, 900, 500, 0.35], [NOISE, 0.0, 0.03, 0.9, 0.9, 0.3]],
	&"clack": [[BELL, 0.0, 0.07, 2600, 2400, 0.3], [NOISE, 0.0, 0.02, 1.0, 1.0, 0.25]],
	&"pocket": [[SINE, 0.0, 0.22, 260, 90, 0.5], [NOISE, 0.03, 0.15, 0.2, 0.05, 0.4]],
	&"coins": [[BELL, 0.0, 0.25, 1976, 1976, 0.25], [BELL, 0.09, 0.25, 2637, 2637, 0.25],
			[BELL, 0.2, 0.25, 2349, 2349, 0.2], [BELL, 0.3, 0.7, 3136, 3136, 0.2]],
	&"mail": [[SINE, 0.0, 0.12, 200, 100, 0.4], [NOISE, 0.15, 0.25, 0.5, 0.8, 0.3]],
	&"sad": [[SQUARE, 0.0, 0.3, 311, 300, 0.1], [SQUARE, 0.32, 0.6, 233, 210, 0.1]],
	&"fanfare": [[SQUARE, 0.0, 0.14, 523, 523, 0.12], [SQUARE, 0.14, 0.14, 659, 659, 0.12],
			[SQUARE, 0.28, 0.14, 784, 784, 0.12], [SQUARE, 0.42, 0.9, 1047, 1047, 0.13],
			[PLUCK, 0.42, 1.4, 523, 523, 0.2], [PLUCK, 0.42, 1.4, 659, 659, 0.18],
			[PLUCK, 0.42, 1.4, 784, 784, 0.18], [BELL, 0.7, 1.0, 2093, 2093, 0.15],
			[BELL, 0.9, 1.0, 2637, 2637, 0.12], [NOISE, 0.42, 0.7, 0.9, 0.9, 0.12]],
}

static var _made: Dictionary[StringName, AudioStreamWAV] = {}


static func stream(sound: StringName) -> AudioStreamWAV:
	if not _made.has(sound):
		_made[sound] = render(RECIPES[sound])
	return _made[sound]


## Turns a recipe into a sound. Parts may overlap.
static func render(parts: Array) -> AudioStreamWAV:
	var length := 0.0
	for part: Array in parts:
		length = maxf(length, part[1] + part[2])
	var wave := PackedFloat32Array()
	wave.resize(int(RATE * length) + 1)
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for part: Array in parts:
		_add(wave, random, part[0], part[1], part[2], part[3], part[4], part[5])
	var bytes := PackedByteArray()
	bytes.resize(wave.size() * 2)
	for i in wave.size():
		bytes.encode_s16(i * 2, int(clampf(wave[i], -1.0, 1.0) * 30000.0))
	var made := AudioStreamWAV.new()
	made.format = AudioStreamWAV.FORMAT_16_BITS
	made.mix_rate = RATE
	made.data = bytes
	return made


static func _add(wave: PackedFloat32Array, random: RandomNumberGenerator, kind: int, at: float,
		seconds: float, from_hz: float, to_hz: float, loud: float) -> void:
	var start := int(at * RATE)
	var count := int(seconds * RATE)
	var phase := 0.0
	var rough := 0.0
	for i in count:
		var progress := float(i) / count
		var t := float(i) / RATE
		var pitch := lerpf(from_hz, to_hz, progress)
		phase += TAU * pitch / RATE
		# A short rise and fall keeps every part free of clicks.
		var edge := minf(t / 0.006, 1.0) * minf((count - i) / (RATE * 0.02), 1.0)
		var value := 0.0
		match kind:
			SINE:
				value = sin(phase) * (1.0 - progress * 0.5)
			PLUCK:
				value = (sin(phase) + 0.35 * sin(phase * 2.0) * exp(-t * 4.0)
						+ 0.15 * sin(phase * 3.0) * exp(-t * 7.0)) * exp(-progress * 4.0)
			NOISE:
				rough = lerpf(rough, random.randf_range(-1.0, 1.0), pitch)
				value = rough * (1.0 - progress * 0.4)
			SQUARE:
				value = signf(sin(phase)) * (1.0 - progress * 0.3)
			BELL:
				value = (sin(phase) + 0.4 * sin(phase * 2.76) * exp(-t * 9.0)) * exp(-progress * 4.0)
		wave[start + i] += value * edge * loud
