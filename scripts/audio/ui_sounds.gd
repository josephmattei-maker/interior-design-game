# Sounds that are not tied to a spot in the house: a tick for every button, a fuller one for the
# main choices, and, through the "ui_sounds" group, refuse(), put_down() and reward().
class_name UiSounds
extends Node

var _players: Dictionary[StringName, AudioStreamPlayer] = {}


func _ready() -> void:
	add_to_group(&"ui_sounds")
	for sound: StringName in [&"ui_tick", &"ui_select", &"refused", &"thud", &"gold"]:
		var player := AudioStreamPlayer.new()
		player.bus = &"Effects"
		player.stream = Sfx.stream(sound)
		player.volume_db = Sfx.VOLUME_DB[sound]
		player.max_polyphony = 1 if sound == &"gold" else 2
		add_child(player)
		_players[sound] = player
	get_tree().node_added.connect(_watch)
	for button in get_tree().root.find_children("*", "BaseButton", true, false):
		_watch(button)


func refuse() -> void:
	_players[&"refused"].play()


## Furniture or an item was set down.
func put_down() -> void:
	_players[&"thud"].play()


## Money came in or something was unlocked.
func reward() -> void:
	_players[&"gold"].play()


func _watch(node: Node) -> void:
	var button := node as BaseButton
	if button != null and not button.has_meta(&"clicks"):
		button.set_meta(&"clicks", true)
		button.pressed.connect(_click.bind(button))


func _click(button: BaseButton) -> void:
	_players[&"ui_select" if button.theme_type_variation == &"Primary" else &"ui_tick"].play()
