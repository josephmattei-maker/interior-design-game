# Where the houses of the neighborhood stand: two rows facing each other across a road that runs
# along x. Slot 0 is the player's own home, the finished client houses follow in order.
class_name StreetLayout
extends Resource

## Width of the road and of the pavement on each side, in meters.
@export var road_width: float = 8.0
@export var pavement_width: float = 3.0
## Grass strip with trees between the road and each pavement.
@export var verge_width: float = 3.0
## Space along the road for each house, and the depth of a plot behind the pavement.
@export var plot_width: float = 34.0
@export var plot_depth: float = 30.0
## Houses bigger than a plot are scaled down to fit this.
@export var largest_house: float = 26.0
## How many empty plots to show after the last house, so the street looks ready to grow.
@export var spare_plots: int = 2
## Fewest plots shown, so a young street is not tiny.
@export var min_plots: int = 6


## The middle of a plot, on the ground. Even slots are on the far side of the road, odd on the near.
func plot_centre(slot: int) -> Vector3:
	var side := -1.0 if slot % 2 == 0 else 1.0
	var out := road_width / 2.0 + verge_width + pavement_width + plot_depth / 2.0
	return Vector3((slot / 2) * plot_width, 0.0, side * out)


## The direction (x, z) a house on this plot should face: towards the road.
func facing(slot: int) -> Vector2:
	return Vector2(0.0, 1.0) if slot % 2 == 0 else Vector2(0.0, -1.0)


## How many plots to draw for this many houses.
func plots_for(houses: int) -> int:
	return maxi(min_plots, houses + spare_plots)


## The length of the street for this many plots.
func street_length(plots: int) -> float:
	return (ceili(plots / 2.0)) * plot_width
