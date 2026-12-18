# How the light looks at one time of day.
class_name TimeOfDay
extends Resource

@export var display_name: String
## Where the sun or moon hangs, in degrees: how high (negative) and which way round.
@export var sun_angle := Vector2(-45.0, -30.0)
@export var sun_color := Color.WHITE
@export var sun_energy: float = 1.5
@export var ambient_color := Color.WHITE
@export var ambient_energy: float = 0.9
@export var sky_top := Color(0.33, 0.52, 0.78)
@export var sky_horizon := Color(0.78, 0.82, 0.86)
@export var cloud := Color(1.0, 0.95, 0.82)
## The colour distance fades to.
@export var haze := Color(0.62, 0.72, 0.66)
## The nearest mountains.
@export var mountain := Color(0.24, 0.36, 0.44)
@export var exposure: float = 1.05
@export var glow: float = 0.3
## How much stronger or weaker lamps are than by day.
@export var lamp_strength: float = 1.0
## Fireflies and crickets come out, butterflies and birds go to sleep.
@export var night: bool = false
