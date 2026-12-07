extends SceneTree
## Prints win rates per level and monster, for tuning. godot --headless --path . -s tools/balance_report.gd
const B = preload("res://tests/test_balance.gd")
const Progression = preload("res://scripts/logic/progression.gd")

func _init() -> void:
	var gear := {1: ["oak_cudgel", "padded_tunic"], 2: ["oak_cudgel", "padded_tunic"], 3: ["hunting_knife", "padded_tunic"],
		4: ["hunting_knife", "leather_jerkin"], 5: ["hunting_knife", "leather_jerkin"], 6: ["iron_mace", "leather_jerkin"], 7: ["iron_mace", "leather_jerkin"]}
	var mons := ["thornhare", "capshroom", "cinder_moth", "pebblecrab", "bramblewolf", "gravewisp"]
	var line := "LV  "
	for m in mons:
		line += "%12s" % m.substr(0, 11)
	print(line)
	for lv in range(1, 8):
		line = "%2d  " % lv
		for m in mons:
			line += "%12.2f" % B.win_rate(lv, gear[lv][0], gear[lv][1], m, 200)
		var st = load("res://scripts/logic/progression.gd").base_stats(lv)
		print(line, "   ", st)
	for lv in [5, 6, 7, 8]:
		print("boss L%d knife/jerkin/buckler %.2f  mace/jerkin/buckler %.2f" % [lv, B.boss_rate(lv, "hunting_knife", "leather_jerkin", "buckler", 200), B.boss_rate(lv, "iron_mace", "leather_jerkin", "buckler", 200)])
	for sd in [7, 8, 9, 10]:
		print(B.playthrough(sd))
	quit()
