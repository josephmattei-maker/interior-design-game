# The contents of one story of the house.
class_name FloorData
extends RefCounted

## Keyed by tile.
var tiles: Dictionary[Vector2i, HouseTile] = {}
## Keyed by edge, see WallEdge.
var walls: Dictionary[Vector3i, HouseWall] = {}
## Keyed by object id.
var objects: Dictionary[int, PlacedObject] = {}
