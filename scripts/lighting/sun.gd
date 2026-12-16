# The sun: spreads its shadow detail over only the distance the camera can see.
extends DirectionalLight3D


func _on_view_depth_changed(far_distance: float) -> void:
	directional_shadow_max_distance = far_distance
