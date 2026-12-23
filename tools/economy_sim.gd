# Plays the clients in order at a fixed star rating and reports when each purchase comes within
# reach. Run: godot --headless --path . --script tools/economy_sim.gd -- [stars] [minutes_per_job] [furniture_share]
# furniture_share is the part of each payment spent on shop furniture before anything else.
extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var stars := int(args[0]) if args.size() > 0 else 4
	var minutes := float(args[1]) if args.size() > 1 else 15.0
	var share := float(args[2]) if args.size() > 2 else 0.4
	var garage: Variant = load("res://data/garage.tres")
	var prices: Array = [["Skateboard", garage.prices[&"skateboard"]], ["Dirt bike", garage.prices[&"dirtbike"]],
			["Motorbike", garage.prices[&"sportbike"]], ["Hatchback", garage.prices[&"hatchback"]],
			["Muscle coupe", garage.prices[&"muscle"]], ["70s sedan", garage.prices[&"sedan"]],
			["70s wagon", garage.prices[&"wagon"]],
			["70s van", garage.prices[&"van"]],
			["70s pickup", garage.prices[&"pickup"]],
			["70s SUV", garage.prices[&"suv"]],
			["70s coupe", garage.prices[&"coupe70"]],
			["Red supercar", garage.prices[&"supercar_red"]], ["White supercar", garage.prices[&"supercar_white"]]]
	for tier in 3:
		prices.append(["Engine %d" % (tier + 1), garage.engine_prices[tier]])
		prices.append(["Brakes %d" % (tier + 1), garage.brake_prices[tier]])
	var rating: Variant = load("res://data/client_rating.tres")
	var rules: Variant = load("res://scripts/client/progression_rules.gd").new()
	var clients: Array = []
	for file in DirAccess.get_files_at("res://data/clients"):
		if file.ends_with(".tres"):
			clients.append(load("res://data/clients/" + file))
	clients.sort_custom(func(a: Variant, b: Variant) -> bool: return a.order < b.order)
	var money := 1000
	var xp := 0
	var earned_total := 0
	var pending: Array = prices.duplicate()
	print("clients %d, stars %d, %.0f min per job" % [clients.size(), stars, minutes])
	var job := 0
	for brief: Variant in clients:
		job += 1
		var pay: int = rating.payout(brief, stars, 0)
		money += pay - int(pay * share)
		earned_total += pay
		xp += rules.xp_for(brief, stars, 0)
		var level: int = rules.level_of(xp)
		# In order: each purchase waits for the one before it, as a player saving up would.
		while not pending.is_empty():
			var item: Array = pending[0]
			if money >= item[1]:
				money -= item[1]
				pending.erase(item)
				print("job %3d (%4.1f h) level %2d: %-10s $%d bought, left $%d" % [job, job * minutes / 60.0, level, item[0], item[1], money])
			else:
				break
		if job in [5, 10, 25, 50, 100, clients.size()]:
			print("   after job %3d: level %2d, earned $%d, wallet $%d, last budget $%d pay $%d" % [job, level, earned_total, money, brief.budget, pay])
	print("not reached: ", pending.map(func(p: Array) -> String: return p[0]))
	quit()
