# A room that comes with its own floor, such as a garage, or an outdoor area such as a patio.
class_name RoomItemDef
extends ItemDef

@export var floor_style: StringName
## Outdoor areas have no roof, take no walls from their neighbors and count as outside.
@export var open := false
## The wall piece around the edge of an outdoor area. Empty means none.
@export var edge_wall: StringName
