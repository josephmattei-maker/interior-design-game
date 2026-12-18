# Background sound, all made here: soft music, birdsong by day and crickets at night.
extends Node

const RATE := 16000
## A gentle five-note scale, so no two notes ever clash.
const SCALE: Array[float] = [220.0, 246.94, 277.18, 329.63, 369.99, 440.0, 493.88, 554.37, 659.25]
## The low note under each bar.
const BASS: Array[float] = [110.0, 92.5, 73.42, 82.41]

@export var music_db: float = -17.0
@export var nature_db: float = -20.0
@export var loop_seconds: float = 32.0

var _music := AudioStreamPlayer.new()
var _birds := AudioStreamPlayer.new()
var _crickets := AudioStreamPlayer.new()
var _night := false
var _task := -1


func _ready() -> void:
	add_to_group(&"soundscape")
	for player: AudioStreamPlayer in [_music, _birds, _crickets]:
		player.bus = &"Effects"
		add_child(player)
	_music.bus = &"Music"
	_music.volume_db = music_db
	_birds.volume_db = nature_db
	_crickets.volume_db = nature_db - 4.0
	# Making the sound takes a moment, so it happens off to the side.
	_task = WorkerThreadPool.add_task(_compose)


## Holds the background music while something else is playing some.
func hush(on: bool) -> void:
	_music.volume_db = -80.0 if on else music_db


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_sound"):
		var master := AudioServer.get_bus_index(&"Master")
		AudioServer.set_bus_mute(master, not AudioServer.is_bus_mute(master))


func _on_time_changed(_index: int, time: TimeOfDay) -> void:
	_night = time.night
	_mix()


func _mix() -> void:
	if _music.stream == null:
		return
	_birds.stream_paused = _night
	_crickets.stream_paused = not _night


func _compose() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var music := _music_loop(random)
	var birds := _bird_loop(random)
	var crickets := _cricket_loop(random)
	_start.call_deferred(music, birds, crickets)


func _start(music: AudioStreamWAV, birds: AudioStreamWAV, crickets: AudioStreamWAV) -> void:
	_music.stream = music
	_birds.stream = birds
	_crickets.stream = crickets
	for player: AudioStreamPlayer in [_music, _birds, _crickets]:
		player.play()
	_mix()


## Plucked notes wandering up and down the scale over a slow bass.
func _music_loop(random: RandomNumberGenerator) -> AudioStreamWAV:
	var wave := PackedFloat32Array()
	wave.resize(int(RATE * loop_seconds))
	var beat := loop_seconds / 64.0
	var step := 4
	for i in 64:
		if i % 16 == 0:
			_note(wave, i * beat, BASS[i / 16], beat * 14.0, 0.22)
		if i % 2 == 1 and random.randf() < 0.45:
			continue
		step = clampi(step + random.randi_range(-2, 2), 0, SCALE.size() - 1)
		_note(wave, i * beat, SCALE[step], beat * 5.0, 0.16 if i % 4 == 0 else 0.11)
	return _stream(wave)


## One soft bell-like note. It wraps past the end, so the loop has no seam.
func _note(wave: PackedFloat32Array, at: float, hz: float, seconds: float, loud: float) -> void:
	var start := int(at * RATE)
	var count := int(seconds * RATE)
	for i in count:
		var t := float(i) / RATE
		var fade := exp(-t * 3.2 / seconds * 1.6) * minf(t / 0.012, 1.0) \
				* minf((count - i) / 600.0, 1.0)
		var index := (start + i) % wave.size()
		wave[index] += (sin(TAU * hz * t) + sin(TAU * hz * 2.0 * t) * 0.22 * exp(-t * 4.0)) \
				* fade * loud


func _bird_loop(random: RandomNumberGenerator) -> AudioStreamWAV:
	var wave := PackedFloat32Array()
	wave.resize(int(RATE * 14.0))
	for song in 9:
		var start := random.randi_range(0, wave.size() - 1)
		var pitch := random.randf_range(2400.0, 4200.0)
		var loud := random.randf_range(0.05, 0.16)
		for chirp in random.randi_range(2, 5):
			var count := int(RATE * random.randf_range(0.05, 0.11))
			var rise := random.randf_range(-900.0, 1100.0)
			var phase := 0.0
			for i in count:
				var t := float(i) / count
				phase += TAU * (pitch + rise * t) / RATE
				wave[(start + i) % wave.size()] += sin(phase) * sin(PI * t) * loud
			start += count + int(RATE * random.randf_range(0.03, 0.09))
	return _stream(wave)


func _cricket_loop(random: RandomNumberGenerator) -> AudioStreamWAV:
	var wave := PackedFloat32Array()
	wave.resize(RATE * 6)
	for cricket in 3:
		var pitch := 4100.0 + cricket * 380.0
		var loud := 0.07 - cricket * 0.015
		var at := random.randf_range(0.0, 0.5)
		while at < 6.0:
			for pulse in 4:
				var start := int((at + pulse * 0.035) * RATE)
				for i in int(RATE * 0.022):
					wave[(start + i) % wave.size()] += sin(TAU * pitch * i / RATE) \
							* sin(PI * i / (RATE * 0.022)) * loud
			at += 0.5 + cricket * 0.25
	return _stream(wave)


func _stream(wave: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(wave.size() * 2)
	for i in wave.size():
		bytes.encode_s16(i * 2, int(clampf(wave[i], -1.0, 1.0) * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = wave.size()
	return stream
