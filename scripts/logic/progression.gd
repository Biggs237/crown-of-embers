extends RefCounted
## Leveling: XP curve and per-level base stats. Pure functions so tests can check them.

const MAX_LEVEL := 30
const Data = preload("res://scripts/logic/data.gd")


## Total XP needed to reach `level`.
static func xp_for_level(level: int) -> int:
	if level <= 1:
		return 0
	return int(round(5.0 * pow(level - 1, 2.2)))


static func level_for_xp(xp: int) -> int:
	var lv := 1
	while lv < MAX_LEVEL and xp >= xp_for_level(lv + 1):
		lv += 1
	return lv


## Base stats at a level, before equipment.
static func base_stats(level: int) -> Dictionary:
	var n := float(clampi(level, 1, MAX_LEVEL) - 1)
	return {
		"max_hp": int(round(15.0 + 5.0 * n + 0.12 * n * n)),
		"max_mp": 0 if level < 2 else int(round(4.0 + 3.0 * n)),
		"str": int(round(4.0 + 2.0 * n + 0.03 * n * n)),
		"def": int(round(3.0 + 1.4 * n)),
		"agi": int(round(4.0 + 1.5 * n)),
		"luck": int(round(3.0 + 0.8 * n)),
	}


static func spells_at(level: int) -> Array:
	var out := []
	for id in Data.SPELL_ORDER:
		if level >= int(Data.SPELLS[id]["level"]):
			out.append(id)
	return out


## Stat changes and new spells going from one level to another.
static func level_up_gains(from_level: int, to_level: int) -> Dictionary:
	var a := base_stats(from_level)
	var b := base_stats(to_level)
	var gains := {}
	for key in a.keys():
		gains[key] = int(b[key]) - int(a[key])
	var new_spells := []
	for id in spells_at(to_level):
		if not spells_at(from_level).has(id):
			new_spells.append(id)
	gains["spells"] = new_spells
	return gains
