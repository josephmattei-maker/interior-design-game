# A ready-made house and garden, kept as plain lists so it can be laid down in one edit.
class_name ExampleLayout
extends Resource

## [tile, room number, floor style]
@export var tiles: Array = []
## [edge, wall kind, style towards lower, style towards higher]
@export var walls: Array = []
## [id, item id, position, rotation, height, edge, side, parent id]
@export var objects: Array = []
