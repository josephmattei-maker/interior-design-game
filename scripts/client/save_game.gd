# Keeps where you are, so starting again carries on from there: the My Home house, the job in hand,
# the view, the time of day and a walk. Money, stars and land are kept by ClientProgress as they
# change. Written on a timer, on quit and when you ask.
class_name SaveGame
extends Node

## The saved game is on screen.
signal restored

const VERSION := 1
const GROUP := &"save_game"

@export var data: HouseData
@export var client: ClientMode
@export var controller: BuildController
@export var house: HouseView
@export var rig: CameraRig
@export var day: DayCycle
@export var walk: Walkthrough
@export var saves: SavesPanel
@export var view: ViewBar
@export var file := "user://save.json"

## Minutes between autosaves, 0 for none. The Misc settings page sets it.
static var autosave_minutes := 2.0

# A walk that was saved, until you choose to go on with it or do something else.
var _waiting_walk := {}
var _loaded := false
var _since_save := 0.0
# A save from a newer game is left alone, so nothing is written over it.
var _locked := false
var _ready_to_save := false
var _job: ClientBrief
# Set once a failed save has been reported on the way out, so asking again does quit.
var _warned := false


func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	client.changed.connect(_on_job_changed)
	# A new walk takes the place of the saved one.
	walk.active_changed.connect(func(on: bool) -> void:
			if on:
				forget_walk())
	_restore.call_deferred()


func _process(delta: float) -> void:
	if autosave_minutes <= 0.0:
		return
	_since_save += delta / maxf(Engine.time_scale, 0.001)
	if _since_save >= autosave_minutes * 60.0:
		save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


func quit_game() -> void:
	if not _locked and _ready_to_save and not save() and not _warned:
		_warned = true
		Toast.say("The game could not be saved. Quit again to leave anyway.")
		return
	get_tree().quit()


## True when a saved game was loaded, so there is something to continue.
func was_loaded() -> bool:
	return _loaded


## True when a saved walk is waiting to be gone on with.
func has_waiting_walk() -> bool:
	return not _waiting_walk.is_empty()


## Goes back onto the saved walk, if there was one. It is kept until the walk has begun.
func resume() -> void:
	if not _waiting_walk.is_empty():
		walk.resume_at(_waiting_walk)


func forget_walk() -> void:
	_waiting_walk = {}


## Writes everything down. False if it could not be.
func save() -> bool:
	_since_save = 0.0
	if _locked or not _ready_to_save:
		return false
	client.keep()
	var job: Variant = null
	if client.brief != null:
		job = {"id": String(client.brief.id), "random": client.brief.random,
				"house": HouseFile.to_text(data)}
		# A made-up client is in no folder, so the whole brief is kept, in a file of its own.
		if client.brief.random and ResourceSaver.save(client.brief, _client_file(job.id)) != OK:
			return false
	var walking := walk.state()
	var saved := {"version": VERSION, "house": client.free_house(), "slot": saves.current,
			"job": job, "time": day.index, "floor": controller.active_floor,
			"exterior": walk.was_exterior() if not walking.is_empty() else house.is_exterior(),
			"view": rig.state(),
			"walk": walking if not walking.is_empty() else _waiting_walk,
			"vehicles": walk.vehicles_state(), "people": walk.townsfolk.state(),
			"hour": walk.townsfolk.hour}
	# Written beside the old file first, so a failed save cannot spoil a good one.
	var temporary := file + ".tmp"
	var out := FileAccess.open(temporary, FileAccess.WRITE)
	if out == null or not out.store_string(JSON.stringify(saved)):
		return false
	out.close()
	if FileAccess.file_exists(file) and DirAccess.rename_absolute(file, file + ".bak") != OK:
		return false
	return DirAccess.rename_absolute(temporary, file) == OK


## After the account is reset, the copy from before it must not come back.
func drop_old_copy() -> void:
	if save():
		DirAccess.remove_absolute(file + ".bak")


func _on_job_changed(brief: ClientBrief, _report: Dictionary) -> void:
	# Starting or ending a job is saved at once, so pay and job never disagree; building inside
	# one waits for the timer.
	if brief != _job:
		_job = brief
		if _ready_to_save:
			forget_walk()
		save()


func _client_file(id: String) -> String:
	return file.get_base_dir().path_join("save_client_%s.tres" % id.validate_filename())


# The saved file as a Dictionary of the current version, or empty. A damaged one is set aside
# and the one before it used.
func _read() -> Dictionary:
	var paths: Array[String] = [file, file + ".bak"]
	# Stopped between the two renames of a save: the new file is all there, under its first name.
	if not FileAccess.file_exists(file):
		paths.push_front(file + ".tmp")
	for path in paths:
		if not FileAccess.file_exists(path):
			continue
		var text := FileAccess.get_file_as_string(path)
		if text.is_empty() and FileAccess.get_open_error() != OK:
			_lock("The save file could not be opened. Nothing will be saved over it.")
			return {}
		var json := JSON.new()
		var saved: Dictionary = {}
		if json.parse(text) == OK and json.data is Dictionary:
			saved = json.data
		# Asked first: a newer game may lay the file out differently.
		if int(saved.get("version", 0)) > VERSION:
			_lock("This save is from a newer game. Nothing will be saved over it.")
			return {}
		var house_text: Variant = saved.get("house")
		var lot: Variant = JSON.parse_string(house_text) if house_text is String else null
		if lot is Dictionary and int(lot.get("version", 0)) > HouseFile.VERSION:
			_lock("This save is from a newer game. Nothing will be saved over it.")
			return {}
		if not lot is Dictionary or lot.get("version") != HouseFile.VERSION:
			DirAccess.rename_absolute(path, "%s.%d.broken" % [path, Time.get_unix_time_from_system()])
			Toast.say("A save file was damaged and has been set aside.")
			continue
		return _migrate(saved)
	return {}


func _lock(why: String) -> void:
	_locked = true
	Toast.say(why)


# Brings an older save up to this version. Later versions add their own step here.
static func _migrate(saved: Dictionary) -> Dictionary:
	saved.merge({"slot": "", "job": null, "time": 0, "floor": 0, "exterior": false, "view": {},
			"walk": {}, "vehicles": [], "people": []})
	saved.version = VERSION
	return saved


func _restore() -> void:
	var saved := _read()
	if not saved.is_empty():
		_loaded = true
		controller.swap_house(saved.house)
		if FileAccess.file_exists(saved.slot):
			saves.current = saved.slot
		_restore_job(saved.job)
		day.set_time(clampi(int(saved.time), 0, day.times.size() - 1))
		var hour: Variant = saved.get("hour")
		walk.townsfolk.set_hour(hour if hour is float else Townsfolk.LOOK_HOURS[day.index])
		if saved.people is Array:
			walk.townsfolk.restore(saved.people)
		controller.set_floor(int(saved.floor))
		view.show_exterior(saved.exterior)
		rig.restore(saved.view)
		if saved.vehicles is Array:
			walk.set_vehicles(saved.vehicles)
		if saved.walk is Dictionary:
			_waiting_walk = saved.walk
	elif not _locked and StarterHome.is_bare(data):
		StarterHome.edit(data, house.lot, house.look).apply(data)
	_job = client.brief
	_ready_to_save = true
	restored.emit()


func _restore_job(job: Variant) -> void:
	if not job is Dictionary:
		return
	var brief: ClientBrief = null
	if job.random:
		if ResourceLoader.exists(_client_file(job.id)):
			brief = ResourceLoader.load(_client_file(job.id), "",
					ResourceLoader.CACHE_MODE_IGNORE) as ClientBrief
	else:
		for known in client.clients:
			if String(known.id) == job.id:
				brief = known
	if brief == null or String(brief.id) != job.id:
		# The client cannot be found. The house is not thrown away with the job.
		saves.keep_recovered(job.house)
		Toast.say("A job could not be opened. Its house is in My houses.")
	elif not client.is_finished(brief):
		# Finished means it was handed in after this save: the stars are kept, so the job is over.
		client.resume(brief, job.house)
