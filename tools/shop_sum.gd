# Totals what the shop sells, level by level. Run: godot --headless --path . --script tools/shop_sum.gd
extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	await process_frame
	await process_frame
	var shop: Variant = load("res://data/shop_rules.tres")
	var rules: Variant = load("res://scripts/client/progression_rules.gd").new()
	var by_level := {}
	var count := 0
	var total := 0
	var catalog: Variant = root.get_node("/root/Catalog")
	print("catalog ", catalog.all_items().size())
	for item: Variant in catalog.all_items():
		var cost: int = shop.cost_of(item)
		if cost <= 0:
			continue
		count += 1
		total += cost
		var level: int = maxi(item.level, rules.level_for_cost(cost))
		by_level[level] = by_level.get(level, 0) + cost
	print("items for sale ", count, " total $", total)
	var keys := by_level.keys()
	keys.sort()
	var run_total := 0
	for k in keys:
		run_total += by_level[k]
		print("level %2d: +$%d  (all up to here $%d)" % [k, by_level[k], run_total])
	quit()
