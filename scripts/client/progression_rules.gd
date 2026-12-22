# The numbers behind levels and land: how much experience a job gives, what each level needs, which
# level an item opens at, and what a plot of land costs.
class_name ProgressionRules
extends Resource

## Experience for a job: budget divided by this, times stars out of five.
@export var budget_per_xp: float = 50.0
## A job that does not beat the best rating so far gives this share of that experience.
@export var repeat_share: float = 0.2
## Total experience to reach level n is this times (n - 1) squared.
@export var xp_scale: float = 40.0
@export var max_level: int = 50
## Shop items start opening at this level: those costing item_base_cost or less. Each level after
## raises the cost an item may have by item_growth.
@export var first_item_level: int = 2
@export var item_base_cost: int = 450
@export var item_growth: float = 1.35
## Plots owned when a first game starts, taken from the middle of the lot.
@export var start_plots: Vector2i = Vector2i(3, 3)
## The first bought plot costs this much, and each one after costs plot_step more.
@export var plot_base_price: int = 1000
@export var plot_step: int = 150


## Experience a finished job gives.
func xp_for(brief: ClientBrief, stars: int, best: int) -> int:
	var full := brief.budget / budget_per_xp * clampf(stars / 5.0, 0.0, 1.0)
	return maxi(1, int(round(full if stars > best else full * repeat_share)))


## Total experience needed to reach a level.
func xp_to_reach(level: int) -> int:
	return int(round(xp_scale * pow(maxf(level - 1.0, 0.0), 2.0)))


## The level this much experience makes.
func level_of(xp: int) -> int:
	var level := 1
	while level < max_level and xp >= xp_to_reach(level + 1):
		level += 1
	return level


## The level an item with this shop price opens at.
func level_for_cost(cost: int) -> int:
	if cost <= item_base_cost:
		return first_item_level
	return mini(max_level,
			first_item_level + ceili(log(float(cost) / item_base_cost) / log(item_growth)))


## The price of the next plot, when this many plots are owned.
func plot_price(owned: int, first_owned: int) -> int:
	return plot_base_price + plot_step * maxi(0, owned - first_owned)
