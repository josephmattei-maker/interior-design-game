# TEMPORARY (removed by ticket 202): writes rooms into the house data and takes them out again,
# one step at a time, so the data-to-3D link can be watched in the game.
extends Node

@export var data: HouseData
@export var seconds_per_step: float = 1.5

const BIG_ROOM: Array[Vector2i] = [Vector2i(9, 9), Vector2i(10, 9), Vector2i(9, 10), Vector2i(10, 10)]
const SMALL_ROOM: Array[Vector2i] = [Vector2i(12, 9)]

var _step := 0
var _big_id := HouseData.NO_ROOM
var _small_id := HouseData.NO_ROOM


func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = seconds_per_step
	timer.autostart = true
	timer.timeout.connect(run_step)
	add_child(timer)


## Big room, small room, small room away, big room away, then over again.
func run_step() -> void:
	match _step:
		0:
			_big_id = _build(BIG_ROOM)
		1:
			_small_id = _build(SMALL_ROOM)
		2:
			_demolish(SMALL_ROOM, _small_id)
		3:
			_demolish(BIG_ROOM, _big_id)
	_step = (_step + 1) % 4


func _build(tiles: Array[Vector2i]) -> int:
	var room_id := data.add_room(0, tiles)
	var walls: Dictionary[Vector3i, HouseWall] = {}
	for edge in WallEdge.outline(tiles):
		walls[edge] = HouseWall.new()
	data.set_walls(0, walls)
	return room_id


func _demolish(tiles: Array[Vector2i], room_id: int) -> void:
	data.remove_walls(0, WallEdge.outline(tiles))
	data.remove_room(0, room_id)
