# The pool table seen from above: you against the computer. Aim with the mouse, hold the left
# button to build up power and let go to shoot. First to pot four balls wins. Potting keeps your
# turn; potting the white gives the other player the turn.
class_name PoolGame
extends Control

## You beat the computer.
signal won
signal closed

const THEME: Theme = preload("res://data/ui_theme.tres")
## The cloth in table units; the screen scales it up.
const TABLE := Vector2(200.0, 100.0)
const RADIUS := 3.2
const POCKET := 6.0
const POCKETS: Array[Vector2] = [Vector2(0, 0), Vector2(100, -1), Vector2(200, 0),
		Vector2(0, 100), Vector2(100, 101), Vector2(200, 100)]
const WIN_AT := 4
const COLORS: Array[Color] = [Color(0.96, 0.96, 0.92), Color(0.95, 0.75, 0.1), Color(0.15, 0.3, 0.75),
		Color(0.8, 0.15, 0.12), Color(0.45, 0.2, 0.6), Color(0.95, 0.45, 0.1), Color(0.1, 0.45, 0.25),
		Color(0.08, 0.08, 0.08)]

@export var max_speed: float = 320.0
## Speed lost each second on the cloth.
@export var friction: float = 55.0
@export var charge_seconds: float = 1.1
## How far off the computer's aim can be, in radians.
@export var computer_error: float = 0.045

# Ball 0 is the white. A potted ball is gone.
var balls: Array[Vector2] = []
var speeds: Array[Vector2] = []
var alive: Array[bool] = []
var score := [0, 0]
## 0 is you, 1 the computer.
var turn := 0
var over := false

var _rolling := false
var _potted := false
var _scratched := false
var _charge := -1.0
var _wait := 0.0
var _text := ""
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0


func _ready() -> void:
	theme = THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 6:
		var player := AudioStreamPlayer.new()
		player.bus = &"Effects"
		add_child(player)
		_players.append(player)
	var again := Button.new()
	again.text = "New game"
	again.focus_mode = Control.FOCUS_NONE
	again.position = Vector2(24, 24)
	again.pressed.connect(rack)
	add_child(again)
	var leave := Button.new()
	leave.text = "Leave the table (Esc)"
	leave.focus_mode = Control.FOCUS_NONE
	leave.position = Vector2(160, 24)
	leave.pressed.connect(closed.emit)
	add_child(leave)
	rack()


## Sets the balls up for a new game, you to break.
func rack() -> void:
	balls = [Vector2(50, 50)]
	for i in 7:
		var row := 0 if i == 0 else (1 if i < 3 else 2)
		var place: int = i - [0, 1, 3][row]
		var count: int = [1, 2, 4][row]
		balls.append(Vector2(140.0 + row * RADIUS * 1.8, 50.0 + (place - (count - 1) / 2.0) * RADIUS * 2.05))
	speeds.clear()
	alive.clear()
	for ball in balls:
		speeds.append(Vector2.ZERO)
		alive.append(true)
	score = [0, 0]
	turn = 0
	over = false
	_rolling = false
	_charge = -1.0
	_text = "Your break."
	queue_redraw()


## Sends the white off. Direction is on the table, power from 0 to 1.
func shoot(direction: Vector2, power: float) -> void:
	if _rolling or over:
		return
	speeds[0] = direction.normalized() * max_speed * clampf(power, 0.05, 1.0)
	_rolling = true
	_potted = false
	_scratched = false
	_play(&"cue")


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if turn != 0 or _rolling or over:
		return
	if event.pressed:
		_charge = 0.0
	elif _charge >= 0.0:
		shoot(_to_table(event.position) - balls[0], _charge)
		_charge = -1.0


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _charge >= 0.0:
		_charge = minf(_charge + delta / charge_seconds, 1.0)
	if _rolling:
		step(delta)
	elif turn == 1 and not over:
		_wait += delta
		if _wait > 1.0:
			computer_shot()
	queue_redraw()


## Moves the balls on by this long, and ends the turn when they all stop.
func step(delta: float) -> void:
	var small := 8
	var dt := delta / small
	for pass_index in small:
		for i in balls.size():
			if not alive[i] or speeds[i] == Vector2.ZERO:
				continue
			balls[i] += speeds[i] * dt
			speeds[i] = speeds[i].move_toward(Vector2.ZERO, friction * dt)
			for pocket in POCKETS:
				if balls[i].distance_to(pocket) < POCKET:
					_pot(i)
					break
			if not alive[i]:
				continue
			for axis in 2:
				if balls[i][axis] < RADIUS or balls[i][axis] > TABLE[axis] - RADIUS:
					balls[i][axis] = clampf(balls[i][axis], RADIUS, TABLE[axis] - RADIUS)
					speeds[i][axis] *= -0.85
		for i in balls.size():
			for j in range(i + 1, balls.size()):
				_collide(i, j)
	for i in balls.size():
		if alive[i] and speeds[i] != Vector2.ZERO:
			return
	_end_turn()


func _collide(i: int, j: int) -> void:
	if not alive[i] or not alive[j]:
		return
	var apart := balls[j] - balls[i]
	var distance := apart.length()
	if distance >= RADIUS * 2.0 or distance == 0.0:
		return
	var normal := apart / distance
	var overlap := RADIUS * 2.0 - distance
	balls[i] -= normal * overlap / 2.0
	balls[j] += normal * overlap / 2.0
	var closing := (speeds[i] - speeds[j]).dot(normal)
	if closing <= 0.0:
		return
	speeds[i] -= normal * closing * 0.97
	speeds[j] += normal * closing * 0.97
	if closing > 12.0:
		_play(&"clack")


func _pot(i: int) -> void:
	alive[i] = false
	speeds[i] = Vector2.ZERO
	_play(&"pocket")
	if i == 0:
		_scratched = true
	else:
		score[turn] += 1
		_potted = true


func _end_turn() -> void:
	_rolling = false
	if not alive[0]:
		alive[0] = true
		balls[0] = _free_spot()
	for side in 2:
		if score[side] >= WIN_AT and not over:
			over = true
			_text = "You win!" if side == 0 else "The computer wins. Try again."
			_play(&"fanfare" if side == 0 else &"sad")
			if side == 0:
				won.emit()
	if over:
		return
	if _scratched or not _potted:
		turn = 1 - turn
	_text = ("Your shot." if turn == 0 else "The computer is lining up.") \
			+ ("  (White potted.)" if _scratched else "")
	_wait = 0.0


func _free_spot() -> Vector2:
	var spot := Vector2(50, 50)
	for attempt in 20:
		var clear := true
		for i in range(1, balls.size()):
			if alive[i] and balls[i].distance_to(spot) < RADIUS * 2.2:
				clear = false
		if clear:
			break
		spot.x -= 2.0
	return spot


## The computer takes the straightest pot it can see, with a little error.
func computer_shot() -> void:
	var best := Vector2.RIGHT
	var best_value := -INF
	var power := 0.6
	for i in range(1, balls.size()):
		if not alive[i]:
			continue
		for pocket in POCKETS:
			var into := (pocket - balls[i]).normalized()
			var ghost := balls[i] - into * RADIUS * 2.0
			var line := ghost - balls[0]
			var cut := line.normalized().dot(into)
			var far := line.length() + pocket.distance_to(balls[i])
			var value := cut * 3.0 - far / 200.0
			if value > best_value:
				best_value = value
				best = line
				power = clampf(far / 260.0 / maxf(cut, 0.35), 0.3, 1.0)
	shoot(best.rotated(randf_range(-computer_error, computer_error)), power)


func _scale() -> float:
	return minf(size.x * 0.82 / TABLE.x, size.y * 0.68 / TABLE.y)


func _origin() -> Vector2:
	return (size - TABLE * _scale()) / 2.0 + Vector2(0, 16)


func _to_table(screen: Vector2) -> Vector2:
	return (screen - _origin()) / _scale()


func _to_screen(table: Vector2) -> Vector2:
	return _origin() + table * _scale()


func _draw() -> void:
	var zoom := _scale()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.08, 0.88))
	var cloth := Rect2(_origin(), TABLE * zoom)
	draw_rect(cloth.grow(9.0 * zoom), Color(0.36, 0.18, 0.09))
	draw_rect(cloth.grow(3.0 * zoom), Color(0.05, 0.3, 0.2))
	draw_rect(cloth, Color(0.07, 0.45, 0.28))
	draw_line(_to_screen(Vector2(50, 0)), _to_screen(Vector2(50, 100)), Color(1, 1, 1, 0.18), 2.0)
	for pocket in POCKETS:
		draw_circle(_to_screen(pocket), POCKET * 0.85 * zoom, Color(0.02, 0.02, 0.02))
	for i in balls.size():
		if not alive[i]:
			continue
		var at := _to_screen(balls[i])
		draw_circle(at + Vector2(0.8, 1.0) * zoom, RADIUS * zoom, Color(0, 0, 0, 0.3))
		draw_circle(at, RADIUS * zoom, COLORS[i])
		draw_circle(at + Vector2(-1.0, -1.1) * zoom, RADIUS * 0.28 * zoom, Color(1, 1, 1, 0.55))
	if turn == 0 and not _rolling and not over:
		var aim := (_to_table(get_local_mouse_position()) - balls[0]).normalized()
		var from := _to_screen(balls[0])
		draw_dashed_line(from, _to_screen(balls[0] + aim * 55.0), Color(1, 1, 1, 0.6), 2.0, 9.0)
		var pull := 4.0 + maxf(_charge, 0.0) * 22.0
		draw_line(_to_screen(balls[0] - aim * pull), _to_screen(balls[0] - aim * (pull + 70.0)),
				Color(0.85, 0.66, 0.38), 1.4 * zoom)
		if _charge >= 0.0:
			var bar := Rect2(cloth.position.x, cloth.end.y + 13.0 * zoom, cloth.size.x, 12)
			draw_rect(bar, Color(1, 1, 1, 0.15))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * _charge, 12)), Color(0.95, 0.6, 0.2))
	var font := get_theme_default_font()
	draw_string(font, Vector2(0, cloth.position.y - 14.0 * zoom), "You %d   ·   Computer %d   (first to %d)" % [
			score[0], score[1], WIN_AT], HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color.WHITE)
	draw_string(font, Vector2(0, size.y - 46), _text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(1, 0.9, 0.6))
	draw_string(font, Vector2(0, size.y - 18), "Aim with the mouse  ·  hold the left button for power, let go to shoot  ·  Esc leaves",
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(1, 1, 1, 0.7))


func _play(sound: StringName) -> void:
	if _players.is_empty():
		return
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = Sfx.stream(sound)
	player.play()
