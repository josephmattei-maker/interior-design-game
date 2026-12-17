# The line of help in the top-left corner.
extends PanelContainer

@onready var _label: Label = $Text


func show_hint(text: String) -> void:
	_label.text = text
	visible = not text.is_empty()
