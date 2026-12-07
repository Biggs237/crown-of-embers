extends RefCounted
const SaveSystem = preload("res://scripts/logic/save_system.gd")
const State = preload("res://scripts/logic/state.gd")

func run(t) -> void:
	var dir := OS.get_cache_dir().path_join("coe_test_saves")
	DirAccess.make_dir_recursive_absolute(dir)
	var sv = SaveSystem.new(dir)
	for i in range(1, 4):
		sv.erase(i)
		t.check(not sv.exists(i), "slot %d empty" % i)
		t.eq(sv.load_slot(i), null, "empty slot loads null")
		t.check(sv.summary(i).contains("empty"), "summary says empty")
	var s = State.new()
	s.hero_name = "Wren"
	s.add_xp(120)
	s.hp = 11
	s.mp = 4
	s.gold = 321
	s.equipment["weapon"] = "iron_mace"
	s.equipment["accessory"] = "ember_ring"
	s.add_item("herb", 3)
	s.add_item("barrow_key")
	s.flags["intro_done"] = true
	s.flags["chest_b1_key"] = true
	s.map_id = "barrow1"
	s.pos = Vector2i(5, 9)
	s.facing = Vector2i(1, 0)
	s.church = {"map": "emberhold", "pos": Vector2i(19, 22)}
	s.poisoned = true
	s.torch_steps = 33
	s.playtime = 1234.5
	s.battles = 17
	s.steps = 999
	for slot in range(1, 4):
		t.check(sv.save(s, slot), "save slot %d" % slot)
		t.check(sv.exists(slot), "slot %d exists" % slot)
		t.check(not FileAccess.file_exists(sv.path(slot) + ".tmp"), "no temp file left")
		var l = sv.load_slot(slot)
		t.check(l != null, "load slot %d" % slot)
		if l == null:
			continue
		t.eq(l.slot, slot, "slot number")
		var a: Dictionary = s.to_dict()
		var b: Dictionary = l.to_dict()
		for k in a.keys():
			if k == "slot":
				continue
			t.eq(JSON.stringify(b[k]), JSON.stringify(a[k]), "round trip " + k)
		t.eq(l.pos, Vector2i(5, 9), "pos is Vector2i")
		t.eq(l.church["pos"], Vector2i(19, 22), "church pos is Vector2i")
		t.eq(l.stats(), s.stats(), "stats match after load")
		t.check(sv.summary(slot).contains("Wren LV"), "summary shows name and level")
	# slots are independent
	var other = State.new()
	other.hero_name = "Ash"
	sv.save(other, 2)
	t.eq(sv.load_slot(1).hero_name, "Wren", "slot 1 untouched")
	t.eq(sv.load_slot(2).hero_name, "Ash", "slot 2 overwritten")
	# damaged and future files are refused
	var f := FileAccess.open(sv.path(3), FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	t.eq(sv.load_slot(3), null, "damaged slot loads null")
	t.check(sv.summary(3).contains("damaged"), "summary flags damage")
	var fut: Dictionary = s.to_dict()
	fut["version"] = 99
	f = FileAccess.open(sv.path(3), FileAccess.WRITE)
	f.store_string(JSON.stringify(fut))
	f.close()
	t.eq(sv.load_slot(3), null, "future save version refused")
	# missing keys fall back to defaults
	f = FileAccess.open(sv.path(3), FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "hero_name": "Old"}))
	f.close()
	var old = sv.load_slot(3)
	t.check(old != null and old.hero_name == "Old" and old.level == 1, "sparse save loads with defaults")
	# death penalty and inn
	var d = State.new()
	d.gold = 101
	d.hp = 0
	d.map_id = "barrow2"
	var lost: int = d.apply_death()
	t.eq(d.gold, 50, "death halves gold (rounded down)")
	t.eq(lost, 51, "reports gold lost")
	t.eq(d.hp, d.max_hp(), "wake at full HP")
	t.eq(d.map_id, "emberhold", "wake in Emberhold")
	t.eq(d.pos, Vector2i(19, 22), "wake at the chapel")
	var z = State.new()
	z.gold = 0
	t.check(not z.apply_death() > 0, "nothing lost when broke")
	var inn = State.new()
	inn.gold = 5
	inn.hp = 1
	t.check(not inn.rest(6), "inn refuses short purse")
	t.eq(inn.hp, 1, "no rest without paying")
	inn.gold = 6
	inn.poisoned = true
	t.check(inn.rest(6), "inn rest")
	t.eq(inn.gold, 0, "inn takes price")
	t.check(not inn.poisoned and inn.hp == inn.max_hp(), "inn heals and cures")
	for i in range(1, 4):
		sv.erase(i)
