# What a tool wants previewed: floor areas, walls, models and helpers, and how they look.
class_name GhostShape
extends RefCounted

enum State { VALID, INVALID, SELECTED }

## Rectangles of cells.
var areas: Array[Rect2i] = []
## Single cells, for shapes that are not rectangles.
var cells: Array[Vector2i] = []
var walls: Array[Vector3i] = []
## Walls drawn red even when the rest is valid.
var blocked_walls: Array[Vector3i] = []
## Wall faces about to be painted: [edge, side].
var faces: Array[Array] = []
## Objects about to be placed or moved: [PlacedObject, allowed].
var models: Array[Array] = []
## The rotation wheel: [ground position, height, radius, angle in degrees]. Empty for none.
var ring: Array = []
## A selection box on the ground, in meters.
var box := Rect2()
var state := State.VALID
var label := ""
