# Which clients are happy, with how many stars, and each client's house so far. Kept on disk.
class_name ClientProgress
extends RefCounted

var folder: String

## Money in the bank when a first game starts.
const START_MONEY := 1000
## How many entries the bank list and the messages keep.
const LOG_LIMIT := 40

var _stars := ConfigFile.new()
# A code can open the whole shop for a while. This is never kept on disk.
var _unlocked_until_msec := 0


func _init(new_folder: String) -> void:
	folder = new_folder
	# A first game has no file yet, and that is fine.
	_stars.load(folder.path_join("progress.cfg"))


func stars(brief: ClientBrief) -> int:
	return _stars.get_value("stars", String(brief.id), 0)


## Keeps the best rating a client has given.
func record(brief: ClientBrief, earned: int) -> void:
	_stars.set_value("stars", String(brief.id), maxi(earned, stars(brief)))
	_save()


func money() -> int:
	return _stars.get_value("wallet", "money", START_MONEY)


## reason goes in the bank's list of what came in and went out.
func add_money(amount: int, reason := "") -> void:
	_stars.set_value("wallet", "money", money() + amount)
	if not reason.is_empty() and amount != 0:
		var log := ledger()
		log.append([reason, amount])
		if log.size() > LOG_LIMIT:
			log = log.slice(log.size() - LOG_LIMIT)
		_stars.set_value("bank", "log", log)
	_save()


## What came in and went out, oldest first: [reason, amount].
func ledger() -> Array:
	return _stars.get_value("bank", "log", []).duplicate()


## Texts on the phone, oldest first: [from, text].
func messages() -> Array:
	return _stars.get_value("phone", "messages", []).duplicate()


func add_message(from: String, text: String) -> void:
	var all := messages()
	all.append([from, text])
	if all.size() > LOG_LIMIT:
		all = all.slice(all.size() - LOG_LIMIT)
	_stars.set_value("phone", "messages", all)
	_save()


func xp() -> int:
	return _stars.get_value("xp", "total", 0)


func add_xp(amount: int) -> void:
	_stars.set_value("xp", "total", xp() + amount)
	_save()


## The share of their first offer a client agreed to pay.
func fee(brief: ClientBrief) -> float:
	return _stars.get_value("fee", String(brief.id), 1.0)


func set_fee(brief: ClientBrief, share: float) -> void:
	_stars.set_value("fee", String(brief.id), share)
	_save()


func is_favourite(brief: ClientBrief) -> bool:
	return _stars.get_value("favourite", String(brief.id), false)


func set_favourite(brief: ClientBrief, on: bool) -> void:
	_stars.set_value("favourite", String(brief.id), on)
	_save()


## The ids of the works on show in the portfolio.
func shown_ids() -> PackedStringArray:
	return _stars.get_value("portfolio", "works", PackedStringArray())


func set_shown_ids(ids: PackedStringArray) -> void:
	_stars.set_value("portfolio", "works", ids)
	_save()


func delete_film(brief: ClientBrief) -> void:
	DirAccess.remove_absolute(_film_path(brief))


## What you have bought or done to a vehicle.
func vehicle(id: StringName, key: String, otherwise: Variant) -> Variant:
	return _stars.get_value("vehicle_" + id, key, otherwise)


func set_vehicle(id: StringName, key: String, value: Variant) -> void:
	_stars.set_value("vehicle_" + id, key, value)
	_save()


## Seconds the game has been played, counted since the career page arrived.
func play_seconds() -> float:
	return _stars.get_value("career", "play_seconds", 0.0)


func add_play_seconds(seconds: float) -> void:
	_stars.set_value("career", "play_seconds", play_seconds() + seconds)
	_save()


## Random clients finished. They are never met twice, so they are only counted.
func random_jobs() -> int:
	return _stars.get_value("career", "random_jobs", 0)


func count_random_job() -> void:
	_stars.set_value("career", "random_jobs", random_jobs() + 1)
	_save()


## The plots bought so far, or an empty list on a first game.
func plot_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for text: String in _stars.get_value("land", "plots", PackedStringArray()):
		var parts := text.split(",")
		tiles.append(Vector2i(int(parts[0]), int(parts[1])))
	return tiles


func save_plots(tiles: Array[Vector2i]) -> void:
	var texts := PackedStringArray()
	for tile in tiles:
		texts.append("%d,%d" % [tile.x, tile.y])
	_stars.set_value("land", "plots", texts)
	_save()


## When a timed thing such as the mailbox last paid out, in unix seconds.
func last_time(what: StringName) -> float:
	return _stars.get_value("times", String(what), 0.0)


func mark_time(what: StringName, at: float) -> void:
	_stars.set_value("times", String(what), at)
	_save()


## Keeps an item as owned, as a gift or a reward.
func give(id: StringName) -> void:
	_stars.set_value("owned", String(id), true)
	_save()


func owns(id: StringName) -> bool:
	return unlock_seconds_left() > 0 or _stars.get_value("owned", String(id), false)


## Opens every item for this many minutes, or until the game closes.
func unlock_all(minutes: float) -> void:
	_unlocked_until_msec = Time.get_ticks_msec() + int(minutes * 60000.0)


## Whole seconds left of a code's unlock, 0 when there is none.
func unlock_seconds_left() -> int:
	return maxi(0, ceili((_unlocked_until_msec - Time.get_ticks_msec()) / 1000.0))


## Starts the account over: money, purchases, stars and every kept client house.
func reset() -> void:
	_stars.clear()
	_unlocked_until_msec = 0
	_save()
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".json") or file.ends_with(".film"):
			DirAccess.remove_absolute(folder.path_join(file))


## Pays the price and keeps the item. False if it is owned or too dear.
func buy(item: ItemDef, cost: int) -> bool:
	if owns(item.id) or money() < cost:
		return false
	add_money(-cost, "Bought %s" % item.display_name)
	_stars.set_value("owned", String(item.id), true)
	_save()
	return true


func _save() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_stars.save(folder.path_join("progress.cfg"))


func house_of(brief: ClientBrief) -> String:
	var path := _house_path(brief)
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func has_house(brief: ClientBrief) -> bool:
	return FileAccess.file_exists(_house_path(brief))


func keep_house(brief: ClientBrief, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	# Written beside the old one first: this happens on every autosave.
	var temporary := _house_path(brief) + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file != null and file.store_string(text):
		file.close()
		DirAccess.rename_absolute(temporary, _house_path(brief))


func keep_film(brief: ClientBrief, base: String, edits: Array[HouseEdit]) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	FilmFile.save(_film_path(brief), base, edits)


func has_film(brief: ClientBrief) -> bool:
	return FileAccess.file_exists(_film_path(brief))


## The kept build film {base, edits}, or empty.
func film_of(brief: ClientBrief) -> Dictionary:
	return FilmFile.load_film(_film_path(brief))


func _film_path(brief: ClientBrief) -> String:
	return folder.path_join("%s.film" % brief.id)


func _house_path(brief: ClientBrief) -> String:
	return folder.path_join("%s.json" % brief.id)
