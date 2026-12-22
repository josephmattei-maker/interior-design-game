# Frame times while driving the hatchback through town at rush hour with the crowd doubled.
# Needs a window (not --headless). It changes the graphics preset and money, so run it with
# APPDATA pointing at a throwaway folder, never your real one:
#   godot --path . --windowed --resolution 1920x1080 -s tools/town_bench.gd -- High Ultra Epic
# Prints the frame time, the graphics card and processor time, and the draw calls, for the day
# and for night. Time is capped at the monitor's refresh rate, so read the graphics card figure.
extends SceneTree

var main: Node
var walk: Variant
var start_at := Vector2.ZERO
var start_yaw := 0.0


func _initialize() -> void:
	run.call_deferred()


func wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	await process_frame


func measure(label: String, seconds: float) -> void:
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	await wait(1.0)
	var times: Array[float] = []
	var gpu := 0.0
	var cpu := 0.0
	var resets := 0
	var start := Time.get_ticks_msec()
	var end := start + int(seconds * 1000.0)
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() < end:
		await process_frame
		# Stopped against a building: back to the start of the road.
		if walk._car.speed < 2.0 and Time.get_ticks_msec() > start + 1500:
			resets += 1
			walk._car.park(start_at, start_yaw)
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
	times.sort()
	var total := 0.0
	for t in times:
		total += t
	var n := times.size()
	print("BENCH %-18s frame %5.1f ms (p95 %5.1f, worst %5.1f)  gpu %5.1f  cpu %4.1f  draws %d  stalls %d" % [
			label, total / n, times[int(n * 0.95)], times[n - 1], gpu / n, cpu / n,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), resets])


func run() -> void:
	root.unfocusable = true
	for i in 10:
		await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await wait(2.0)
	main.get_node("UI/MainMenu").close()
	walk = main.get_node("Walkthrough")
	var settings: Variant = main.get_node("UI/SettingsPanel")
	var folk: Variant = main.get_node("Townsfolk")
	var days: Variant = main.get_node("DayCycle")
	walk.start()
	await wait(2.5)
	var car: Variant = walk._car
	main.get_node("ClientMode").progress.add_money(30000)
	walk._open_counter(&"dealer")
	await wait(0.3)
	for button: Button in walk._modal.find_children("*", "Button", true, false):
		if button.text.begins_with("Buy") and button.text.contains("5,000"):
			button.pressed.emit()
			break
	await wait(0.3)
	walk.close_modal()
	walk._position = car.at + Vector2(0.0, -2.0)
	walk._yaw = PI
	walk._pitch = -0.3
	await wait(0.5)
	for i in 40:
		walk._move(Vector2(0.0, 0.1))
	await key(KEY_E, true)
	await key(KEY_E, false)
	await wait(0.3)
	start_at = car.at
	start_yaw = car.yaw
	folk.get_script().set("density", 2.0)
	folk.hour = 8.5
	var presets := OS.get_cmdline_user_args()
	if presets.is_empty():
		presets = PackedStringArray(["High", "Ultra", "Epic"])
	await key(KEY_W, true)
	for preset in presets:
		settings.use_preset(preset)
		for look in [0, 2]:
			days.set_time(look)
			await wait(1.5)
			await measure("%s %s" % [preset, "day" if look == 0 else "night"], 6.0)
	await key(KEY_W, false)
	quit()
