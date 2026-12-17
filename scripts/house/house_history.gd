# Applies edits to the house and remembers them, so they can be undone and redone.
class_name HouseHistory
extends RefCounted

## An edit was turned down because it reached land that is not owned.
signal refused

## The land that may be built on. null allows everywhere.
var plots: Plots

var _data: HouseData
var _undo_redo := UndoRedo.new()
# Every edit still in force, oldest first, for the timelapse. Undo steps back, redo forward.
var _log: Array[HouseEdit] = []
var _cursor := 0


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
	_log.resize(_cursor)
	_log.append(edit)
	_cursor += 1


## Forgets every edit, when the lot changes to another house altogether.
func clear() -> void:
	_undo_redo.clear_history()
	_log.clear()
	_cursor = 0


func undo() -> void:
	if _undo_redo.has_undo():
		_cursor = maxi(_cursor - 1, 0)
	_undo_redo.undo()


func redo() -> void:
	if _undo_redo.has_redo():
		_cursor = mini(_cursor + 1, _log.size())
	_undo_redo.redo()


## The edits that built the house as it stands, oldest first.
func timeline() -> Array[HouseEdit]:
	return _log.slice(0, _cursor)


func _notification(what: int) -> void:
	# UndoRedo is not freed automatically.
	if what == NOTIFICATION_PREDELETE:
		_undo_redo.free()
