# Dyes objects: click one, or drag across several. In sampling mode a click takes the colour of
# the object instead. A clear tint (alpha 0) gives objects back their own colours.
class_name ColorTool
extends BuildTool

## The eyedropper took a colour.
signal sampled(color: Color)

var tint := Color.WHITE
var sampling := false

var _hover := 0
var _dragging := false
var _ids: Dictionary[int, bool] = {}


func aim(origin: Vector3, direction: Vector3) -> void:
	super(origin, direction)
	_hover = objects.pick(floor_index, origin, direction)
	if _dragging and _hover != 0:
		_ids[_hover] = true


func leave() -> void:
	_hover = 0


func press() -> HouseEdit:
	if sampling:
		_sample()
		return null
	_dragging = true
	if _hover != 0:
		_ids[_hover] = true
	return null


func release() -> HouseEdit:
	if not _dragging:
		return null
	_dragging = false
	var edit := HouseEdit.new(floor_index)
	var story := data.get_floor(floor_index)
	for id in _ids:
		var object: PlacedObject = story.objects.get(id)
		if object != null and object.tint != tint:
			var dyed := object.copy()
			dyed.tint = tint
			edit.set_object(data, id, dyed)
	_ids.clear()
	return edit


func cancel() -> bool:
	var was_dragging := _dragging or sampling
	_dragging = false
	sampling = false
	_ids.clear()
	return was_dragging


func preview() -> GhostShape:
	var ids: Array = _ids.keys()
	if _hover != 0 and not _ids.has(_hover):
		ids.append(_hover)
	var shape := GhostShape.new()
	shape.state = GhostShape.State.SELECTED
	var story := data.get_floor(floor_index)
	for id: int in ids:
		if story.objects.has(id):
			shape.models.append([story.objects[id], true])
	if shape.models.is_empty():
		return null
	return _cached(str(ids), func() -> GhostShape: return shape)


func wants_floor_grid() -> bool:
	return false


func hint() -> String:
	if sampling:
		return "Click an object to take its colour."
	return "Click an object to colour it, or drag across several. I takes a colour from an object."


func _sample() -> void:
	if _hover == 0:
		return
	var object: PlacedObject = data.get_floor(floor_index).objects.get(_hover)
	if object == null:
		return
	tint = object.tint if object.tint.a > 0.0 else objects.base_color(_hover)
	sampling = false
	sampled.emit(tint)
