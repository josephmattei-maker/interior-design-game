# A plain ceiling under the roof, so walking inside does not show the underside of the roof tiles.
# Only rooms with nothing above them get one: a second story already is the ceiling below it, and
# porches and stairwells stay open.
class_name WalkCeiling
extends MultiMeshInstance3D

@export var color := Color(0.94, 0.93, 0.9)
@export var thickness: float = 0.04


## Lays a ceiling over every covered cell of the house.
func build(data: HouseData, house: HouseView) -> void:
	var places: Array[Vector3] = []
	for floor_index in HouseData.MAX_FLOORS:
		var tiles := data.get_floor(floor_index).tiles
		# Cells with something above them: a room on the next story, or a stairwell.
		var above: Dictionary[Vector2i, bool] = {}
		if floor_index + 1 < HouseData.MAX_FLOORS:
			for cell: Vector2i in data.get_floor(floor_index + 1).tiles:
				above[cell] = true
			above.merge(Stairs.holes(data, floor_index + 1))
		var top := house.floor_top(floor_index) + house.wall_height(floor_index)
		for cell: Vector2i in tiles:
			if tiles[cell].open or above.has(cell):
				continue
			var middle := HouseSpace.corner(cell) + Vector2.ONE * HouseSpace.cell / 2.0
			places.append(Vector3(middle.x, top - thickness / 2.0, middle.y))
	var mesh := BoxMesh.new()
	mesh.size = Vector3(HouseSpace.cell, thickness, HouseSpace.cell)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	mesh.material = material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, Transform3D(Basis(), places[i]))
	multimesh = many


## Takes the ceiling away again.
func clear() -> void:
	multimesh = null
