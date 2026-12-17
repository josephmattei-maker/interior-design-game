# Keeps the frame rate near a target by shrinking the 3D picture when it is slow and growing it
# back when there is room. The scale never goes above the one the player chose.
class_name DynamicResolution
extends Node

@export var viewport: Viewport
## Seconds between checks.
@export var interval: float = 1.0
@export var step: float = 0.05
@export var lowest: float = 0.5

var target_fps := 60.0
var ceiling := 1.0

var _elapsed := 0.0
var _frames := 0


func _process(delta: float) -> void:
	_elapsed += delta
	_frames += 1
	if _elapsed < interval:
		return
	var fps := _frames / _elapsed
	_elapsed = 0.0
	_frames = 0
	var scale := viewport.scaling_3d_scale
	if fps < target_fps - 4.0:
		scale -= step
	elif fps > target_fps + 12.0:
		scale += step
	viewport.scaling_3d_scale = clampf(scale, lowest, ceiling)
