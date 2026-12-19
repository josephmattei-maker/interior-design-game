# Base of every building tool. BuildController feeds it the mouse; it answers with a preview
# and, when something should change, a HouseEdit.
class_name BuildTool
extends RefCounted

var data: HouseData
var lot: LotSettings
var grid: GridService
var view: HouseView
var objects: ObjectView
var placer: Placer
## The land that may be built on; null allows everywhere.
var plots: Plots
var floor_index := 0
## True while the pointer is on the roof.
var on_roof := false
## The view ray under the mouse.
var ray_origin := Vector3.ZERO
var ray_direction := Vector3.DOWN
## Where the mouse is on screen.
var pointer := Vector2.ZERO

var _shape: GhostShape
var _shape_key := ""


## Keeps the view ray, for tools that point at things standing up.
func aim(origin: Vector3, direction: Vector3) -> void:
	ray_origin = origin
	ray_direction = direction
	pass


## The mouse is over this ground point. keep_walls is true while Ctrl is held.
func move(_point: Vector3, _keep_walls: bool) -> void:
	pass


## The mouse is over the UI or off screen.
func leave() -> void:
	pass


func press() -> HouseEdit:
	return null


func release() -> HouseEdit:
	return null


## The Delete key.
func delete() -> HouseEdit:
	return null


## Drops whatever is in progress. False if there was nothing, so the tool can be put away.
func cancel() -> bool:
	return false


## null shows nothing. The same object is returned while nothing has changed.
func preview() -> GhostShape:
	return null


## One line telling the player what this tool does.
func hint() -> String:
	return ""


## Works a preview out again only when its key changes.
func _cached(key: String, make: Callable) -> GhostShape:
	key += str(" ", data.revision)
	if key != _shape_key:
		_shape_key = key
		_shape = make.call()
	return _shape


## Q (-1) and E (1).
func turn(_direction: int) -> HouseEdit:
	return null


## Alt+Q: flips left to right.
func mirror() -> HouseEdit:
	return null


## True if pointing at the roof means the spot on the roof, not what is behind it.
func wants_roof() -> bool:
	return false


## True while wall faces should show their placement grid.
func wants_wall_grid() -> bool:
	return false


## True while floors should show their placement grid.
func wants_floor_grid() -> bool:
	return true
