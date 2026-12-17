# The running totals in the bottom-left corner: floor area, rooms, wall length, how much has
# been placed, and what the whole house is worth.
extends PanelContainer

@export var data: HouseData
@export var lot: LotSettings
@export var costs: CostRules

var _queued := false
var _sets := FurnitureSets.new()

@onready var _label: Label = $Text


func _ready() -> void:
	data.room_added.connect(func(_f: int, _r: int, _c: Array) -> void: _queue())
	data.room_removed.connect(func(_f: int, _r: int, _c: Array) -> void: _queue())
	data.walls_changed.connect(func(_f: int, _e: Array) -> void: _queue())
	data.objects_changed.connect(func(_f: int, _i: Array) -> void: _queue())
	_update()


func _queue() -> void:
	if not _queued:
		_queued = true
		_update.call_deferred()


func _update() -> void:
	_queued = false
	var cells := 0
	var edges := 0
	var rooms: Dictionary[Vector2i, bool] = {}
	for floor_index in HouseData.MAX_FLOORS:
		var story := data.get_floor(floor_index)
		cells += story.tiles.size()
		edges += story.walls.size()
		for tile: HouseTile in story.tiles.values():
			rooms[Vector2i(tile.room_id, floor_index)] = true
	var things := 0
	for floor_index in HouseData.MAX_FLOORS:
		things += data.get_floor(floor_index).objects.size()
	_label.text = "%d m² floor   ·   %d %s   ·   %d m of wall" % [
		roundi(cells * lot.cell_size * lot.cell_size), rooms.size(),
		"room" if rooms.size() == 1 else "rooms", roundi(edges * lot.cell_size)]
	if things > 0:
		_label.text += "   ·   %d %s   ·   %s" % [things, "thing" if things == 1 else "things",
				MoneyText.of(costs.total(data, lot))]
	var matched := _sets.tally(data, lot)
	if not matched.is_empty():
		_label.text += "   ·   " + FurnitureSets.label(matched[0])
