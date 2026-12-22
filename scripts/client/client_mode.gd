# Runs a client job: the brief in hand, the live checklist, the running cost and handing in.
class_name ClientMode
extends Node

## The job changed: started, left, or the house changed. brief is null in free build.
signal changed(brief: ClientBrief, report: Dictionary)
## Where a made-up client lives: the last house on the street.
const NEWCOMER_PLACE := 12

## A job was handed in.
signal rated(brief: ClientBrief, stars: int, reaction: String, pay: int, notes: PackedStringArray)
## The bank balance changed.
signal wallet_changed(money: int)
## What is owned or unlocked changed, apart from through a job.
signal stock_changed
## A job gave experience. leveled_up is true if it made a new level.
signal xp_gained(amount: int, level: int, leveled_up: bool)
## A plot of land was bought, or the land was reset.
signal land_changed
## The player asked to watch how a finished job was built.
signal timelapse_requested(title: String, base: String, edits: Array[HouseEdit])
## A job handed in won these items.
signal rewarded(items: Array[ItemDef])

@export var data: HouseData
@export var lot: LotSettings
@export var controller: BuildController
@export var clients: Array[ClientBrief] = []
@export var portfolio: Portfolio = preload("res://data/portfolio.tres")
@export var costs: CostRules
@export var rooms: RoomRules
@export var rating: ClientRating
@export var shop: ShopRules
@export var progression: ProgressionRules = ProgressionRules.new()
@export var client_folder := "res://data/clients/"
@export var folder := "user://clients"
## How often play time is written down.
@export var play_save_seconds: float = 20.0

var brief: ClientBrief
var report: Dictionary
var progress: ClientProgress
## The land that may be built on.
var plots: Plots

var _queued := false
var _unlock_timer := Timer.new()
# The free build house, waiting while a job is on the lot.
var _free_house := ""
# The house the job began with, and the film of the last job handed in: {title, base, edits}.
var _base_text := ""
var _film := {}
var _handed_in: Dictionary[StringName, bool] = {}
# Play time not yet written to disk.
var _unsaved_play := 0.0
# The made-up client waiting at their door.
var _newcomer: ClientBrief
# A finished house never changes, so each is priced once.
var _scores: Dictionary[StringName, float] = {}


func _ready() -> void:
	_load_clients()
	clients.sort_custom(func(a: ClientBrief, b: ClientBrief) -> bool: return a.order < b.order)
	progress = ClientProgress.new(folder)
	plots = Plots.new(lot)
	_restore_land()
	controller.plots = plots
	_unlock_timer.one_shot = true
	_unlock_timer.timeout.connect(func() -> void: stock_changed.emit())
	add_child(_unlock_timer)
	data.room_added.connect(_queue.unbind(3))
	data.room_removed.connect(_queue.unbind(3))
	data.walls_changed.connect(_queue.unbind(2))
	data.objects_changed.connect(_queue.unbind(2))
	# What clients have to say goes to the phone.
	rated.connect(func(client_brief: ClientBrief, stars: int, reaction: String, pay: int,
			_notes: PackedStringArray) -> void:
		progress.add_message(client_brief.display_name, "%s  (%d of 5 stars%s)" % [reaction, stars,
				", paid $%d" % pay if pay > 0 else ""]))


func _process(delta: float) -> void:
	_unsaved_play += delta / maxf(Engine.time_scale, 0.001)
	if _unsaved_play >= play_save_seconds:
		_flush_play()


func _exit_tree() -> void:
	_flush_play()


func _flush_play() -> void:
	if progress != null and _unsaved_play > 0.0:
		progress.add_play_seconds(_unsaved_play)
		_unsaved_play = 0.0


## Everything the career page shows.
func play_seconds() -> float:
	return progress.play_seconds() + _unsaved_play


func jobs_completed() -> int:
	return progress.random_jobs() + clients.filter(
			func(client: ClientBrief) -> bool: return progress.stars(client) > 0).size()


# The scene lists a few clients, and every other one in the folder joins them.
func _load_clients() -> void:
	var known: Dictionary[StringName, bool] = {}
	for client in clients:
		known[client.id] = true
	var files := ResourceLoader.list_directory(client_folder)
	files.sort()
	for file in files:
		if file.ends_with(".tres"):
			var found := load(client_folder + file) as ClientBrief
			if found != null and not known.has(found.id):
				known[found.id] = true
				clients.append(found)


func _restore_land() -> void:
	var saved := progress.plot_tiles()
	if saved.is_empty():
		plots.start(progression.start_plots)
	else:
		plots.set_tiles(saved)


func level() -> int:
	return progression.level_of(progress.xp())


## Experience earned inside this level, and what the level asks in all. Both 0 at the top.
func xp_in_level() -> int:
	return progress.xp() - progression.xp_to_reach(level())


func xp_for_next_level() -> int:
	if level() >= progression.max_level:
		return 0
	return progression.xp_to_reach(level() + 1) - progression.xp_to_reach(level())


## The level an item can be bought at.
func item_level(item: ItemDef) -> int:
	return maxi(item.level, progression.level_for_cost(shop.cost_of(item)))


## What the next plot of land costs.
func plot_price() -> int:
	return progression.plot_price(plots.count(), progression.start_plots.x * progression.start_plots.y)


func spend(amount: int, reason := "Purchase") -> bool:
	if progress.money() < amount:
		return false
	progress.add_money(-amount, reason)
	wallet_changed.emit(progress.money())
	return true


func buy_plot(tile: Vector2i) -> bool:
	var price := plot_price()
	if not plots.can_buy(tile) or progress.money() < price:
		return false
	progress.add_money(-price, "Plot of land")
	plots.add(tile)
	progress.save_plots(plots.tiles())
	wallet_changed.emit(progress.money())
	land_changed.emit()
	return true


## Items that are only won by making a client happy.
func is_reward(id: StringName) -> bool:
	return clients.any(func(client: ClientBrief) -> bool: return client.unlocks.has(id))


## The first client is always open; each one after opens when the one before is happy.
func is_open(client: ClientBrief) -> bool:
	var at := clients.find(client)
	return at <= 0 or progress.stars(clients[at - 1]) > 0


func money() -> int:
	return progress.money()


## True for an item that must be bought before it can be used.
func is_for_sale(item: ItemDef) -> bool:
	return shop.cost_of(item) > 0 and not progress.owns(item.id) and not is_reward(item.id)


## True if an item for sale is open to the player's level and bank balance.
func can_afford(item: ItemDef) -> bool:
	return level() >= item_level(item) and progress.money() >= shop.cost_of(item)


## What the shop asks for an item.
func unlock_cost(item: ItemDef) -> int:
	return shop.cost_of(item)


func buy(item: ItemDef) -> bool:
	if level() < item_level(item) or not progress.buy(item, shop.cost_of(item)):
		return false
	wallet_changed.emit(progress.money())
	stock_changed.emit()
	return true


## Opens the whole shop for a while. Time left comes from progress.unlock_seconds_left().
func unlock_all(minutes: float) -> void:
	progress.unlock_all(minutes)
	_unlock_timer.start(minutes * 60.0)
	stock_changed.emit()


## Throws away all progress and puts the lot back to free build.
func reset_account() -> void:
	leave()
	progress.reset()
	_scores.clear()
	_newcomer = null
	plots.start(progression.start_plots)
	land_changed.emit()
	_unlock_timer.stop()
	wallet_changed.emit(progress.money())
	stock_changed.emit()
	get_tree().call_group(SaveGame.GROUP, &"drop_old_copy")


## Items that must be won from a client first, with who gives each.
func locked_items() -> Dictionary[StringName, String]:
	var locked: Dictionary[StringName, String] = {}
	for client in clients:
		if progress.stars(client) == 0:
			for id in client.unlocks:
				if not progress.owns(id):
					locked[id] = client.display_name
	return locked


## A made-up client who can be satisfied with the land and items on hand. Nothing is started.
func roll_random() -> ClientBrief:
	var held := locked_items()
	var usable := func(id: StringName) -> bool:
		var item := Catalog.get_item(id)
		return item != null and not is_for_sale(item) and not held.has(id)
	var land := plots.count() * lot.tile_size * lot.tile_size
	var rooms_wanted := clampi(2 + plots.count() / 2, 2, 9)
	var picky := progress.last_time(&"picky") > 0.0
	if picky:
		rooms_wanted = mini(rooms_wanted + 2, 9)
	var made := ClientFactory.make(randi(), rooms, usable, land, rooms_wanted,
			(1.0 + 0.05 * level()) * (1.0 + portfolio.newcomer_budget * portfolio_score() / 100.0))
	made.id = StringName("random_%d" % randi())
	made.random = true
	if picky:
		ClientFactory.make_picky(made, usable)
		# The code is used up on this one client.
		progress.mark_time(&"picky", 0.0)
	return made


## The PICKYCLIENT code: the next random client is very demanding.
func make_next_picky() -> void:
	progress.mark_time(&"picky", 1.0)


## The house on the street this client lives in.
func place_of(client_brief: ClientBrief) -> int:
	if client_brief.random:
		return NEWCOMER_PLACE
	return clients.find(client_brief) % NEWCOMER_PLACE


## The made-up client at the last house, the same one until their job is done.
func newcomer() -> ClientBrief:
	if _newcomer == null or is_finished(_newcomer):
		_newcomer = roll_random()
	return _newcomer


## True once a job has been handed in. A finished job is closed for good.
func is_finished(client: ClientBrief) -> bool:
	return _handed_in.has(client.id) or progress.stars(client) > 0


## Starts a job on a clean lot, or picks up where it was left.
func start(client: ClientBrief) -> void:
	if is_finished(client):
		return
	_film = {}
	leave()
	_free_house = HouseFile.to_text(data)
	controller.swap_house(progress.house_of(client))
	_base_text = HouseFile.to_text(data)
	brief = client
	_evaluate()


## Takes a job up again as it was saved, over the free build house now on the lot.
func resume(client: ClientBrief, house_text: String) -> void:
	_film = {}
	leave()
	_free_house = HouseFile.to_text(data)
	controller.swap_house(house_text)
	_base_text = HouseFile.to_text(data)
	brief = client
	_evaluate()


## The free build house, whether it is on the lot or waiting for a job to end.
func free_house() -> String:
	return _free_house if brief != null else HouseFile.to_text(data)


## Opens the timelapse of the job that was just handed in, if there was building to replay.
func watch_timelapse() -> void:
	if has_timelapse():
		timelapse_requested.emit(_film.title, _film.base, _film.edits)


## Opens the kept film of a finished job, from the client menu.
func watch_film(client: ClientBrief) -> void:
	var film := progress.film_of(client)
	if not film.is_empty():
		timelapse_requested.emit(client.display_name, film.base, film.edits)


## True when the job just handed in has building to replay.
func has_timelapse() -> bool:
	return not _film.is_empty() and not _film.edits.is_empty()


## Every client whose house was finished: [{title, text, place, brief}], one to a place, the
## latest client's where two share it.
func finished_houses() -> Array[Dictionary]:
	var found: Dictionary[int, Dictionary] = {}
	for client in clients:
		if client.random or progress.stars(client) == 0:
			continue
		var text := progress.house_of(client)
		if not text.is_empty():
			found[place_of(client)] = {"title": "%s  %s" % [client.display_name, "★".repeat(progress.stars(client))],
					"text": text, "place": place_of(client), "brief": client}
	var list: Array[Dictionary] = []
	list.assign(found.values())
	return list


## Every client whose finished house is still kept, to choose the portfolio from.
func finished_works() -> Array[ClientBrief]:
	var works: Array[ClientBrief] = []
	works.assign(clients.filter(func(client_brief: ClientBrief) -> bool:
			return progress.stars(client_brief) > 0 and progress.has_house(client_brief)))
	return works


func shown_works() -> Array[ClientBrief]:
	var ids := progress.shown_ids()
	return finished_works().filter(
			func(client_brief: ClientBrief) -> bool: return ids.has(String(client_brief.id)))


## Puts a work on show or takes it down. A fourth is not taken.
func show_work(client_brief: ClientBrief, on: bool) -> void:
	var ids := PackedStringArray()
	for work in shown_works():
		if work != client_brief:
			ids.append(String(work.id))
	if on and ids.size() < Portfolio.PLACES:
		ids.append(String(client_brief.id))
	progress.set_shown_ids(ids)
	# The newcomer's budget follows what is on show.
	if brief != _newcomer:
		_newcomer = null


func work_score(client_brief: ClientBrief) -> float:
	if not _scores.has(client_brief.id):
		_scores[client_brief.id] = _price_work(client_brief)
	return _scores[client_brief.id]


func _price_work(client_brief: ClientBrief) -> float:
	var kept := HouseData.new()
	var edit := HouseFile.to_edit(kept, progress.house_of(client_brief))
	if edit == null:
		return 0.0
	edit.apply(kept)
	return portfolio.work_score(progress.stars(client_brief), costs.total(kept, lot))


func portfolio_score() -> float:
	var works: Array[float] = []
	for work in shown_works():
		works.append(work_score(work))
	return portfolio.score(works)


## Keeps the job's house on disk, if a job is on.
func keep() -> void:
	if brief != null and not brief.random:
		progress.keep_house(brief, HouseFile.to_text(data))


## Puts the job away and brings the free build house back.
func leave() -> void:
	if brief == null:
		return
	keep()
	brief = null
	report = {}
	controller.swap_house(_free_house)
	changed.emit(null, report)


func submit() -> void:
	if brief == null:
		return
	_evaluate()
	if not report.ready:
		return
	var stars: int = report.stars
	# The client's reply: what they did not like first, then what they did.
	var notes := PackedStringArray()
	if not report.dislikes.is_empty():
		notes.append("What I didn't like:")
		for dislike: String in report.dislikes:
			notes.append("•  " + dislike)
	notes.append_array(PackedStringArray(report.praise))
	# Gold is luck: each piece adds a chance of one more star.
	if report.gold > 0 and randf() < report.gold_luck:
		stars = mini(stars + 1, 5)
		notes.append("The gold touches are fabulous! Have a bonus star.")
	var handed_in := brief
	_handed_in[handed_in.id] = true
	_film = {"title": handed_in.display_name, "base": _base_text,
			"edits": controller.history.timeline()}
	var best := 0 if handed_in.random else progress.stars(handed_in)
	var pay := int(round(rating.payout(handed_in, stars, best) * progress.fee(handed_in) / 10.0)) * 10
	progress.add_money(pay, "Paid by %s" % handed_in.display_name)
	if pay > 0:
		get_tree().call_group(&"ui_sounds", &"reward")
	var earned := progression.xp_for(handed_in, stars, best)
	var level_before := level()
	progress.add_xp(earned)
	if handed_in.random:
		# Recorded like any other, so a save from before this cannot pay for it twice.
		progress.record(handed_in, maxi(stars, 1))
		progress.count_random_job()
	else:
		if not _film.edits.is_empty():
			progress.keep_film(handed_in, _film.base, _film.edits)
		progress.record(handed_in, stars)
		# The first time a client is happy, the item they promised is yours.
		if best == 0:
			for id in handed_in.unlocks:
				progress.give(id)
	var reaction := handed_in.reactions[clampi(stars - 3, 0, handed_in.reactions.size() - 1)] \
			if not handed_in.reactions.is_empty() else ""
	for opened in _collections_opened(level_before, level()):
		notes.append("Level up: the %s collection is now in the shop." % opened)
	# The job is finished, so it closes: its house is kept and the free build house returns.
	leave()
	wallet_changed.emit(progress.money())
	xp_gained.emit(earned, level(), level() > level_before)
	if level() > level_before:
		get_tree().call_group(&"ui_sounds", &"level_up")
	rated.emit(handed_in, stars, reaction, pay, notes)
	if not handed_in.random and best == 0:
		var won: Array[ItemDef] = []
		for id in handed_in.unlocks:
			var item := Catalog.get_item(id)
			if item != null:
				won.append(item)
		if not won.is_empty():
			rewarded.emit(won)


## The furniture collections and the level each opens at.
func collection_levels() -> Dictionary[String, int]:
	var found: Dictionary[String, int] = {}
	for item: ItemDef in Catalog.all_items():
		if not item.collection.is_empty():
			found[item.collection] = item.level
	return found


func _collections_opened(before: int, after: int) -> Array[String]:
	var levels := collection_levels()
	var opened: Array[String] = []
	for collection: String in levels:
		if levels[collection] > before and levels[collection] <= after:
			opened.append(collection)
	return opened


## Money found or won outside of client work.
func earn(amount: int, reason := "Found or won") -> void:
	progress.add_money(amount, reason)
	get_tree().call_group(&"ui_sounds", &"reward")
	wallet_changed.emit(progress.money())


## The console's cash command. Money never goes below nothing.
func adjust_money(amount: int) -> void:
	progress.add_money(maxi(amount, -progress.money()), "Console")
	wallet_changed.emit(progress.money())


## Gives away an item still for sale at about the player's level, or null if there is none.
func gift_item() -> ItemDef:
	var choices: Array[ItemDef] = []
	for item: ItemDef in Catalog.all_items():
		if is_for_sale(item) and item_level(item) <= level() + 1:
			choices.append(item)
	if choices.is_empty():
		return null
	var item: ItemDef = choices.pick_random()
	progress.give(item.id)
	stock_changed.emit()
	return item


## True at most once every so many seconds for each thing, also across restarts.
func ready_again(what: StringName, seconds: float) -> bool:
	var now := Time.get_unix_time_from_system()
	if now - progress.last_time(what) < seconds:
		return false
	progress.mark_time(what, now)
	return true


func _queue() -> void:
	if brief != null and not _queued:
		_queued = true
		_evaluate.call_deferred()


func _evaluate() -> void:
	_queued = false
	if brief == null:
		return
	report = rating.report(brief, data, lot, rooms.rooms(data, lot), costs.total(data, lot), rooms)
	changed.emit(brief, report)
