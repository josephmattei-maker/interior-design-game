# Walkthrough mode: a first-person stroll through the finished house. You start just inside the
# front door, walk with W A S D and the mouse, climb stairs, and use doors and things with E or a
# click. WalkWorld works out what you bump into, WalkDoors moves the doors, and this script is the
# person: it reads the keys, steers the camera and puts the editor away while you walk.
class_name Walkthrough
extends Node3D

## Walkthrough mode began or ended.
signal active_changed(on: bool)

## Keys that keep working while walking: photo, time of day and sound.
const PASS_THROUGH: Array[StringName] = [&"take_photo", &"time_of_day", &"toggle_sound"]
const THEME: Theme = preload("res://data/ui_theme.tres")

## How wide the walking view is, in degrees. The Misc settings page sets it.
const DEFAULT_FOV := 78.0
const FOV_RANGE := Vector2(60.0, 110.0)
static var tiny_next := false
static var fov_choice := DEFAULT_FOV
## Set from the command console (F4).
static var speed_scale := 1.0
static var flying := false

@export var data: HouseData
@export var house: HouseView
@export var things: ObjectView
@export var look: HouseLook
@export var rig: CameraRig
@export var rig_camera: Camera3D
@export var controller: BuildController
## The panels, hidden while walking.
@export var interface: CanvasLayer
## The miniature lens blur, which is made for the dollhouse view, so it is off while walking.
@export var lens: CanvasItem
## Where money and gifts won on a walk go.
@export var client_path: NodePath = ^"../ClientMode"
## The menu Escape opens on a walk.
@export var menu_path: NodePath = ^"../UI/MainMenu"
@export_group("Rewards")
## Seconds before the post can hold money again, and before a pool win pays again.
@export var mail_seconds: float = 600.0
@export var pool_pay_seconds: float = 300.0
@export var pool_prize: int = 150
## How often fresh post holds money or a parcel.
@export var money_chance: float = 0.35
@export var gift_chance: float = 0.12
@export_group("Body")
@export var eye_height: float = 1.62
## How close to a wall the middle of you can get.
@export var radius: float = 0.26
@export var walk_speed: float = 2.0
@export var run_speed: float = 4.2
## Higher values start and stop faster.
@export var acceleration: float = 12.0
## How much the view bobs while walking, in meters, and how fast.
@export var bob_height: float = 0.018
@export var bob_cycles_per_meter: float = 0.55
## How high a jump carries you, and how hard you come down, in meters and m/s squared.
@export var jump_height: float = 0.65
@export var gravity: float = 9.8
## The highest edge you step up onto without jumping, and while in the air.
@export var step_height: float = 0.2
@export var air_step_height: float = 0.12
## How quickly the view settles after stepping up onto something.
@export var step_smoothing: float = 14.0
@export_group("Skateboard")
@export var skate_speed: float = 5.2
@export var skate_boost_speed: float = 7.0
## Lower values roll on for longer.
@export var skate_acceleration: float = 2.2
## Eye height and walking speed while crouching (hold Ctrl or C).
@export var crouch_height: float = 1.0
@export var crouch_speed: float = 1.0
## How quickly you go down and come back up.
@export var crouch_rate: float = 9.0
@export_group("View")
@export var mouse_sensitivity: float = 0.0022
@export var max_pitch_degrees: float = 85.0
## How far away a door can be to open it, in meters.
@export var reach: float = 2.2
## The world round the house, which says where you may walk outdoors.
@export var world_path: NodePath = ^"../World"
@export var townsfolk: Townsfolk
@export var fade_seconds: float = 0.3
## How long a note such as "step back first" stays on screen.
@export var notice_seconds: float = 2.0

var _active := false
var _busy := false
var _world: WalkWorld
var _doors: WalkDoors
var _ceiling := WalkCeiling.new()
var _position := Vector2.ZERO
var _floor := 0
var _ground := 0.0
var _ramp: WalkWorld.Ramp
var _velocity := Vector2.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _bob := 0.0
var _footsteps := Footsteps.new()
var _board := Skateboard.new()
var _bike := Bicycle.new()
var _car := Car.new()
var _dirt := DirtBike.new()
var _sport := SportBike.new()
var _muscle := MuscleCar.new()
var _sedan := SedanCar.new()
var _wagon := WagonCar.new()
var _van := VanCar.new()
var _pickup := PickupCar.new()
var _suv := SuvCar.new()
var _coupe70 := Coupe70Car.new()
var _super_red := SupercarCar.new(&"supercar_red", "red supercar", "supercar_red", 71.0)
var _super_white := SupercarCar.new(&"supercar_white", "white supercar", "supercar_white", 79.0)
var _vehicles: Array[Vehicle] = [_bike, _dirt, _sport, _car, _muscle, _sedan, _wagon, _van, _pickup, _suv, _coupe70, _super_red, _super_white]
# The one you are on or in, or were last.
var _ride: Vehicle = _bike
var _garage: Garage = preload("res://data/garage.tres")
# The shop counter you are at, or empty.
var _counter: StringName
# False while the town is moved for a job, when your vehicles are left at home.
var _about := true
var _riding := false
# True while the phone's camera is up: the screen is bare and a click takes a picture.
var _photo := false
# Seen from behind rather than from the saddle.
var _behind := false
# Looking about from the saddle: turn and tilt away from straight ahead, and for how long untouched.
var _glance := Vector2.ZERO
var _glanced := 0.0
# How far the view still lags behind a step up.
var _step_lag := 0.0
# How far off the floor a jump has you, how fast that is changing, and how far down you are (0 to 1).
var _lift := 0.0
var _rise := 0.0
var _crouch := 0.0
var _aimed := 0
## Clients to call on, set by Visits.
var visits: Visits
# The door you could knock on now, or empty.
var _call := {}
var _notice := ""
var _notice_until := 0.0
# How things were before the walk, so leaving puts them back.
var _was_exterior := false
var _was_interface := true
var _was_lens := true

var _things := WalkInteractions.new()
## The walker's size: 1, or 0.5 for a tiny walk after the TINYPLAYER code.
var _size := 1.0
var _used := {}
var _mail := Mail.new()
var _modal: Control

var _camera := Camera3D.new()
var _overlay := CanvasLayer.new()
var _prompt := Label.new()
var _story := Label.new()
var _fade := ColorRect.new()
var _help := Label.new()


func _ready() -> void:
	add_child(_footsteps)
	add_child(_board)
	for vehicle in _vehicles:
		add_child(vehicle)
	refresh_vehicles.call_deferred()
	_doors = WalkDoors.new()
	_doors.data = data
	_doors.things = things
	add_child(_doors)
	add_child(_ceiling)
	_things.walk = self
	add_child(_things)
	_camera.fov = fov_choice
	_camera.near = 0.05
	add_child(_camera)
	_build_overlay()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_walkthrough", false, true):
		start()


## Leaves the editor and steps into the house, just inside its front door.
func start() -> void:
	if _active or _busy:
		return
	var spawn := _find_spawn()
	if spawn.is_empty():
		Toast.say("Build a room first, then take a walk through it.")
		await get_tree().create_timer(notice_seconds + 1.0).timeout
		return
	_busy = true
	await _fade_to(1.0)
	_enter(spawn)
	await _fade_to(0.0)
	_busy = false


## Goes back to where the walk started from.
func stop() -> void:
	if not _active or _busy:
		return
	_busy = true
	await _fade_to(1.0)
	_leave()
	await _fade_to(0.0)
	_busy = false


## Where you are and where you look, for the save file. Empty when not walking.
func state() -> Dictionary:
	if not _active:
		return {}
	return {"x": _position.x, "y": _position.y, "ground": _ground, "floor": _floor,
			"yaw": _yaw, "pitch": _pitch, "skating": _board.riding, "riding": _riding, "vehicle": String(_ride.id)}


## Your vehicles are at home, so they are out of sight while you are at a client's.
func show_vehicles(on: bool) -> void:
	_about = on
	refresh_vehicles()


## Puts ownership, paint, tuning and what is in the garage on the vehicles.
func refresh_vehicles() -> void:
	var client := get_node_or_null(client_path) as ClientMode
	if client == null:
		return
	var progress := client.progress
	for vehicle in _vehicles:
		var id := vehicle.id
		vehicle.visible = _about and _garage.owns(progress, id) and not _garage.is_stored(progress, id)
		vehicle.paint(_garage.paint(progress, id))
		vehicle.engine = _garage.strength(progress, id, &"engine")
		vehicle.braking = _garage.strength(progress, id, &"brakes")
		# One that has never stood anywhere, just bought or not in the save.
		if vehicle.visible and vehicle.at == Vector2.ZERO:
			_stand(vehicle)
	_board.paint(_garage.paint(progress, &"skateboard"))
	_board.engine = _garage.strength(progress, &"skateboard", &"engine")
	_board.braking = _garage.strength(progress, &"skateboard", &"brakes")
	_solids_moved()


# By the road outside your door.
func _stand(vehicle: Vehicle) -> void:
	var outdoors := get_node(world_path) as World
	var spot := vehicle.home_spot(outdoors.layout, outdoors.lot)
	vehicle.park(spot, -PI / 2.0)
	vehicle.pose(Terrain.height(spot.x, spot.y))
	_solids_moved()


# Parked cars are in the way, so the walk has to know where they are.
func _solids_moved() -> void:
	if _world == null:
		return
	_world.cars.clear()
	for vehicle in _vehicles:
		if vehicle.is_solid() and vehicle.visible and not (_riding and vehicle == _ride):
			_world.cars.append(vehicle)


func _toggle_board() -> void:
	var client := get_node_or_null(client_path) as ClientMode
	if not _board.riding and client != null:
		if not _garage.owns(client.progress, &"skateboard"):
			tell("Buy a skateboard at the shop across the road first.")
			return
		if _garage.is_stored(client.progress, &"skateboard"):
			tell("Your skateboard is in the garage.")
			return
	_board.toggle()


func _open_counter(id: StringName) -> void:
	var client := get_node(client_path) as ClientMode
	if id == Shops.FURNITURE:
		var shop := ShopPanel.new()
		open_modal(shop, func(_control: Control) -> void:
				shop.client = client
				shop.theme = THEME)
		shop.open()
	else:
		var panel := VehiclePanel.new()
		open_modal(panel, func(_control: Control) -> void:
				panel.place = id
				panel.client = client
				panel.garage = _garage
				panel.about = _about
				panel.theme = THEME
				panel.changed.connect(_on_vehicles_changed))
	_modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_modal.grow_vertical = Control.GROW_DIRECTION_BOTH


func _on_vehicles_changed(bring: StringName) -> void:
	refresh_vehicles()
	if _board.riding:
		var client := get_node(client_path) as ClientMode
		if _garage.is_stored(client.progress, &"skateboard"):
			_board.stow()
	for vehicle in _vehicles:
		if vehicle.id == bring:
			_stand(vehicle)
			tell("Your %s is by the road." % vehicle.label)
	_solids_moved()


# ---- The phone ----

func _open_phone() -> void:
	var client := get_node_or_null(client_path) as ClientMode
	if client == null or _busy or _photo:
		return
	var phone := Phone.new()
	open_modal(phone, func(_control: Control) -> void:
			phone.client = client
			phone.walk = self
			phone.visits = visits
			phone.garage = _garage
			phone.theme = THEME)


## Where you are on the ground plan, on foot or in a vehicle.
func player_spot() -> Vector2:
	return _ride.at if _riding else _position


## The town clock, as 1:38 PM.
func clock_text() -> String:
	var hour := townsfolk.hour
	var whole := int(hour)
	return "%d:%02d %s" % [(whole + 11) % 12 + 1, int((hour - whole) * 60.0), "AM" if whole < 12 else "PM"]


## What the map shows: {at (ground plan), label, kind: home, client, shop, garage, vehicle or you}.
func town_marks() -> Array[Dictionary]:
	var outdoors := get_node(world_path) as World
	var marks: Array[Dictionary] = [{"at": Vector2.ZERO, "label": "Home", "kind": &"home"}]
	for call_at in (visits.open_calls() if visits != null else ([] as Array[Dictionary])):
		if not call_at.done:
			marks.append({"at": call_at.door, "kind": &"client",
					"label": call_at.brief.display_name if call_at.brief != null else "New client"})
	for i in Shops.ORDER.size():
		marks.append({"at": outdoors.layout.shop_lot(outdoors.lot, i).get_center(), "kind": &"shop",
				"label": Shops.NAMES[Shops.ORDER[i]]})
	marks.append({"at": outdoors.layout.garage_spot(outdoors.lot), "label": "Garage", "kind": &"garage"})
	for vehicle in _vehicles:
		if vehicle.visible:
			marks.append({"at": vehicle.at, "label": _garage.names[vehicle.id], "kind": &"vehicle"})
	marks.append({"at": player_spot(), "label": "You", "kind": &"you"})
	return marks


## Your vehicles and where they are: {id, name, label, at, out}. out is false when stored or at home.
func vehicle_list() -> Array[Dictionary]:
	var client := get_node(client_path) as ClientMode
	var list: Array[Dictionary] = []
	for vehicle in _vehicles:
		if _garage.owns(client.progress, vehicle.id):
			list.append({"id": vehicle.id, "name": _garage.names[vehicle.id], "at": vehicle.at,
					"out": vehicle.visible, "stored": _garage.is_stored(client.progress, vehicle.id),
					"fee": _garage.call_fees.get(vehicle.id, 0), "driving": _riding and vehicle == _ride})
	return list


## Has a vehicle brought to the nearest road, for a fee. Returns what to tell the player.
func call_vehicle(id: StringName) -> String:
	var client := get_node(client_path) as ClientMode
	for vehicle in _vehicles:
		if vehicle.id != id:
			continue
		if not vehicle.visible:
			return "It is not out. Bring it from the garage post."
		if _riding and vehicle == _ride:
			return "You are in it."
		if not client.spend(_garage.call_fees.get(id, 0), "Called the %s" % vehicle.label):
			return "You cannot pay for that."
		var here := player_spot()
		vehicle.park(here, _yaw)
		_to_road(vehicle)
		_solids_moved()
		var far := vehicle.at.distance_to(here)
		return "Your %s is at the roadside, %d m away." % [vehicle.label, roundi(far)]
	return ""


## The phone's camera: the screen is cleared and a click or Enter takes a picture.
func start_photo_mode() -> void:
	close_modal()
	_photo = true
	_overlay.visible = false
	if visits != null:
		visits.hide_map(true)
	Toast.say("Click or Enter takes a photo. Esc puts the camera away.")
	# The hint goes after a moment, so no message is left to show up in a picture.
	get_tree().create_timer(2.8).timeout.connect(func() -> void:
			if _photo:
				Toast.hush(true))


func _end_photo_mode() -> void:
	_photo = false
	_overlay.visible = true
	Toast.hush(false)
	if visits != null:
		visits.hide_map(false)


# Handles the keys of the camera. True if the event was used.
func _photo_input(event: InputEvent) -> bool:
	var pressed := event.is_pressed() and not event.is_echo()
	if pressed and (event.is_action(&"cancel") or event.is_action(&"phone")):
		get_viewport().set_input_as_handled()
		_end_photo_mode()
		return true
	var click := event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	var enter := event is InputEventKey and (event as InputEventKey).physical_keycode in [KEY_ENTER, KEY_KP_ENTER]
	if pressed and (click or enter):
		get_viewport().set_input_as_handled()
		for down in [true, false]:
			var shot := InputEventAction.new()
			shot.action = &"take_photo"
			shot.pressed = down
			Input.parse_input_event(shot)
		return true
	# Nothing else happens in the street while the camera is up.
	if event is InputEventMouseButton or event.is_action(&"interact") or event.is_action(&"skateboard"):
		get_viewport().set_input_as_handled()
		return true
	return false


## Puts the game's own settings up.
func open_settings() -> void:
	close_modal()
	_pause()
	UiFade.open((get_node(menu_path) as MainMenu).settings)


## On foot in the street with nothing else going on.
func free_to_talk() -> bool:
	return _active and not _busy and not _riding and _modal == null and not _paused()


func has_modal() -> bool:
	return _modal != null


## Where each vehicle stands, for the save file.
func vehicles_state() -> Array:
	return _vehicles.filter(func(vehicle: Vehicle) -> bool: return vehicle.at != Vector2.ZERO).map(
			func(vehicle: Vehicle) -> Dictionary:
				return {"id": String(vehicle.id), "x": vehicle.at.x, "z": vehicle.at.y, "yaw": vehicle.yaw})


func set_vehicles(saved: Array) -> void:
	for vehicle in _vehicles:
		vehicle.park(Vector2.ZERO, 0.0)
		for entry: Variant in saved:
			if entry is Dictionary and entry.get("id") == String(vehicle.id) \
					and entry.has_all(["x", "z", "yaw"]):
				vehicle.park(Vector2(entry.x, entry.z), entry.yaw)
				vehicle.pose(Terrain.height(vehicle.at.x, vehicle.at.y))
	refresh_vehicles()


## How the house was shown before the walk closed it up.
func was_exterior() -> bool:
	return _was_exterior


## Steps straight back into a saved walk.
func resume_at(saved: Dictionary) -> void:
	if _active or _busy or not saved.has_all(["x", "y", "ground", "floor", "yaw", "pitch"]) \
			or data.get_floor(0).tiles.is_empty():
		return
	_busy = true
	await _fade_to(1.0)
	var spot := Vector2(saved.x, saved.y)
	_enter({"position": spot, "yaw": float(saved.yaw)})
	_position = spot
	_floor = clampi(int(saved.floor), 0, HouseData.MAX_FLOORS - 1)
	_pitch = saved.pitch
	_ground = saved.ground
	# Halfway up stairs, the climb is picked up again.
	var stood := _world.stand(spot, _floor, null)
	if stood["ramp"] != null:
		_ramp = stood["ramp"]
		_floor = stood["floor"]
		_ground = stood["y"]
	_story.text = "Floor %d" % (_floor + 1)
	if saved.get("skating", false):
		_toggle_board()
	if saved.get("riding", false):
		for vehicle in _vehicles:
			if String(vehicle.id) == saved.get("vehicle", "bicycle") and vehicle.visible:
				vehicle.park(spot, _yaw)
				_ride = vehicle
				if _stuck(vehicle):
					_to_road(vehicle)
				_mount(vehicle)
	_place_camera()
	await _fade_to(0.0)
	_busy = false


# Escape stops the walk where you stand and brings up the menu.
func _pause() -> void:
	var menu := get_node(menu_path) as MainMenu
	if _busy or menu.is_paused():
		return
	if not menu.resumed.is_connected(_on_resumed):
		menu.resumed.connect(_on_resumed)
	_velocity = Vector2.ZERO
	_overlay.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	townsfolk.out = false
	menu.pause(func() -> void: stop())


func _on_resumed() -> void:
	townsfolk.out = true
	_overlay.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _paused() -> bool:
	return (get_node(menu_path) as MainMenu).is_paused()


func _input(event: InputEvent) -> void:
	# The command box has the keys and the mouse while it is open.
	if not _active or CommandConsole.is_open:
		return
	if _paused():
		# The menu has the mouse and keys. Escape carries on, unless settings are open over it.
		var menu := get_node(menu_path) as MainMenu
		if event is InputEventKey and event.is_pressed() and event.is_action(&"cancel") \
				and not menu.settings.visible:
			get_viewport().set_input_as_handled()
			menu.resume()
		return
	# A menu or a game on screen has the mouse to itself, and no key reaches the house behind it.
	if _modal != null:
		# Typing in the shop's search box goes to the box. Escape still leaves.
		if event is InputEventKey and get_viewport().gui_get_focus_owner() is LineEdit \
				and not event.is_action(&"cancel"):
			return
		if event is InputEventKey:
			get_viewport().set_input_as_handled()
			# E also puts a letter away, the way it opened the box.
			if event.is_pressed() and not event.is_echo() \
					and (event.is_action(&"cancel") or event.is_action(&"toggle_walkthrough")
					or (_modal is Phone and event.is_action(&"phone"))
					or (_modal is LetterView and event.is_action(&"interact"))):
				if _modal is Phone:
					(_modal as Phone).back_or_dismiss(event.is_action(&"cancel"))
				else:
					close_modal()
		return
	for action in PASS_THROUGH:
		if event.is_action(action):
			return
	if _photo and _photo_input(event):
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion and not _busy:
		if _riding:
			var moved := (event as InputEventMouseMotion).relative * mouse_sensitivity
			_glance = Vector2(clampf(_glance.x - moved.x, -2.4, 2.4), clampf(_glance.y - moved.y, -0.9, 0.7))
			_glanced = 0.0
		else:
			_look_around((event as InputEventMouseMotion).relative)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and event.is_action(&"cancel"):
		_pause()
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and event.is_action(&"toggle_walkthrough"):
		stop()
	elif event.is_action_pressed(&"phone") and not event.is_echo():
		_open_phone()
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).physical_keycode == KEY_SPACE:
		# On the bicycle Space is the hand brake, which is read as it is held.
		if not _riding:
			_jump()
	elif _riding and event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).physical_keycode == KEY_V:
		_behind = not _behind
	elif _riding and event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).physical_keycode == KEY_R:
		_back_to_road()
	elif _riding and event.is_action_pressed(&"interact"):
		if not _busy:
			_dismount()
	elif _riding:
		return
	elif event.is_action_pressed(&"skateboard") and not event.is_echo():
		_toggle_board()
	elif event.is_action_pressed(&"interact", false, true) \
			or (event is InputEventMouseButton and event.is_action_pressed(&"select_place")):
		_use()


func _process(delta: float) -> void:
	if not _active or _modal != null or _paused() or CommandConsole.is_open:
		return
	delta = minf(delta, 0.05)
	if _riding:
		_cycle(delta)
		townsfolk.player = _ride.transform * _ride.eye
		return
	townsfolk.player = Vector3(_position.x, _ground + _lift + eye_height * _size, _position.y)
	_walk(delta)
	_stance(delta)
	_place_camera()
	_show_prompt()


func _look_around(relative: Vector2) -> void:
	_yaw = fposmod(_yaw - relative.x * mouse_sensitivity, TAU)
	var limit := deg_to_rad(max_pitch_degrees)
	_pitch = clampf(_pitch - relative.y * mouse_sensitivity, -limit, limit)


func _walk(delta: float) -> void:
	var input := Input.get_vector(&"pan_left", &"pan_right", &"pan_down", &"pan_up")
	var running := Input.is_physical_key_pressed(KEY_SHIFT)
	var speed := run_speed if running else walk_speed
	if _board.riding:
		speed = (skate_boost_speed if running else skate_speed) * _board.engine
	elif _crouching():
		speed = crouch_speed
	speed *= speed_scale
	var forward := Vector2(-sin(_yaw), -cos(_yaw))
	var right := Vector2(cos(_yaw), -sin(_yaw))
	var wish := (right * input.x + forward * input.y).limit_length(1.0) * speed * _size
	# A board takes a moment to get going and rolls on after you let go.
	var grip := skate_acceleration if _board.riding else acceleration
	if _board.riding and wish.length() < _velocity.length():
		grip *= _board.braking
	_velocity = _velocity.lerp(wish, 1.0 - exp(-grip * delta))
	if flying:
		_fly(delta, speed)
		return
	var before := _position
	_move(_velocity * delta)
	var covered := _position.distance_to(before)
	if _board.riding:
		_board.roll(covered / maxf(delta, 0.001), input.x, _lift > 0.0, delta)
		return
	_bob += covered * bob_cycles_per_meter * TAU
	if _lift == 0.0:
		_footsteps.walked(covered / _size, _crouching(), running)


# Straight through walls and over roofs. The floor underneath is kept track of, so turning flying
# off drops you onto whatever is below.
func _fly(delta: float, speed: float) -> void:
	_board.stow()
	var rise := float(Input.is_physical_key_pressed(KEY_SPACE)) - float(Input.is_physical_key_pressed(KEY_CTRL)
			or Input.is_physical_key_pressed(KEY_C))
	var height := _ground + _lift + rise * speed * _size * delta
	var target := _position + _velocity * delta
	if _world.has_floor(target, 0):
		_position = target
	_ramp = null
	_floor = 0
	var upstairs := house.floor_top(1)
	if height >= upstairs - 0.3 and _world.has_floor(_position, 1):
		_floor = 1
	_ground = upstairs if _floor == 1 else float(_world.stand(_position, 0, null)["y"])
	_lift = maxf(height - _ground, 0.0)
	_rise = 0.0
	_step_lag = 0.0
	_story.text = "Floor %d" % (_floor + 1)


func _crouching() -> bool:
	if flying:
		return false
	return Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_C)


# Only from the floor, and not from a crouch.
func _jump() -> void:
	if _lift == 0.0 and not _busy and not flying and not _crouching():
		_rise = sqrt(2.0 * gravity * jump_height * _size)


# The up and down of you: the arc of a jump, and easing into and out of a crouch.
func _stance(delta: float) -> void:
	if not flying and (_rise != 0.0 or _lift > 0.0):
		_rise -= gravity * delta
		_lift += _rise * delta
		if _lift <= 0.0:
			_lift = 0.0
			_rise = 0.0
			_footsteps.land()
	_step_lag = lerpf(_step_lag, 0.0, 1.0 - exp(-step_smoothing * delta))
	_crouch = lerpf(_crouch, 1.0 if _crouching() else 0.0, 1.0 - exp(-crouch_rate * delta))


# Takes a step if the way is clear: slides along walls, climbs stairs, and stops at the edge of
# the floor upstairs.
func _move(step: Vector2) -> void:
	var level := _world.solid_story(_position + step, _floor, _ramp)
	var target := _world.push_out(_position + step, radius * _size, level, _doors.open, true)
	# Furniture blocks only where it is taller than your feet can clear; slide along it.
	var feet := _ground + _lift
	var limit := feet + (step_height if _lift == 0.0 else air_step_height) * _size
	var body := radius * _size * 0.8
	# The top of your head, so a table or a low beam stops you unless you crouch under it.
	var head := feet + (lerpf(eye_height, crouch_height, _crouch) + 0.1) * _size
	var already := _world.in_the_way(_position, body, level, limit, head)
	if _world.in_the_way(target, body, level, limit, head) > already:
		var along_x := Vector2(target.x, _position.y)
		var along_y := Vector2(_position.x, target.y)
		if _world.in_the_way(along_x, body, level, limit, head) <= already:
			target = along_x
			_velocity.y = 0.0
		elif _world.in_the_way(along_y, body, level, limit, head) <= already:
			target = along_y
			_velocity.x = 0.0
		else:
			target = _position
			_velocity = Vector2.ZERO
	var spot := _world.stand(target, _floor, _ramp)
	var story: int = spot["floor"]
	var now := _world.solid_story(target, _floor, _ramp)
	if now != level:
		target = _world.push_out(target, radius * _size, now, _doors.open)
	var ramp: WalkWorld.Ramp = spot["ramp"]
	if ramp == null and not _world.has_floor(target, story):
		_velocity = Vector2.ZERO
		return
	_position = target
	_floor = story
	_ramp = ramp
	var ground: float = spot["y"]
	if ramp == null:
		ground = _world.support(_position, body, story, limit, ground)
		# Off an edge you fall from where you were; up onto a thing the view follows smoothly.
		if ground < feet:
			_lift = feet - ground
		elif ground > _ground:
			_step_lag += ground - maxf(feet, _ground)
			_lift = 0.0
			_rise = maxf(_rise, 0.0)
	_ground = ground
	_story.text = "Floor %d" % (_floor + 1)


func _place_camera() -> void:
	var bob := sin(_bob) * bob_height * clampf(_velocity.length() / walk_speed, 0.0, 1.5)
	if _lift > 0.0:
		bob = 0.0
	var height := (lerpf(eye_height, crouch_height, _crouch) + bob) * _size + _lift - _step_lag
	if _board.riding:
		height += Skateboard.DECK_HEIGHT
		_board.place(Vector3(_position.x, _ground + _lift, _position.y), _yaw)
	_camera.position = Vector3(_position.x, _ground + height, _position.y)
	_camera.rotation = Vector3(_pitch, _yaw, 0.0)


# The door in the middle of the screen, or 0.
func _aim() -> int:
	var origin := _camera.global_position
	var direction := -_camera.global_basis.z
	var id := things.pick(_floor, origin, direction)
	if id == 0 or not _doors.is_door(id):
		return 0
	var object: PlacedObject = data.get_floor(_floor).objects[id]
	var middle := Vector3(object.position.x, origin.y, object.position.y)
	var item := Catalog.get_item(object.item_id)
	var far := origin.distance_to(middle)
	if far > reach + item.size.x / 2.0:
		return 0
	# A wall in between hides it.
	var wall := house.pick_face(_floor, origin, direction)
	if not wall.is_empty() and origin.distance_to(wall["point"]) < far - 0.5:
		return 0
	return id


func _show_prompt() -> void:
	_aimed = _aim()
	_used = {}
	if _aimed == 0:
		var origin := _camera.global_position
		var direction := -_camera.global_basis.z
		_used = _things.aim(_floor, origin, direction)
		var wall := house.pick_face(_floor, origin, direction)
		# A wall in between hides it; things hanging on that wall are just in front of it.
		if not _used.is_empty() and not wall.is_empty() \
				and origin.distance_to(wall["point"]) < float(_used.distance) - 0.25:
			_used = {}
	_call = visits.near(_position) if _aimed == 0 and _used.is_empty() and visits != null else {}
	_counter = &""
	if _aimed == 0 and _used.is_empty() and _call.is_empty() and _floor == 0 and not flying:
		_counter = (get_node(world_path) as World).shops.near(_position)
	if Time.get_ticks_msec() / 1000.0 < _notice_until:
		_prompt.text = _notice
		return
	if not _counter.is_empty():
		_prompt.text = "%s to open the %s" % [_key_of(&"interact"), Shops.NAMES[_counter].to_lower()]
		return
	if not _call.is_empty():
		_prompt.text = "%s to knock" % _key_of(&"interact")
		return
	if _aimed == 0:
		if _used.is_empty():
			var near := _vehicle_near()
			_prompt.text = "" if near == null else "%s to %s the %s" % [_key_of(&"interact"),
					near.board_verb, near.label]
		else:
			_prompt.text = "%s to %s the %s" % [_key_of(&"interact"), _used.verb, _used.name]
		return
	var verb := "close" if _doors.open.get(_aimed, false) else "open"
	_prompt.text = "%s to %s the %s" % [_key_of(&"interact"), verb, _doors.name_of(_aimed)]


## E or a click on whatever is in the middle of the view.
func _use() -> void:
	if _busy:
		return
	if not _call.is_empty():
		visits.knock(_call)
		return
	if not _counter.is_empty():
		_open_counter(_counter)
		return
	var near := _vehicle_near()
	if near != null and _aimed == 0 and _used.is_empty():
		_mount(near)
		return
	if _aimed == 0:
		if not _used.is_empty():
			_things.use(_used.id, _floor)
		return
	var in_way := _world.touches_door(_aimed, _position, radius * _size + 0.2, _floor) \
			or _world.touches_door(_doors.partner(_aimed), _position, radius * _size + 0.2, _floor)
	if _doors.open.get(_aimed, false) and in_way:
		tell("Step back first, you are in the way.")
		get_tree().call_group(&"ui_sounds", &"refuse")
		return
	_doors.toggle(_aimed, _camera.global_position)


# The vehicle near enough to board, on the same level and out of doors, or null.
func _vehicle_near() -> Vehicle:
	if flying or _floor != 0 or _lift != 0.0 or _size != 1.0:
		return null
	for vehicle in _vehicles:
		# How far you are from its sides or ends.
		var local := (_position - vehicle.at).rotated(vehicle.yaw)
		var gap := local.distance_to(local.clamp(-vehicle.half_size, vehicle.half_size))
		if vehicle.visible and gap < 0.9 and _clear_between(vehicle.at, _position):
			return vehicle
	return null


# True if no wall, fence or house floor lies on the straight line.
func _clear_between(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(ceili(from.distance_to(to) / 0.05), 1)
	for i in steps + 1:
		var point := from.lerp(to, float(i) / steps)
		if data.get_floor(0).tiles.has(HouseSpace.cell_at(point)) \
				or _world.push_out(point, 0.03, 0, _doors.open).distance_to(point) > 0.005:
			return false
	return true


# True if the vehicle stands in something solid, in the house or out of town.
func _stuck(vehicle: Vehicle) -> bool:
	for along in vehicle.bumpers():
		var point := vehicle.at + vehicle.forward() * along
		if data.get_floor(0).tiles.has(HouseSpace.cell_at(point)) or not _world.has_floor(point, 0) \
				or _world.push_out(point, vehicle.radius / 2.0, 0, _doors.open).distance_to(point) > 0.05:
			return true
	return false


func _mount(vehicle: Vehicle) -> void:
	_ride = vehicle
	_riding = true
	_board.stow()
	_size = 1.0
	_velocity = Vector2.ZERO
	_crouch = 0.0
	_step_lag = 0.0
	_glance = Vector2(0.0, -0.2)
	_solids_moved()
	_help.text = ("W go   ·   S brake, back   ·   A D steer   ·   Shift sprint   ·   Space hand brake   ·   " \
			if vehicle == _bike or vehicle == _dirt or vehicle == _sport else "W go   ·   S brake, reverse   ·   A D steer   ·   Space hand brake   ·   ") \
			+ "V view   ·   R back to road   ·   %s %s   ·   Esc: menu" \
			% [_key_of(&"interact"), "get off" if vehicle == _bike or vehicle == _dirt or vehicle == _sport else "get out"]
	_position = vehicle.at
	_ride_camera()
	get_tree().call_group(&"ui_sounds", &"put_down")


# Off on the right of it, or the left if something is there.
func _dismount() -> void:
	_riding = false
	# From here a parked car is solid again, so nowhere inside it will do.
	_solids_moved()
	var right := Vector2(cos(_ride.yaw), -sin(_ride.yaw))
	var aside := _ride.half_size.x + 0.45
	var ahead := _ride.half_size.y + 0.45
	var spot := _ride.at
	var found := false
	for step: Vector2 in [right * aside, -right * aside, -_ride.forward() * ahead, _ride.forward() * ahead]:
		var there := _world.push_out(_ride.at + step, radius, 0, _doors.open, true)
		# The line starts at its middle, so a fence beside it is not stepped through.
		if there.distance_to(_ride.at) >= 0.4 and _world.has_floor(there, 0) \
				and _world.push_out(there, radius, 0, _doors.open).distance_to(there) < 0.02 \
				and _clear_between(_ride.at, there):
			spot = there
			found = true
			break
	if not found and _ride.is_solid():
		_riding = true
		_solids_moved()
		tell("No room to get out here.")
		return
	_ride.set_driven(false, false)
	_ride.park(_ride.at, _ride.yaw)
	_ground = _world.stand(spot, 0, null)["y"]
	_ride.pose(_world.stand(_ride.at, 0, null)["y"])
	_position = _world.push_out(spot, radius, 0, _doors.open, true)
	_yaw = _ride.yaw
	_pitch = -0.3
	_help.text = _help_text("E or click: use things   ·   ", "leave")
	_place_camera()
	get_tree().call_group(&"ui_sounds", &"put_down")


func _cycle(delta: float) -> void:
	var input := Input.get_vector(&"pan_left", &"pan_right", &"pan_down", &"pan_up")
	var outdoors := get_node(world_path) as World
	var plan := outdoors.layout.town(outdoors.lot)
	_ride.ride(delta, signf(input.y), signf(input.x), Input.is_physical_key_pressed(KEY_SHIFT),
			Input.is_physical_key_pressed(KEY_SPACE), not plan.paved(_ride.at.x, _ride.at.y),
			_world, data, _doors.open)
	_position = _ride.at
	_ground = _world.stand(_position, 0, null)["y"]
	_floor = 0
	_glanced += delta
	if _glanced > 1.5 and absf(_ride.speed) > 1.0:
		_glance = _glance.lerp(Vector2(0.0, -0.2), 1.0 - exp(-3.0 * delta))
	_ride_camera()
	_prompt.text = _notice if Time.get_ticks_msec() / 1000.0 < _notice_until else ""


func _ride_camera() -> void:
	# Sunset and night, the looks after the first, are when the lamps come on.
	var day := get_node_or_null(^"../DayCycle") as DayCycle
	_ride.dark = day != null and day.index >= 1
	_ride.set_driven(true, _behind)
	_ride.pose(_ground)
	# Kept up to date so that leaving, pausing or saving mid-ride looks the way the bike goes.
	_yaw = _ride.yaw
	_pitch = 0.0
	var look_yaw := _ride.yaw + _glance.x
	var forward := Vector2(-sin(look_yaw), -cos(look_yaw))
	if _behind:
		# Only as far back as there is open air, so a wall never comes between.
		var spot := _ride.at
		for i in range(1, ceili(_ride.chase / 0.2) + 1):
			var there := _ride.at - forward * (i * 0.2)
			if data.get_floor(0).tiles.has(HouseSpace.cell_at(there)) \
					or _world.push_out(there, 0.12, 0, _doors.open).distance_to(there) > 0.01:
				break
			spot = there
		var high := _ground + _ride.chase_height - _glance.y * 1.5
		_camera.position = Vector3(spot.x, high, spot.y)
		_camera.look_at(Vector3(_ride.at.x, _ground + _ride.look_height, _ride.at.y))
	else:
		# The rider's or driver's eyes, moving with the vehicle.
		var eye: Vector3 = _ride.transform * _ride.eye
		# Leaning into a turn beside a wall must not carry them through it.
		var clear := _world.push_out(Vector2(eye.x, eye.z), 0.12, 0, _doors.open)
		_camera.position = Vector3(clear.x, eye.y, clear.y)
		_camera.rotation = Vector3(_glance.y - 0.14, look_yaw, 0.0)


# The nearest bit of street, for a vehicle that is stuck or lost.
func _back_to_road() -> void:
	_to_road(_ride)
	_position = _ride.at
	_ground = _world.stand(_position, 0, null)["y"]
	_ride_camera()


func _to_road(vehicle: Vehicle) -> void:
	var outdoors := get_node(world_path) as World
	var best := INF
	var spot := vehicle.at
	var way := Vector2.RIGHT
	for street in outdoors.layout.town(outdoors.lot).streets:
		for i in street.points.size():
			# The right-hand side of the way it is heading.
			var along := street.ways[i] * (1.0 if street.ways[i].dot(vehicle.forward()) >= 0.0 else -1.0)
			var lane := street.points[i] - along.orthogonal() * street.width / 4.0
			var far := lane.distance_squared_to(vehicle.at)
			if far < best and TownPlan.BOUNDS.has_point(lane):
				best = far
				spot = lane
				way = along
	vehicle.park(spot, atan2(-way.x, -way.y))
	vehicle.pose(_world.stand(spot, 0, null)["y"])


## Shows a line under the middle of the screen for a moment.
func tell(text: String) -> void:
	_notice = text
	_notice_until = Time.get_ticks_msec() / 1000.0 + notice_seconds + text.length() * 0.02


## A sound coming from a spot in the house. The caller frees it, unless it plays just once.
func add_sound(stream: AudioStream, at: Vector3, looping: bool) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.bus = &"Effects"
	player.stream = stream
	player.position = at
	player.unit_size = 5.0
	player.max_distance = 30.0
	add_child(player)
	if looping:
		player.finished.connect(player.play)
	player.play()
	return player


## Frees the mouse for a menu or game. setup gets the control before it is shown.
func open_modal(control: Control, setup: Callable) -> void:
	close_modal()
	_modal = control
	setup.call(control)
	control.connect(&"closed", close_modal)
	# A click beside a small menu must not reach the build tools.
	if control is MusicMenu:
		var shade := Control.new()
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_overlay.add_child(shade)
		control.tree_exited.connect(shade.queue_free)
	_overlay.add_child(control)
	if control is MusicMenu:
		control.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		control.grow_horizontal = Control.GROW_DIRECTION_BOTH
		control.grow_vertical = Control.GROW_DIRECTION_BOTH
	_velocity = Vector2.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Small popups come up into place; full screen ones only fade, and raise their own contents.
	if control is MusicMenu:
		UiFade.pop(control)
	else:
		control.modulate.a = 0.0
		control.create_tween().tween_property(control, ^"modulate:a", 1.0, UiFade.IN_SECONDS)


## Whether a walk is on.
func is_active() -> bool:
	return _active


func close_modal() -> void:
	if _modal == null:
		return
	_modal.queue_free()
	_modal = null
	if _active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The mailbox: always something to read, now and then with money or a parcel inside.
func check_mail(at: Vector3) -> void:
	var client := get_node_or_null(client_path) as ClientMode
	if client == null:
		return
	var letter := _mail.next_letter(client)
	var gift: ItemDef = null
	if client.ready_again(&"mail", mail_seconds):
		var roll := randf()
		if roll < gift_chance:
			gift = client.gift_item()
		elif roll < gift_chance + money_chance:
			var money := randi_range(2, 12) * 10
			client.earn(money)
			letter["enclosed"] = money
	if gift != null:
		letter["gift"] = true
	open_modal(LetterView.new(), func(view: LetterView) -> void:
			view.setup(letter)
			view.parcel_opened.connect(_open_parcel.bind(gift)))


func _open_parcel(gift: ItemDef) -> void:
	open_modal(UnlockReveal.new(), func(reveal: UnlockReveal) -> void:
			reveal.setup([gift], "A parcel for you!"))


func win_pool() -> void:
	var client := get_node_or_null(client_path) as ClientMode
	if client == null:
		return
	if client.ready_again(&"pool", pool_pay_seconds):
		client.earn(pool_prize)
		tell("You won %s!" % MoneyText.of(pool_prize))
	else:
		tell("A fine win. The prize pot fills up again in a few minutes.")


func _enter(spawn: Dictionary) -> void:
	refresh_vehicles()
	_was_exterior = house.is_exterior()
	_was_interface = interface.visible
	_was_lens = lens.visible
	# Full walls, every story and the roof, so rooms are closed in.
	house.set_exterior(true)
	interface.visible = false
	lens.visible = false
	controller.put_tools_away()
	controller.process_mode = Node.PROCESS_MODE_DISABLED
	rig.process_mode = Node.PROCESS_MODE_DISABLED
	_world = WalkWorld.new(data, house, look)
	var outdoors := get_node(world_path) as World
	_world.open_to(outdoors.walkable())
	outdoors.add_solids(_world)
	_world.people = townsfolk.bodies
	townsfolk.out = true
	_doors.build()
	_solids_moved()
	# The house may have changed since a vehicle was left there.
	for vehicle in _vehicles:
		if vehicle.visible and _stuck(vehicle):
			_to_road(vehicle)
	_things.begin()
	_ceiling.build(data, house)
	_story.text = "Floor 1"
	_story.visible = HouseData.MAX_FLOORS > 1 and not data.get_floor(1).tiles.is_empty()
	_help.text = _help_text("E or click: use things   ·   ", "leave")
	_begin(spawn["position"], spawn["yaw"], house.floor_top(0), 1600.0)
	get_tree().call_group(&"soundscape", &"walking", true)


# Stands the walker up and takes over the screen and the mouse.
func _begin(spot: Vector2, yaw: float, ground: float, far: float) -> void:
	_camera.fov = fov_choice
	_camera.far = far
	_floor = 0
	_ramp = null
	_ground = ground
	_position = _world.push_out(spot, radius, 0, _doors.open)
	_yaw = yaw
	_pitch = 0.0
	_velocity = Vector2.ZERO
	_bob = 0.0
	_lift = 0.0
	_rise = 0.0
	_crouch = 0.0
	_step_lag = 0.0
	_board.stow()
	_riding = false
	_photo = false
	_call = {}
	for vehicle in _vehicles:
		vehicle.set_driven(false, false)
	_solids_moved()
	_size = 0.5 if tiny_next else 1.0
	tiny_next = false
	_prompt.text = ""
	_notice_until = 0.0
	_place_camera()
	_camera.make_current()
	_overlay.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_active = true
	active_changed.emit(true)


func _leave() -> void:
	townsfolk.player = Vector3.INF
	townsfolk.out = false
	_riding = false
	for vehicle in _vehicles:
		vehicle.set_driven(false, false)
		vehicle.park(vehicle.at, vehicle.yaw)
		vehicle.pose(Terrain.height(vehicle.at.x, vehicle.at.y))
	_active = false
	_board.stow()
	close_modal()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_overlay.visible = false
	lens.visible = _was_lens
	_things.reset()
	_doors.clear()
	_ceiling.clear()
	house.set_exterior(_was_exterior)
	interface.visible = _was_interface
	controller.process_mode = Node.PROCESS_MODE_INHERIT
	rig.process_mode = Node.PROCESS_MODE_INHERIT
	rig_camera.make_current()
	get_tree().call_group(&"soundscape", &"walking", false)
	active_changed.emit(false)


# Where the walk begins: just inside a door that leads outside, looking into the house. Without
# such a door, the middle of the biggest room.
func _find_spawn() -> Dictionary:
	var story := data.get_floor(0)
	if story.tiles.is_empty():
		return {}
	for object: PlacedObject in story.objects.values():
		if not WalkDoors.KINDS.has(object.item_id):
			continue
		var beside := WallEdge.tiles_beside(object.edge)
		var low_inside := data.indoor(0, beside[0])
		if low_inside == data.indoor(0, beside[1]):
			continue
		var across := Vector2(0, 1) if object.edge.z == WallEdge.Axis.X else Vector2(1, 0)
		var inward := -across if low_inside else across
		return {"position": object.position + inward, "yaw": atan2(-inward.x, -inward.y)}
	var biggest: Array[Vector2i] = []
	for space in data.get_spaces(0):
		if space.size() > biggest.size():
			biggest.assign(space)
	var middle := Vector2.ZERO
	for cell in biggest:
		middle += HouseSpace.corner(cell) + Vector2.ONE * HouseSpace.cell / 2.0
	middle /= biggest.size()
	return {"position": middle, "yaw": 0.0}


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, ^"color:a", alpha, fade_seconds)
	await tween.finished


func _key_of(action: StringName) -> String:
	var events := InputMap.action_get_events(action)
	return ShortcutsPanel.key_name(events[0]) if not events.is_empty() else "?"


func _build_overlay() -> void:
	_overlay.layer = 5
	_overlay.visible = false
	add_child(_overlay)
	var dot := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, 0.8)
	style.set_corner_radius_all(4)
	style.set_border_width_all(1)
	style.border_color = Color(0.0, 0.0, 0.0, 0.5)
	dot.add_theme_stylebox_override(&"panel", style)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.custom_minimum_size = Vector2(8, 8)
	dot.offset_left = -4.0
	dot.offset_right = 4.0
	dot.offset_top = -4.0
	dot.offset_bottom = 4.0
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(dot)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.offset_left = -300.0
	_prompt.offset_right = 300.0
	_prompt.offset_top = 28.0
	_prompt.offset_bottom = 64.0
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_text(_prompt, 22)
	_overlay.add_child(_prompt)
	_story.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_story.offset_left = 24.0
	_story.offset_top = 18.0
	_style_text(_story, 22)
	_overlay.add_child(_story)
	var bar := PanelContainer.new()
	bar.theme = THEME
	bar.theme_type_variation = &"Bar"
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -18.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(_help)
	_overlay.add_child(bar)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 50
	add_child(fade_layer)
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade)


func _help_text(extra: String, leaving: String) -> String:
	return "W A S D walk   ·   Shift run   ·   Space jump   ·   Ctrl or C crouch   ·   X skateboard   ·   Mouse look   ·   %s%s: %s   ·   Esc: menu" \
			% [extra, _key_of(&"toggle_walkthrough"), leaving]


func _style_text(label: Label, size: int) -> void:
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", Color.WHITE)
	label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override(&"outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
