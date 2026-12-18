# Decides how tall each wall is drawn in the interior and exterior views.
class_name WallViewRules
extends RefCounted

var exterior := false
var camera_yaw := 0.0
## Walls inside the house are cut low in interior view. Off, only the outer walls facing the
## camera are.
var inner_half_walls := true


## The height to show a wall at. Interior view cuts the walls that are in the way.
func height_for(data: HouseData, floor_index: int, edge: Vector3i, full: float,
		low: float) -> float:
	if exterior:
		return full
	var beside := WallEdge.tiles_beside(edge)
	var room_behind := data.indoor(floor_index, beside[0])
	var room_ahead := data.indoor(floor_index, beside[1])
	# A wall between two rooms (or with none) is always cut, so you see past it.
	if room_behind == room_ahead:
		return minf(low, full) if inner_half_walls else full
	var axis := Vector2(0, 1) if edge.z == WallEdge.Axis.X else Vector2(1, 0)
	var outward := axis if room_behind else -axis
	return minf(low, full) if _faces_camera(outward) else full


## Which of the four ways a wall can face are towards the camera. Turning only changes the walls
## when this does.
func facing() -> int:
	var sides := 0
	var ways: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]
	for i in ways.size():
		if _faces_camera(ways[i]):
			sides |= 1 << i
	return sides


func _faces_camera(outward: Vector2) -> bool:
	# The extra degree settles straight-on views, so a room always keeps two full back walls.
	var yaw := deg_to_rad(camera_yaw + 1.0)
	return outward.dot(Vector2(sin(yaw), cos(yaw))) > 0.0
