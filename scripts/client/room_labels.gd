# Floats the name of each room over it, in the inside view only. With names on they stay.
# With names off, a name shows for a moment when a room is first named or renamed, then fades away.
class_name RoomLabels
extends Node3D

@export var client: ClientMode
@export var lot: LotSettings
@export var house: HouseView
@export var text_color := Color(0.16, 0.2, 0.3)
## Seconds a name stays before fading, when names are off.
@export var show_seconds: float = 1.0
@export var fade_seconds: float = 0.35

## A room that is many things shows this many names and a count of the rest.
const MAX_NAMES := 3

## True keeps every name showing.
var always := true

var _labels: Dictionary[String, Label3D] = {}
var _queued := false
var _exterior := false


func _ready() -> void:
	var data := client.data
	data.room_added.connect(_queue.unbind(3))
	data.room_removed.connect(_queue.unbind(3))
	data.walls_changed.connect(_queue.unbind(2))
	data.objects_changed.connect(_queue.unbind(2))
	house.floors_shown.connect(_update_visibility)
	house.exterior_changed.connect(_on_exterior_changed)
	_queue()


func set_always(on: bool) -> void:
	always = on
	for label in _labels.values():
		_settle(label)


func _queue() -> void:
	if not _queued:
		_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_queued = false
	var half := lot.size_m() / 2.0
	var seen: Dictionary[String, bool] = {}
	for room in client.rooms.rooms(client.data, lot):
		var small := client.rating.quality.is_small_room(room, lot.cell_size * lot.cell_size)
		if room.cells.is_empty() or room.rules.is_empty() and not small:
			continue
		var middle := Vector2.ZERO
		var first: Vector2i = room.cells[0]
		for cell: Vector2i in room.cells:
			middle += (Vector2(cell) + Vector2(0.5, 0.5)) * lot.cell_size - half
			if cell.x < first.x or (cell.x == first.x and cell.y < first.y):
				first = cell
		middle /= room.cells.size()
		var key := "%d:%d,%d" % [room.floor, first.x, first.y]
		seen[key] = true
		var names: Array[String] = []
		if small:
			names.append("Small room")
		for rule: RoomRule in room.rules:
			names.append(rule.display_name)
		var text := " · ".join(names.slice(0, MAX_NAMES))
		if names.size() > MAX_NAMES:
			text += "  +%d" % (names.size() - MAX_NAMES)
		var label: Label3D = _labels.get(key)
		if label == null:
			label = _make_label()
			_labels[key] = label
		label.position = Vector3(middle.x, house.floor_top(room.floor) + 1.6, middle.y)
		label.set_meta(&"floor", room.floor)
		if label.text != text:
			label.text = text
			_flash(label)
	for key in _labels.keys():
		if not seen.has(key):
			_labels[key].queue_free()
			_labels.erase(key)
	_update_visibility()


func _make_label() -> Label3D:
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.00042
	label.font_size = 22
	label.modulate = Color(text_color, 0.0)
	label.outline_modulate = Color(1, 1, 1, 0)
	label.outline_size = 8
	add_child(label)
	return label


## Shows a name that has just been given, and lets it fade if names are off.
func _flash(label: Label3D) -> void:
	_stop_fade(label)
	_set_alpha(label, 1.0)
	if always:
		return
	var tween := label.create_tween()
	label.set_meta(&"fade", tween)
	tween.tween_interval(show_seconds)
	tween.tween_method(func(alpha: float) -> void: _set_alpha(label, alpha), 1.0, 0.0, fade_seconds)


## Puts a label into the state the toggle asks for.
func _settle(label: Label3D) -> void:
	_stop_fade(label)
	_set_alpha(label, 1.0 if always else 0.0)


## The text and its outline fade together, or the outline is left hanging in the air.
func _set_alpha(label: Label3D, alpha: float) -> void:
	label.modulate.a = alpha
	label.outline_modulate.a = alpha


func _stop_fade(label: Label3D) -> void:
	if label.has_meta(&"fade"):
		var tween: Tween = label.get_meta(&"fade")
		if tween != null:
			tween.kill()
		label.remove_meta(&"fade")


func _on_exterior_changed(on: bool) -> void:
	_exterior = on
	_update_visibility()


func _update_visibility() -> void:
	for label in _labels.values():
		label.visible = not _exterior and house.is_floor_shown(label.get_meta(&"floor", 0))
