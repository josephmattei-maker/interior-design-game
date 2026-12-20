# What your three best-shown works are worth, and what that does to a deal at the door. The numbers
# live in data/portfolio.tres; docs/tickets/T9-portfolio.md sets out the formula.
class_name Portfolio
extends Resource

## How many works are on show.
const PLACES := 3

@export var star_points := 14.0
## Points for a build that cost full_cost or more.
@export var cost_points := 30.0
@export var full_cost := 30000.0
## A budget up to this is modest, and from rich_budget on is wealthy.
@export var cheap_budget := 15000
@export var rich_budget := 60000
## A modest client is put off by a score over this, and offers this share.
@export var scare_from := 50.0
@export var scare_share := 0.9
## Added to the first offer at a score of 100.
@export var rich_offer := 0.25
@export var other_offer := 0.1
## Added to the most a client will pay over their first offer, at a score of 100.
@export var rich_room := 0.2
@export var other_room := 0.1
## The newcomer's budget grows by this much at a score of 100.
@export var newcomer_budget := 0.6


func work_score(stars: int, cost: int) -> float:
	return minf(star_points * stars + cost_points * minf(cost / full_cost, 1.0), 100.0)


func score(works: Array[float]) -> float:
	var total := 0.0
	for work in works.slice(0, PLACES):
		total += work
	return total / PLACES


func is_scared(brief: ClientBrief, total: float) -> bool:
	return brief.budget <= cheap_budget and total > scare_from


## The client's first offer, as a share of the usual pay.
func opening(brief: ClientBrief, total: float) -> float:
	if is_scared(brief, total):
		return scare_share
	return 1.0 + (rich_offer if brief.budget >= rich_budget else other_offer) * total / 100.0


## How much further than usual they can be pushed.
func room(brief: ClientBrief, total: float) -> float:
	return (rich_room if brief.budget >= rich_budget else other_room) * total / 100.0


## What it says about your work, for the portfolio page.
func effect(total: float) -> String:
	var lines := "Wealthy clients offer %d%% more and can be pushed further." \
			% roundi(rich_offer * total)
	lines += "\nIn-between clients offer %d%% more." % roundi(other_offer * total)
	if total > scare_from:
		lines += "\nModest clients are put off: they offer less and will not haggle."
	else:
		lines += "\nModest clients offer %d%% more." % roundi(other_offer * total)
	lines += "\nThe newcomer comes with %d%% more to spend." % roundi(newcomer_budget * total)
	return lines
