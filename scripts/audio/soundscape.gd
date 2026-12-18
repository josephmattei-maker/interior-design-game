# Background sound: songs one after another with silence between, birdsong by day and night sounds after dark, and the quiet of a room
# while walking. Day turns to night through a stretch of silence. Also owns the interface sounds.
extends Node

## The background songs. They play in a random order; add new ones here.
const SONGS: Array[String] = [
	"res://assets/audio/music/pads_1.wav", "res://assets/audio/music/pads_2.wav",
	"res://assets/audio/music/pads_3.wav", "res://assets/audio/music/pads_4.wav",
]
const BIRDS := "res://assets/audio/sfx/birds.wav"
const NIGHT := "res://assets/audio/sfx/night.wav"
const ROOM := "res://assets/audio/sfx/room_tone.wav"

@export var music_db: float = -12.0
@export var birds_db: float = -20.0
@export var night_db: float = -16.0
@export var room_db: float = -16.0
## The quiet between one song and the next, in seconds. Each song fades itself in and out.
@export var song_gap_seconds: float = 8.0
## The change between day and night: how long the fade out and in take, and the silence between.
@export var fade_seconds: float = 4.0
@export var silence_seconds: float = 8.0

var _music := AudioStreamPlayer.new()
var _birds := AudioStreamPlayer.new()
var _night := AudioStreamPlayer.new()
var _room := AudioStreamPlayer.new()
var _is_night := false
var _hushed := false
# How far up the music and the outdoors are, from 0 (silent) to 1.
var _level := 1.0
var _fade: Tween
# The song now on, as an index into SONGS.
var _song := -1


func _ready() -> void:
	add_to_group(&"soundscape")
	for pair: Array in [[_birds, BIRDS, &"Effects"],
			[_night, NIGHT, &"Effects"], [_room, ROOM, &"Effects"]]:
		var player: AudioStreamPlayer = pair[0]
		player.stream = Sfx.looped(pair[1])
		player.bus = pair[2]
		add_child(player)
	_music.bus = &"Music"
	_music.finished.connect(_rest)
	add_child(_music)
	_room.volume_db = room_db
	add_child(UiSounds.new())
	_set_level(1.0)
	for player: AudioStreamPlayer in [_birds, _night]:
		player.play()
	_swap()
	_next_song()


## Holds the background music while something else is playing some.
func hush(on: bool) -> void:
	_hushed = on
	_set_level(_level)


## The room tone is heard only from inside the house.
func walking(on: bool) -> void:
	if on:
		_room.play()
	else:
		_room.stop()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_sound"):
		var master := AudioServer.get_bus_index(&"Master")
		AudioServer.set_bus_mute(master, not AudioServer.is_bus_mute(master))


func _on_time_changed(_index: int, time: TimeOfDay) -> void:
	if time.night == _is_night:
		return
	_is_night = time.night
	if not is_node_ready():
		return
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_level, _level, 0.0, fade_seconds * _level)
	_fade.tween_callback(_swap)
	_fade.tween_interval(silence_seconds)
	_fade.tween_method(_set_level, 0.0, 1.0, fade_seconds)


# Any song but the one just heard.
func _next_song() -> void:
	var others := range(SONGS.size()).filter(func(i: int) -> bool: return i != _song)
	_song = others.pick_random()
	_music.stream = load(SONGS[_song])
	_music.play()


func _rest() -> void:
	get_tree().create_timer(song_gap_seconds).timeout.connect(_next_song)


# Birds by day, night sounds after dark.
func _swap() -> void:
	_birds.stream_paused = _is_night
	_night.stream_paused = not _is_night


func _set_level(level: float) -> void:
	_level = level
	var down := linear_to_db(maxf(level, 0.0001))
	_music.volume_db = -80.0 if _hushed else music_db + down
	_birds.volume_db = birds_db + down
	_night.volume_db = night_db + down
