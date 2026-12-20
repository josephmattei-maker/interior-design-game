# Everyone who lives in the town: the clock their days run by, each one's routine, and the few
# bodies that show whoever is near enough to see.
class_name Townsfolk
extends Node3D

## Real seconds in an hour of the clock.
const HOUR_SECONDS := 120.0
## How many live here at a density of 1.
const POPULATION := 150
const MAX_BODIES := 32
## Who is who: as many as the busiest setting asks for.
const CAST: Cast = preload("res://data/cast.tres")
## How far one leg of a stroll may go.
const STROLL_REACH := 220.0
## Meters within which a person gets a body.
const SEEN := 90.0
## Milliseconds a frame for finding people their way, so that a jump of the clock never stutters.
const SETTLE_BUDGET := 3.0
## The hours each look starts, and the hour the time key jumps to: day, sunset, night.
const LOOK_STARTS: Array[float] = [6.0, 18.0, 21.0]
const LOOK_HOURS: Array[float] = [9.0, 18.0, 22.0]

## The one value for how busy the town is. The Misc settings page sets it; time of day could too.
static var density := 1.0

@export var world: World
@export var day: DayCycle

var hour := 9.0
## The clock only runs while you are out in the town.
var out := false
var player := Vector3.INF
var residents: Array[Resident] = []
## Every body made so far, shown or spare.
var bodies: Array[Townsperson] = []

var _map := WalkMap.new()
var _plan: TownPlan
var _saved: Array = []
var _density := -1.0
# Points along both pavements of every street, for strolls to head for.
var _pavements := PackedVector2Array()
var _random := RandomNumberGenerator.new()
var _until_deal := 0.0
# Those still to be put where the clock has them.
var _unsettled: Array[Resident] = []


func _ready() -> void:
	add_child(_map)
	day.time_changed.connect(_on_look_changed)
	_build.call_deferred()


func _build() -> void:
	_plan = world.layout.town(world.lot)
	_map.build(_plan)
	for street in _plan.streets:
		for i in range(0, street.points.size(), 4):
			var off := street.ways[i].orthogonal() * (street.width + street.pavement) / 2.0
			for spot: Vector2 in [street.points[i] + off, street.points[i] - off]:
				if TownPlan.BOUNDS.has_point(spot) and not _plan.on_road(spot, null):
					_pavements.append(spot)


## Which look goes with an hour.
static func look_at_hour(at: float) -> int:
	for i in range(LOOK_STARTS.size() - 1, -1, -1):
		if at >= LOOK_STARTS[i]:
			return i
	return LOOK_STARTS.size() - 1


## Sets the clock and puts everyone where their day has them by then.
func set_hour(to: float) -> void:
	hour = fposmod(to, 24.0)
	_saved = []
	_unsettle()


func state() -> Array:
	# Not everyone is placed yet: what was loaded still stands.
	if residents.is_empty() or not (_saved.is_empty() or _unsettled.is_empty()):
		return _saved
	var list: Array = []
	for resident in residents:
		list.append([snappedf(resident.at.x, 0.01), snappedf(resident.at.y, 0.01), resident.doing])
	return list


## Where people were when the game was saved. Call after set_hour.
func restore(saved: Array) -> void:
	_saved = saved


func _process(delta: float) -> void:
	if _plan == null or not _map.ready_to_use():
		return
	if _density != density:
		_populate()
	_settle_some()
	if out:
		hour = fposmod(hour + delta / HOUR_SECONDS, 24.0)
		day.show_time(look_at_hour(hour))
	var camera := get_viewport().get_camera_3d()
	var seen_from := camera.global_position if camera else Vector3.ZERO
	for resident in residents:
		if resident.doing == -1:
			continue
		# A stroll goes nowhere by the clock, so it carries on while the clock is stopped.
		resident.frozen = not out and resident.doing != DailySchedule.Activity.STROLL
		if resident.frozen:
			continue
		var wanted := resident.wanted(hour)
		if wanted != resident.doing:
			_send(resident, wanted)
		elif resident.arrived() and wanted == DailySchedule.Activity.STROLL:
			_stroll_on(resident)
			resident.pause = 2.5
			_send(resident, wanted)
	_until_deal -= delta
	if _until_deal <= 0.0:
		_until_deal = 0.4
		_deal(seen_from)
	var shown: Dictionary[Resident, bool] = {}
	for body in bodies:
		if body.resident:
			shown[body.resident] = true
			body.player = player
			body.live(delta, seen_from)
			if not body.resident.outdoors():
				body.take(null)
	# The rest get on with it unseen.
	for resident in residents:
		if not shown.has(resident) and not resident.frozen:
			if resident.pause > 0.0:
				resident.pause -= delta
			else:
				resident.advance(Person.STRIDE_SPEED * delta)


# Sets someone off to where the activity takes them: out of the door, along the pavements and in.
func _send(resident: Resident, activity: DailySchedule.Activity) -> void:
	var first := resident.doing == -1
	resident.doing = activity
	var spot := resident.place(activity)
	var door := spot[0]
	var kerb := spot[1]
	if first:
		resident.at = door
	var path := PackedVector2Array()
	# Already there: nobody steps out only to go back in.
	if resident.at.distance_to(door) < 0.6:
		resident.path = path
		resident.step = 0
		return
	# From indoors, the pavement outside comes first.
	var from := resident.at
	for known: Array[Vector2] in [resident.home, resident.work, resident.shop]:
		if from.distance_to(known[0]) < 0.6:
			from = known[1]
			path.append(from)
			break
	if from.distance_to(kerb) > 0.6:
		path.append_array(_map.path(from, kerb))
	path.append(door)
	resident.path = path
	resident.step = 0


# Where a stroll goes next: anywhere in town not too far on. The neighbour keeps to your street.
func _stroll_on(resident: Resident) -> void:
	resident.turn_back()
	if resident == residents[0]:
		return
	for i in 8:
		var spot := _pavements[_random.randi() % _pavements.size()]
		if spot.distance_to(resident.at) < STROLL_REACH:
			resident.head_for(spot)
			return


# Puts someone as far along their way as the clock says they are.
func _settle(resident: Resident) -> void:
	var now := resident.wanted(hour)
	var time := resident.hour_of_day(hour)
	var before := resident.schedule.activity(fposmod(time - resident.schedule.since(time) - 0.01, 24.0))
	resident.doing = -1
	resident.pause = 0.0
	resident.at = resident.place(before)[0]
	resident.doing = before
	_send(resident, now)
	var far := resident.schedule.since(time) * HOUR_SECONDS * Person.STRIDE_SPEED
	if now == DailySchedule.Activity.STROLL:
		# Somewhere along the way, not all waiting at the far end of it.
		far = minf(far, _random.randf() * STROLL_REACH)
	resident.advance(far)


# Takes everyone off the street, to be placed again a few each frame.
func _unsettle() -> void:
	for body in bodies:
		body.take(null)
	for resident in residents:
		resident.doing = -1
		resident.path = PackedVector2Array()
		resident.step = 0
	_unsettled = residents.duplicate()
	_unsettled.reverse()
	_until_deal = 0.0


func _settle_some() -> void:
	var start := Time.get_ticks_usec()
	while not _unsettled.is_empty() and Time.get_ticks_usec() - start < SETTLE_BUDGET * 1000.0:
		var resident: Resident = _unsettled.pop_back()
		_settle(resident)
		var index := residents.find(resident)
		if index < _saved.size():
			_put_back(resident, _saved[index])
		if _unsettled.is_empty():
			_saved = []


# Where the save had them, and on their way again from there.
func _put_back(resident: Resident, entry: Variant) -> void:
	if not (entry is Array and entry.size() == 3 and entry.all(func(v: Variant) -> bool: return v is float or v is int)):
		return
	var at := Vector2(entry[0], entry[1])
	if not at.is_finite() or not TownPlan.BOUNDS.has_point(at):
		return
	resident.at = at
	resident.doing = -2
	_send(resident, resident.wanted(hour))


# The same town gets the same people, however many the slider asks for.
func _populate() -> void:
	_density = density
	var count := roundi(POPULATION * clampf(density, 0.0, 2.0))
	var random := RandomNumberGenerator.new()
	random.seed = world.layout.town_seed
	var houses: Array[TownPlan.Lot] = []
	var shops: Array[TownPlan.Lot] = []
	var works: Array[TownPlan.Lot] = []
	for lot in _plan.lots:
		if lot.kind == TownPlan.Kind.HOUSE:
			houses.append(lot)
		elif lot.kind == TownPlan.Kind.SHOP:
			shops.append(lot)
		else:
			works.append(lot)
	var kinds: Array[DailySchedule] = []
	for kind: String in ["worker", "worker", "worker", "retired", "retired", "late", "late", "stroller", "night"]:
		kinds.append(load("res://data/schedules/%s.tres" % kind))
	var made: Array[Resident] = []
	for i in count:
		var resident := Resident.new()
		resident.profile = CAST.people[i]
		resident.schedule = kinds[random.randi() % kinds.size()]
		resident.offset = random.randf_range(-0.6, 0.6)
		resident.home = _doorstep(houses[random.randi() % houses.size()])
		resident.work = _doorstep(works[random.randi() % works.size()])
		resident.shop = _doorstep(shops[random.randi() % shops.size()])
		resident.stroll = [resident.home[1],
				_pavements[random.randi() % _pavements.size()]]
		if i == 0:
			_make_neighbour(resident)
		made.append(resident)
	residents = made
	_unsettle()


# The first of them is always out on your street, in sight of your front door.
func _make_neighbour(resident: Resident) -> void:
	var street := _plan.streets[0]
	var z := street.points[0].y + street.width / 2.0 + street.pavement / 2.0
	resident.schedule = load("res://data/schedules/stroller.tres")
	resident.offset = 0.0
	resident.stroll = [Vector2(4.0, z), Vector2(16.0, z)]
	resident.home = [resident.stroll[0], resident.stroll[0]]


func _doorstep(lot: TownPlan.Lot) -> Array[Vector2]:
	var front := Vector2(sin(lot.yaw), cos(lot.yaw))
	# The hall and the gas station stand back from any street, so the pavement is looked for.
	return [lot.centre + front * 3.0, _pavement_near(lot.centre + front * (lot.size.y / 2.0 + 1.0), 0.0)]


# A spot along the same street, about this far off.
func _pavement_near(at: Vector2, far: float) -> Vector2:
	var nearest: TownPlan.Street = _plan.streets[0]
	var index := 0
	var best := INF
	for street in _plan.streets:
		for i in street.points.size():
			var gap := street.points[i].distance_squared_to(at)
			if gap < best:
				best = gap
				nearest = street
				index = i
	var side := nearest.ways[index].orthogonal()
	var which := 1.0 if side.dot(at - nearest.points[index]) > 0.0 else -1.0
	var other := index + int(far) if index + int(far) < nearest.points.size() else index - int(far)
	other = clampi(other, 0, nearest.points.size() - 1)
	return nearest.points[other] + nearest.ways[other].orthogonal() * which \
			* (nearest.width + nearest.pavement) / 2.0


# Gives the bodies to the nearest of those out of doors.
func _deal(seen_from: Vector3) -> void:
	var here := Vector2(seen_from.x, seen_from.z)
	var near: Array[Resident] = []
	for resident in residents:
		if resident.outdoors() and resident.at.distance_to(here) < SEEN:
			near.append(resident)
	near.sort_custom(func(a: Resident, b: Resident) -> bool:
			return a.at.distance_squared_to(here) < b.at.distance_squared_to(here))
	if near.size() > MAX_BODIES:
		near.resize(MAX_BODIES)
	var spare: Array[Townsperson] = []
	var has: Dictionary[Resident, bool] = {}
	for body in bodies:
		if body.resident and near.has(body.resident):
			has[body.resident] = true
		else:
			if body.resident:
				body.take(null)
			spare.append(body)
	var made := 0
	for resident in near:
		if has.has(resident):
			continue
		if spare.is_empty():
			# A few new ones at a time, so that nothing stutters.
			if made == 3 or bodies.size() >= MAX_BODIES:
				continue
			var body := Townsperson.new()
			add_child(body)
			bodies.append(body)
			spare.append(body)
			made += 1
		spare.pop_back().take(resident)


func _on_look_changed(index: int, _time: TimeOfDay) -> void:
	# The player chose a look the clock does not agree with, so the clock jumps to it.
	if look_at_hour(hour) != index:
		set_hour(LOOK_HOURS[index])
