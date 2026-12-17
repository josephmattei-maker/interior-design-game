# Applies edits to the house and remembers them, so they can be undone and redone.
class_name HouseHistory
extends RefCounted

## An edit was turned down because it reached land that is not owned.
signal refused

## The land that may be built on. null allows everywhere.
var plots: Plots

var _data: HouseData
var _undo_redo := UndoRedo.new()


func _init(data: HouseData, limit: int) -> void:
	_data = data
	_undo_redo.max_steps = limit


## Applies an edit. Force skips the check on land, for the example house.
func commit(edit: HouseEdit, force := false) -> void:
	if edit == null or edit.is_empty():
		return
	if not force and plots != null and edit.leaves(plots):
		refused.emit()
		return
	ObjectRules.follow(_data, edit)
	ObjectRules.follow(_data, edit.upper)
	_undo_redo.create_action("Edit house")
	_undo_redo.add_do_method(edit.apply.bind(_data))
	_undo_redo.add_undo_method(edit.revert.bind(_data))
	_undo_redo.commit_action()


## Forgets every edit, when the lot changes to another house altogether.
func clear() -> void:
	_undo_redo.clear_history()


func undo() -> void:
	_undo_redo.undo()


func redo() -> void:
	_undo_redo.redo()


func _notification(what: int) -> void:
	# UndoRedo is not freed automatically.
	if what == NOTIFICATION_PREDELETE:
		_undo_redo.free()
