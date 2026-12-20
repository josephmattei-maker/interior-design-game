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
## Out of doors walking, rather than indoors or on the way in.
var about := false
## Their place in the queue to be out: the lower, the more hours of the day they are.
var rank := 0.0
## The pavement by the door they are in, or last went in at.
var kerb := Vector2.ZERO
## Seconds left standing about.
var pause := 0.0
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


## Where their day has them when they are indoors. A stroll has no door, so that is home.
func indoor_place(activity: DailySchedule.Activity) -> Array[Vector2]:
	return home if activity == DailySchedule.Activity.STROLL else place(activity)


## Which end of their stroll they are heading for.
func leg() -> int:
	return _stroll_to


func indoors() -> bool:
	return not about and arrived()


func turn_back() -> void:
	_stroll_to = 1 - _stroll_to


func arrived() -> bool:
	return step >= path.size()


## Indoors at home at this hour of the town's clock: what a caller at their door would find.
func is_home(hour: float) -> bool:
	return arrived() and schedule.at_home(hour_of_day(hour))


## Out of doors, to be seen: walking about, or on the way in.
func outdoors() -> bool:
	return about or not arrived()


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
