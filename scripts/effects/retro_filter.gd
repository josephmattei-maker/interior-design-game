# The pixelated, low colour retro look (Settings, Effects). It covers the house and walking view, not the
# buttons, menus or text.
class_name RetroFilter
extends CanvasLayer

const SHADER := preload("res://assets/shaders/retro.gdshader")


func _ready() -> void:
	layer = 0
	# The lens has already read the screen, so take a fresh copy with its work in it.
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	var cover := ColorRect.new()
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = SHADER
	cover.material = material
	add_child(cover)
	add_child(RetroText.new())
