# What the vehicles cost and what paint and tuning do to them, and which of them you own. The
# numbers live in data/garage.tres; what you have bought is kept with your progress.
class_name Garage
extends Resource

## Vehicle ids, in the order the shops list them.
const VEHICLES: Array[StringName] = [&"bicycle", &"skateboard", &"dirtbike", &"sportbike", &"hatchback", &"muscle", &"sedan", &"wagon", &"van", &"pickup", &"suv", &"coupe70", &"supercar_red", &"supercar_white"]
const PARTS: Array[StringName] = [&"engine", &"brakes"]

@export var names: Dictionary[StringName, String] = {&"bicycle": "Mountain bike",
		&"skateboard": "Skateboard", &"dirtbike": "Dirt bike", &"sportbike": "Motorbike", &"muscle": "Muscle coupe", &"sedan": "70s sedan", &"wagon": "70s wagon", &"van": "70s van", &"pickup": "70s pickup", &"suv": "70s SUV", &"coupe70": "70s coupe", &"supercar_red": "Red supercar", &"supercar_white": "White supercar", &"hatchback": "70s hatchback"}
## 0 means it is yours from the start.
@export var prices: Dictionary[StringName, int] = {&"bicycle": 0, &"skateboard": 400,
		&"dirtbike": 1500, &"sportbike": 3000, &"muscle": 12000, &"sedan": 20000, &"wagon": 26000, &"van": 32000, &"pickup": 40000, &"suv": 55000, &"coupe70": 70000, &"supercar_red": 120000, &"supercar_white": 150000, &"hatchback": 5000}
@export var factory_paint: Dictionary[StringName, Color] = {&"bicycle": Color(0.77, 0.04, 0.03),
		&"skateboard": Color(0.83, 0.3, 0.19), &"dirtbike": Color(0.12, 0.37, 0.75),
		&"sportbike": Color(0.82, 0.19, 0.06),
		&"muscle": Color(0.48, 0.30, 0.13), &"sedan": Color(0.36, 0.29, 0.28), &"wagon": Color(0.85, 0.83, 0.78), &"van": Color(0.83, 0.6, 0.24), &"pickup": Color(0.6, 0.42, 0.24), &"suv": Color(0.54, 0.60, 0.53), &"coupe70": Color(0.49, 0.56, 0.71), &"supercar_red": Color(0.88, 0.19, 0.16), &"supercar_white": Color(0.93, 0.91, 0.87), &"hatchback": Color(0.925, 0.816, 0.443)}
@export var paint_price := 150
## What it costs to have a vehicle brought to you from the phone.
@export var call_fees: Dictionary[StringName, int] = {&"bicycle": 10, &"dirtbike": 25, &"sportbike": 35, &"muscle": 60, &"sedan": 70, &"wagon": 80, &"van": 90, &"pickup": 100, &"suv": 120, &"coupe70": 140, &"supercar_red": 200, &"supercar_white": 250, &"hatchback": 40}
## Tuning costs this much of the price list for a cheap vehicle; the hatchback pays it all.
@export var tune_scale: Dictionary[StringName, float] = {&"bicycle": 0.1, &"skateboard": 0.1, &"dirtbike": 0.3,
		&"sportbike": 0.5}
## What each step up costs, and how strong each tier is, the first being as sold.
@export var engine_prices: PackedInt32Array = [4000, 12000, 40000]
@export var engine_strength: PackedFloat32Array = [1.0, 1.12, 1.25, 1.4]
@export var brake_prices: PackedInt32Array = [3000, 9000, 25000]
@export var brake_strength: PackedFloat32Array = [1.0, 1.25, 1.5, 1.8]


func owns(progress: ClientProgress, id: StringName) -> bool:
	return prices[id] == 0 or progress.vehicle(id, "owned", false)


func paint(progress: ClientProgress, id: StringName) -> Color:
	return progress.vehicle(id, "paint", factory_paint[id])


func tier(progress: ClientProgress, id: StringName, part: StringName) -> int:
	return clampi(progress.vehicle(id, part, 0), 0, _prices(part).size())


func strength(progress: ClientProgress, id: StringName, part: StringName) -> float:
	var strengths := engine_strength if part == &"engine" else brake_strength
	return strengths[tier(progress, id, part)]


## What the next tier costs, or 0 at the top.
func next_price(progress: ClientProgress, id: StringName, part: StringName) -> int:
	var at := tier(progress, id, part)
	if at >= _prices(part).size():
		return 0
	var scale: float = tune_scale.get(id, 1.0)
	return maxi(10, int(round(_prices(part)[at] * scale / 10.0)) * 10)


## In the garage rather than out about town.
func is_stored(progress: ClientProgress, id: StringName) -> bool:
	return progress.vehicle(id, "stored", false)


func _prices(part: StringName) -> PackedInt32Array:
	return engine_prices if part == &"engine" else brake_prices
