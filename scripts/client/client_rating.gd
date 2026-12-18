# The numbers behind the stars, and the checklist for one client.
class_name ClientRating
extends Resource

## Share of the budget that must be left over for the thrift star.
@export var thrift_share: float = 0.15
## Share of the wishes that must be met for the wish star.
@export var wish_share: float = 1.0


## How the house is judged on size, light and fine things.
@export var quality: HouseQuality = HouseQuality.new()
## Share of the budget a job pays for one star up to five. Better ratings pay far more.
@export var star_pay: PackedFloat32Array = [0.0, 0.02, 0.04, 0.08, 0.14, 0.24]
## Share of the full pay a job brings when it does not beat the stars already earned.
@export var repeat_pay: float = 0.15


## What a finished job pays. A better rating pays the difference, a repeat pays a little.
func payout(brief: ClientBrief, stars: int, best: int) -> int:
	var full := brief.budget * star_pay[clampi(stars, 0, star_pay.size() - 1)]
	var earlier := brief.budget * star_pay[clampi(best, 0, star_pay.size() - 1)]
	var pay := full - earlier if stars > best else full * repeat_pay
	return int(round(pay * brief.pay_scale / 10.0)) * 10


## The whole state of a job: {"lines": [...], "cost", "budget", "ready", "stars", "blocked"}.
func report(brief: ClientBrief, data: HouseData, lot: LotSettings, rooms: Array[Dictionary],
		cost: int, book: RoomRules) -> Dictionary:
	var lines: Array[Dictionary] = []
	var missing := ""
	for need in brief.needs:
		var have := need.have(data, rooms)
		var met := have >= need.count
		lines.append({"text": need.text, "have": mini(have, need.count), "want": need.count,
				"met": met, "required": true, "hint": need.hint(book)})
		if not met and missing.is_empty():
			missing = "Still needed: %s" % need.text
	var inside := data.get_floor(0).tiles.keys().filter(
			func(cell: Vector2i) -> bool: return data.indoor(0, cell)).size()
	var area := roundi(inside * lot.cell_size * lot.cell_size)
	if brief.max_floor_m2 > 0:
		var fits := area <= brief.max_floor_m2
		lines.append({"text": "At most %d m² of floor (now %d)" % [brief.max_floor_m2, area],
				"have": 1 if fits else 0, "want": 1, "met": fits, "required": true})
		if not fits and missing.is_empty():
			missing = "The house is too big."
	var wished := 0
	for wish in brief.wishes:
		var have := wish.have(data, rooms)
		var met := have >= wish.count
		wished += 1 if met else 0
		lines.append({"text": wish.text, "have": mini(have, wish.count), "want": wish.count,
				"met": met, "required": false, "hint": wish.hint(book)})
	# The fifth star is for spending carefully, so the checklist shows how far off it is.
	var limit := int(brief.budget * (1.0 - thrift_share))
	lines.append({"text": "Spend at most $%d for the saving star (now $%d)" % [limit, cost],
			"have": 1 if cost <= limit else 0, "want": 1, "met": cost <= limit, "required": false})
	if cost > brief.budget and missing.is_empty():
		missing = "Over budget by $%d." % (cost - brief.budget)
	var stars := 3
	if brief.wishes.is_empty() or float(wished) / brief.wishes.size() >= wish_share:
		stars += 1
	if cost <= brief.budget * (1.0 - thrift_share):
		stars += 1
	# What the client sees: every kind of problem costs a star, and nothing flawed gets five.
	var seen := quality.assess(data, lot, rooms)
	var kinds: Dictionary[StringName, bool] = {}
	var notes: Array[String] = []
	for problem: Dictionary in seen.problems:
		kinds[problem.kind] = true
		# Kept for the client's reply when the house is handed in, not shown while building.
		notes.append(problem.text)
	stars += seen.bonus_stars - kinds.size()
	stars = clampi(stars, 1, 4 if not kinds.is_empty() else 5)
	var dislikes := notes.duplicate()
	notes.append_array(seen.praise)
	return {"lines": lines, "cost": cost, "budget": brief.budget, "ready": missing.is_empty(),
			"stars": stars, "blocked": missing, "notes": notes, "dislikes": dislikes,
			"praise": seen.praise, "gold": seen.gold,
			"gold_luck": quality.gold_luck(seen.gold)}
