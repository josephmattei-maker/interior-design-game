# Clients at their houses: a marker over each door with a job, knocking, the client coming to the
# door, and the talk over the fee. A job taken is built on the client's own lot.
class_name Visits
extends Node3D

## How near the door you must stand to knock.
const REACH := 2.2
const TALK: ClientTalk = preload("res://data/client_talk.tres")

@export var client: ClientMode
@export var walk: Walkthrough
@export var world: World

var _map := Minimap.new()
# Each house to call at: {place, brief, door (Vector3), out (Vector2), done}.
var _calls: Array[Dictionary] = []
var _markers: Array[Label3D] = []
var _npc: Person
var _busy := false
# True while the talk panel is up.
var _talking := false


func _ready() -> void:
	add_child(_map)
	_map.visible = false
	walk.visits = self
	walk.active_changed.connect(_on_walk)
	# Connected after the world, so it has already moved.
	client.changed.connect(func(_brief: ClientBrief, _report: Dictionary) -> void:
			walk.show_vehicles(world.site < 0))


func _on_walk(active: bool) -> void:
	_send_away()
	for marker in _markers:
		marker.queue_free()
	_markers.clear()
	_calls.clear()
	_busy = false
	var about := active and world.site < 0
	_map.visible = about
	if not about:
		return
	_list_calls()
	_map.marks = [[Vector2.ZERO, Minimap.HOME]]
	for call_at in _calls:
		if call_at.done:
			continue
		var door: Vector3 = call_at.door
		_map.marks.append([Vector2(door.x, door.z), Minimap.JOB])
		var marker := Label3D.new()
		marker.text = "%s\n▼" % (call_at.brief.display_name if call_at.brief != null else "New client")
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.font_size = 96
		marker.outline_size = 24
		marker.pixel_size = 0.008
		marker.modulate = Minimap.JOB
		marker.position = door + Vector3.UP * 3.6
		add_child(marker)
		_markers.append(marker)


# The next client with a job, the newcomer who always has one, and the houses already built.
func _list_calls() -> void:
	var taken: Dictionary[int, bool] = {}
	var next: ClientBrief = null
	for brief in client.clients:
		if client.is_open(brief) and not client.is_finished(brief):
			next = brief
			break
	if next != null:
		_add_call(client.place_of(next), next, false)
		taken[client.place_of(next)] = true
	for entry in client.finished_houses():
		if not taken.has(entry.place):
			_add_call(entry.place, entry.brief, true)
	_add_call(ClientMode.NEWCOMER_PLACE, null, false)


func _add_call(place: int, brief: ClientBrief, done: bool) -> void:
	var found := world.neighbors.door_of(place)
	if not found.is_empty():
		_calls.append({"place": place, "brief": brief, "door": found[0], "out": found[1],
				"done": done})


func _process(delta: float) -> void:
	if not _map.visible:
		return
	# The talk can be shut from outside, by Escape.
	if _talking and not walk.has_modal():
		_send_away()
	var at := walk.townsfolk.player
	if at != Vector3.INF:
		_map.follow(Vector2(at.x, at.z), delta)


## The house whose door a walker here can knock on, or empty.
func near(spot: Vector2) -> Dictionary:
	if _busy:
		return {}
	for call_at in _calls:
		if spot.distance_to(Vector2(call_at.door.x, call_at.door.z)) < REACH:
			return call_at
	return {}


## Knocks: the door opens, the client comes to it and the talk begins.
func knock(call_at: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	walk.tell("Knock, knock.")
	get_tree().call_group(&"ui_sounds", &"refuse")
	await get_tree().create_timer(1.0).timeout
	if not _still_waiting(call_at):
		return
	if call_at.brief == null:
		call_at.brief = client.newcomer()
	var out := Vector3(call_at.out.x, 0.0, call_at.out.y)
	var door: Vector3 = call_at.door
	world.neighbors.open_door(call_at.place, true)
	_npc = Person.new()
	add_child(_npc)
	_npc.animate()
	_npc.rotation.y = atan2(out.x, out.z)
	_npc.position = door - out * 1.1
	_npc.walking(1.0)
	var steps := create_tween()
	steps.tween_property(_npc, ^"position", door + out * 0.15, 1.2)
	await steps.finished
	if _npc == null or not _still_waiting(call_at):
		return
	_npc.walking(0.0)
	walk.tell("")
	await get_tree().process_frame
	await get_tree().process_frame
	if _npc == null or not _still_waiting(call_at):
		return
	var panel := TalkPanel.new()
	panel.closed.connect(_send_away)
	_talking = true
	walk.open_modal(panel, func(_control: Control) -> void: _greet(panel, call_at))


# False, and the client sent back in, once you have gone off to do something else.
func _still_waiting(call_at: Dictionary) -> bool:
	if not _busy:
		return false
	var at := walk.townsfolk.player
	var door: Vector3 = call_at.door
	if walk.free_to_talk() and Vector2(at.x - door.x, at.z - door.z).length() < REACH + 0.6:
		return true
	_send_away()
	return false


# The client goes back in and shuts the door.
func _send_away() -> void:
	if _npc != null:
		_npc.queue_free()
		_npc = null
		for call_at in _calls:
			world.neighbors.open_door(call_at.place, false)
	_busy = false
	_talking = false


func _greet(panel: TalkPanel, call_at: Dictionary) -> void:
	var brief: ClientBrief = call_at.brief
	var who := brief.display_name
	if call_at.done:
		var replies: Array = []
		if client.progress.has_film(brief):
			replies.append(["Watch how it was built", func() -> void: _watch(brief)])
		replies.append(["Goodbye", panel.close])
		panel.say(who, TALK.finished, replies)
		return
	var needs := PackedStringArray()
	for need in brief.needs:
		needs.append(need.text)
	var story := TALK.greeting % [who, brief.story]
	if not needs.is_empty():
		story += "\n\nI need: %s." % ", ".join(needs).to_lower()
	panel.say(who, story, [
		["Talk money", func() -> void: _bargain(panel, brief)],
		["Not now", panel.close]])


func _bargain(panel: TalkPanel, brief: ClientBrief) -> void:
	var total := client.portfolio_score()
	var first := client.portfolio.opening(brief, total)
	if client.portfolio.is_scared(brief, total):
		_offer(panel, brief, TALK.scared % _fee(brief, first), first, first, false)
		return
	var most := first * (TALK.ceiling(brief) + client.portfolio.room(brief, total))
	_offer(panel, brief, TALK.offer % _fee(brief, first), first, most, true)


func _fee(brief: ClientBrief, share: float) -> String:
	return MoneyText.of(int(round(client.rating.payout(brief, 5, 0) * share / 10.0)) * 10)


# One round: an offer on the table, and whether you may still push for more.
func _offer(panel: TalkPanel, brief: ClientBrief, line: String, share: float, most: float,
		may_push: bool) -> void:
	var replies: Array = [["Deal, %s" % _fee(brief, share), func() -> void:
			_agree(panel, brief, share)]]
	if may_push:
		for ask: float in TALK.asks:
			replies.append(["I'd want %s" % _fee(brief, share * ask), func() -> void:
					_counter(panel, brief, share * ask, most)])
		replies.append(["What's a fair price?", func() -> void:
				var middle := (share + most) / 2.0
				_offer(panel, brief, TALK.fair % _fee(brief, middle), middle, most, false)])
	replies.append(["Walk away", panel.close])
	panel.say(brief.display_name, line, replies)


func _counter(panel: TalkPanel, brief: ClientBrief, ask: float, most: float) -> void:
	if ask <= most:
		_agree(panel, brief, ask)
	elif ask <= most + 0.15:
		_offer(panel, brief, TALK.counter % _fee(brief, most), most, most, false)
	else:
		panel.say(brief.display_name, TALK.refuse, [["Leave", panel.close]])


func _agree(panel: TalkPanel, brief: ClientBrief, share: float) -> void:
	panel.say(brief.display_name, TALK.accept % _fee(brief, share), [["Start building",
			func() -> void:
				client.progress.set_fee(brief, share)
				panel.close()
				await walk.stop()
				client.start(brief)]])


func _watch(brief: ClientBrief) -> void:
	walk.close_modal()
	_send_away()
	await walk.stop()
	client.watch_film(brief)
