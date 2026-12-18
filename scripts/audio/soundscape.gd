# Background sound: the music, birdsong by day and night sounds after dark, and the quiet of a room
# while walking. Day turns to night through a stretch of silence. Also owns the interface sounds.
extends Node

const THEME := "res://assets/audio/music/main_theme.wav"
const BIRDS := "res://assets/audio/sfx/birds.wav"
const NIGHT := "res://assets/audio/sfx/night.wav"
const ROOM := "res://assets/audio/sfx/room_tone.wav"

@export var music_db: float = -12.0
@export var birds_db: float = -20.0
@export var night_db: float = -16.0
@export var room_db: float = -16.0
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


func _ready() -> void:
	add_to_group(&"soundscape")
	for pair: Array in [[_music, THEME, &"Music"], [_birds, BIRDS, &"Effects"],
			[_night, NIGHT, &"Effects"], [_room, ROOM, &"Effects"]]:
		var player: AudioStreamPlayer = pair[0]
		player.stream = Sfx.looped(pair[1])
		player.bus = pair[2]
		add_child(player)
	_room.volume_db = room_db
	add_child(UiSounds.new())
	_set_level(1.0)
	for player: AudioStreamPlayer in [_music, _birds, _night]:
		player.play()
	_swap()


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
