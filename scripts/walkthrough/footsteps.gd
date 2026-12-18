# The walker's own footsteps: one for every stride, and one on landing from a jump.
class_name Footsteps
extends AudioStreamPlayer

## Meters covered by one step, walking and running.
@export var stride: float = 0.75
@export var run_stride: float = 1.15
## Added to the step's level, in decibels.
@export var crouch_db: float = -6.0
@export var run_db: float = 2.0
@export var landing_db: float = 3.0

var _covered := 0.0


func _ready() -> void:
	bus = &"Effects"
	stream = Sfx.stream(&"step")
	max_polyphony = 3


## Call with the meters just walked. Sounds a step each time a stride is complete.
func walked(meters: float, crouching: bool, running: bool) -> void:
	_covered += meters
	if _covered >= (run_stride if running else stride):
		_step(crouch_db if crouching else (run_db if running else 0.0))


func land() -> void:
	_step(landing_db)


func _step(extra_db: float) -> void:
	_covered = 0.0
	volume_db = Sfx.VOLUME_DB[&"step"] + extra_db
	play()
