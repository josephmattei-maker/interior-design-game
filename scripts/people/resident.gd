# One person of the town as data: where they live and go, and where they are now. They move as a
# point along a path whether or not there is a body to show them.
class_name Resident
extends RefCounted

var profile: CharacterProfile
var schedule: DailySchedule
## Hours their day runs late (or early), so that not everyone leaves at once.
var offset := 0.0
## Places on the ground: the door, and the pavement in front of it.
var home: Array[Vector2] = []
var work: Array[Vector2] = []
var shop: Array[Vector2] = []
## Ends of their stroll.
var stroll: Array[Vector2] = []

var at := Vector2.ZERO
var path := PackedVector2Array()
var step := 0
var doing := -1
## Seconds left standing about.
var pause := 0.0
## Held where they are: the clock stands still and they are on their way somewhere by it.
var frozen := false
var _stroll_to := 0


func hour_of_day(hour: float) -> float:
	return fposmod(hour - offset, 24.0)


func wanted(hour: float) -> DailySchedule.Activity:
	return schedule.activity(hour_of_day(hour))


## The door and pavement of where this takes them.
func place(activity: DailySchedule.Activity) -> Array[Vector2]:
	match activity:
		DailySchedule.Activity.SLEEP, DailySchedule.Activity.HOME:
			return home
		DailySchedule.Activity.WORK:
			return work
		DailySchedule.Activity.STROLL:
			return [stroll[_stroll_to], stroll[_stroll_to]]
		_:
			return shop


func turn_back() -> void:
	_stroll_to = 1 - _stroll_to


## Makes this the place the stroll is now heading for.
func head_for(spot: Vector2) -> void:
	stroll[_stroll_to] = spot


func arrived() -> bool:
	return step >= path.size()


## Indoors at home at this hour of the town's clock: what a caller at their door would find.
func is_home(hour: float) -> bool:
	return arrived() and schedule.at_home(hour_of_day(hour))


## Out of doors, to be seen: on the way somewhere, or strolling.
func outdoors() -> bool:
	return not arrived() or doing == DailySchedule.Activity.STROLL


## The next point to walk to.
func ahead() -> Vector2:
	return path[step] if step < path.size() else at


## Walks along the path by up to this far.
func advance(far: float) -> void:
	while step < path.size():
		var gap := at.distance_to(path[step])
		# Stopping short is decided on the lengths alone: positions round too coarsely for it.
		if far < gap:
			at = at.move_toward(path[step], far)
			return
		far -= gap
		at = path[step]
		step += 1
