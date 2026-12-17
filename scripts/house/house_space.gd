# Converts between the house grid and ground positions in meters (x, z from the lot's middle).
class_name HouseSpace
extends RefCounted

## Half the lot size, set from the lot settings when the game starts.
static var half_lot := Vector2(40.0, 40.0)
static var cell := 0.4


static func setup(lot: LotSettings) -> void:
	half_lot = lot.size_m() / 2.0
	cell = lot.cell_size


static func cell_at(position: Vector2) -> Vector2i:
	return Vector2i(((position + half_lot) / cell).floor())


## The ground position of a cell corner.
static func corner(at: Vector2i) -> Vector2:
	return Vector2(at) * cell - half_lot


## The middle of a wall edge.
static func edge_middle(edge: Vector3i) -> Vector2:
	var along := Vector2(0.5, 0.0) if edge.z == WallEdge.Axis.X else Vector2(0.0, 0.5)
	return corner(Vector2i(edge.x, edge.y)) + along * cell
