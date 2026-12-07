extends RefCounted
const Enc = preload("res://scripts/logic/encounters.gd")
const Data = preload("res://scripts/logic/data.gd")

func run(t) -> void:
	t.eq(Enc.terrain_for(".", "overworld"), "grass", "grass")
	t.eq(Enc.terrain_for("T", "overworld"), "forest", "forest")
	t.eq(Enc.terrain_for("h", "overworld"), "hills", "hills")
	t.eq(Enc.terrain_for("=", "overworld"), "road", "road")
	t.eq(Enc.terrain_for("C", "overworld"), "none", "castle tile safe")
	t.eq(Enc.terrain_for(".", "town"), "none", "no fights in town")
	t.eq(Enc.terrain_for("_", "dungeon"), "dungeon", "dungeon floor")
	t.eq(Enc.terrain_for("<", "dungeon"), "none", "stairs safe")
	t.check(Enc.chance("forest") > Enc.chance("grass"), "forest more dangerous than grass")
	t.check(Enc.chance("grass") > Enc.chance("road"), "roads are safer")
	t.eq(Enc.chance("none"), 0.0, "none never")
	# measured rates (grace steps included)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for terrain in ["grass", "forest", "hills", "road", "dungeon"]:
		var e = Enc.new()
		var fights := 0
		var steps := 200000
		for i in steps:
			if e.step(terrain, rng):
				fights += 1
		var expect_steps := float(Enc.GRACE_STEPS) + 1.0 / Enc.chance(terrain)
		var got := float(steps) / float(fights)
		t.check(absf(got - expect_steps) / expect_steps < 0.05, "%s: %.1f steps per fight, expected %.1f" % [terrain, got, expect_steps])
	var e2 = Enc.new()
	var any := false
	for i in 5000:
		if e2.step("none", rng):
			any = true
	t.check(not any, "no encounters on safe tiles")
	var e3 = Enc.new()
	var early := false
	for i in Enc.GRACE_STEPS:
		if e3.step("forest", rng):
			early = true
	t.check(not early, "grace steps after a map change")
	# zones
	var c := Vector2i(17, 7)
	t.eq(Enc.overworld_zone(Vector2i(17, 9), c, "grass"), "lowlands_0", "near castle zone 0")
	t.eq(Enc.overworld_zone(Vector2i(17, 9), c, "forest"), "lowlands_1", "forest bumps zone")
	t.eq(Enc.overworld_zone(Vector2i(9, 18), c, "grass"), "lowlands_1", "ponds zone 1")
	t.eq(Enc.overworld_zone(Vector2i(6, 26), c, "grass"), "lowlands_2", "barrow area zone 2")
	t.eq(Enc.overworld_zone(Vector2i(6, 26), c, "forest"), "lowlands_2", "zone capped at 2")
	# picks follow weights
	for zone in Data.ZONES.keys():
		var table: Array = Data.ZONES[zone]
		var total := 0
		for en in table:
			total += int(en[1])
			t.check(Data.MONSTERS.has(en[0]), "zone monster exists " + en[0])
		var counts := {}
		var n := 40000
		for i in n:
			var id := Enc.pick(zone, rng)
			counts[id] = int(counts.get(id, 0)) + 1
		for en in table:
			var want := float(en[1]) / float(total)
			var got := float(counts.get(en[0], 0)) / float(n)
			t.check(absf(got - want) < 0.015, "%s %s weight %.2f got %.3f" % [zone, en[0], want, got])
		t.check(not counts.has("barrow_warden"), "boss never random")
