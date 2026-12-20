# What share of the town is out and about at each hour. The numbers live in data/crowd.tres.
class_name DayCrowd
extends Resource

## Hours of the clock, rising, from 0 to 24.
@export var hours: PackedFloat32Array
## The share out of doors at each of those hours, 0 to 1. In between it moves evenly.
@export var shares: PackedFloat32Array


func share(hour: float) -> float:
	for i in range(1, hours.size()):
		if hour <= hours[i]:
			return lerpf(shares[i - 1], shares[i], inverse_lerp(hours[i - 1], hours[i], hour))
	return shares[-1]
