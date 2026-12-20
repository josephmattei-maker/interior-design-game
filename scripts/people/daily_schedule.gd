# One kind of day: what a person does from each hour on.
class_name DailySchedule
extends Resource

enum Activity { SLEEP, HOME, WORK, SHOP, LUNCH, ERRAND, STROLL }

## Hours of the clock, rising, the first one 0.
@export var hours: PackedFloat32Array
## What starts at each of those hours.
@export var activities: Array[Activity] = []


## Which entry is on at this hour.
func entry(hour: float) -> int:
	for i in range(hours.size() - 1, -1, -1):
		if hour >= hours[i]:
			return i
	return 0


func activity(hour: float) -> Activity:
	return activities[entry(hour)]


## Hours since what is on now began.
func since(hour: float) -> float:
	var i := entry(hour)
	var start := hours[i]
	# The night goes on over midnight.
	if i == 0 and activities[0] == activities[-1]:
		start = hours[-1] - 24.0
	return hour - start


func at_home(hour: float) -> bool:
	var doing := activity(hour)
	return doing == Activity.SLEEP or doing == Activity.HOME
