# The flat ground of the lot, sized from LotSettings.
extends MeshInstance3D

@export var lot: LotSettings


func _ready() -> void:
	var plane := mesh as PlaneMesh
	plane.size = lot.size_m()
