extends RefCounted
const Progression = preload("res://scripts/logic/progression.gd")
const State = preload("res://scripts/logic/state.gd")

func run(t) -> void:
	t.eq(Progression.xp_for_level(1), 0, "L1 needs 0")
	t.eq(Progression.xp_for_level(2), 5, "L2 needs 5")
	for lv in range(2, Progression.MAX_LEVEL + 1):
		t.check(Progression.xp_for_level(lv) > Progression.xp_for_level(lv - 1), "xp curve rises at %d" % lv)
		t.eq(Progression.level_for_xp(Progression.xp_for_level(lv)), lv, "level_for_xp exact %d" % lv)
		t.eq(Progression.level_for_xp(Progression.xp_for_level(lv) - 1), lv - 1, "level_for_xp just below %d" % lv)
		var a := Progression.base_stats(lv - 1)
		var b := Progression.base_stats(lv)
		for k in ["max_hp", "str", "def", "agi"]:
			t.check(int(b[k]) > int(a[k]), "%s grows at %d" % [k, lv])
		t.check(int(b["max_mp"]) >= int(a["max_mp"]), "mp never drops at %d" % lv)
		t.check(int(b["luck"]) >= int(a["luck"]), "luck never drops at %d" % lv)
	t.eq(Progression.level_for_xp(99999999), Progression.MAX_LEVEL, "level capped at 30")
	t.eq(Progression.base_stats(1)["max_hp"], 15, "L1 HP 15")
	t.eq(Progression.base_stats(1)["max_mp"], 0, "L1 has no MP")
	t.check(int(Progression.base_stats(30)["max_hp"]) >= 200, "L30 HP over 200")
	t.eq(Progression.spells_at(1), [], "no spells at 1")
	t.eq(Progression.spells_at(2), ["heal"], "heal at 2")
	t.eq(Progression.spells_at(4), ["heal", "firebolt"], "firebolt at 4")
	var g := Progression.level_up_gains(3, 4)
	t.eq(g["spells"], ["firebolt"], "gains list new spell")
	t.check(int(g["max_hp"]) > 0, "gains list hp")
	# state add_xp across several levels
	var s = State.new()
	s.restore_full()
	var ups: Array = s.add_xp(Progression.xp_for_level(5))
	t.eq(ups.size(), 4, "jump 1 to 5 gives 4 level ups")
	t.eq(s.level, 5, "now level 5")
	t.eq(ups[0]["level"], 2, "first up is 2")
	t.eq(s.hp, s.max_hp(), "level ups add HP when full")
	t.eq(s.xp_to_next(), Progression.xp_for_level(6) - s.xp, "xp to next")
	var s2 = State.new()
	s2.restore_full()
	s2.hp = 3
	s2.add_xp(5)
	t.eq(s2.hp, 3 + Progression.base_stats(2)["max_hp"] - 15, "wounded hero keeps the wound but gains max HP difference")
	var s3 = State.new()
	t.eq(s3.add_xp(4).size(), 0, "4 xp is not a level")
	t.eq(s3.add_xp(1).size(), 1, "5 xp is level 2")
	# equipment adds to stats
	var s4 = State.new()
	var base: Dictionary = s4.stats()
	s4.equipment["weapon"] = "iron_mace"
	s4.equipment["armor"] = "leather_jerkin"
	s4.equipment["shield"] = "buckler"
	s4.equipment["accessory"] = "ember_ring"
	var st: Dictionary = s4.stats()
	t.eq(st["atk"], base["atk"] + 10 + 1, "weapon and ring add attack")
	t.eq(st["def"], base["def"] + 5 + 4, "armor and shield add defense")
	t.eq(st["agi"], base["agi"] + 3, "ring adds agility")
	t.eq(st["luck"], base["luck"] + 6, "ring adds luck")
