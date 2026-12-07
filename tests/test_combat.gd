extends RefCounted
const Combat = preload("res://scripts/logic/combat.gd")
const State = preload("res://scripts/logic/state.gd")
const Data = preload("res://scripts/logic/data.gd")
const Progression = preload("res://scripts/logic/progression.gd")

func _rng(seed_: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return r

func _hero(level: int):
	var s = State.new()
	s.add_xp(Progression.xp_for_level(level))
	s.restore_full()
	return s

func run(t) -> void:
	var rng := _rng(1)
	# physical damage bounds
	var lo := 999
	var hi := -1
	for i in 5000:
		var d := Combat.phys_damage(10.0, 4.0, rng)
		lo = mini(lo, d)
		hi = maxi(hi, d)
		t.check(d >= 4 and d <= 8, "phys 10 vs 4 in [4,8]")
	t.eq(lo, 4, "phys min 10 vs 4")
	t.eq(hi, 7, "phys max 10 vs 4 (base 8, top roll just under 1.0)")
	var zeros := 0
	for i in 2000:
		var d := Combat.phys_damage(3.0, 10.0, rng)
		t.check(d == 0 or d == 1, "weak attack does 0 or 1")
		if d == 0:
			zeros += 1
	t.check(zeros > 800 and zeros < 1200, "weak attack 0 about half the time")
	for atk in range(1, 60, 3):
		for def in range(0, 60, 5):
			var d := Combat.phys_damage(float(atk), float(def), rng)
			t.check(d >= 0 and d <= atk, "damage never above attack (%d vs %d)" % [atk, def])
	# crit, run, ambush, evade
	t.check(absf(Combat.crit_chance(0) - 1.0 / 32.0) < 0.0001, "crit base 1/32")
	t.check(Combat.crit_chance(20) > Combat.crit_chance(3), "luck raises crit")
	t.check(Combat.crit_chance(30) < 0.15, "crit stays rare")
	t.check(absf(Combat.run_chance(10, 10) - 0.45) < 0.0001, "run even agi 45%")
	t.check(Combat.run_chance(30, 3) <= 0.95, "run capped 95%")
	t.check(Combat.run_chance(1, 40) >= 0.15, "run floor 15%")
	t.check(Combat.run_chance(12, 5) > Combat.run_chance(5, 12), "faster hero runs better")
	t.eq(Combat.ambush_chance(10, 8), 0.0, "no ambush by slower monster")
	t.check(Combat.ambush_chance(5, 14) > 0.0 and Combat.ambush_chance(5, 14) <= 0.4, "ambush bounded")
	t.check(Combat.player_evade(30, 60) <= 0.12, "evade capped")
	for a in range(1, 40, 4):
		for b in range(1, 40, 4):
			var rc := Combat.run_chance(a, b)
			t.check(rc >= 0.15 and rc <= 0.95, "run chance in range")
	# a normal fight to the end
	for seed_ in 200:
		var s = _hero(3)
		s.equipment["weapon"] = "hunting_knife"
		var c = Combat.new(s, "thornhare", _rng(seed_))
		c.start()
		var guard := 0
		while c.outcome == "" and guard < 60:
			c.player_fight()
			guard += 1
		t.check(c.outcome in ["won", "monster_fled", "lost"], "fight ends")
		if c.outcome == "won":
			var g0: int = s.gold
			c.grant_rewards()
			t.eq(s.gold - g0, c.reward_gold, "gold granted")
			t.check(c.reward_gold >= 2 and c.reward_gold <= 4, "thornhare gold 3 +-15%")
			t.eq(c.reward_xp, 1, "thornhare xp")
			t.eq(c.m_hp, 0, "monster hp 0 on win")
	# rewards can't be granted twice by mistake on a fled fight
	var s0 = _hero(1)
	var cf = Combat.new(s0, "thornhare", _rng(3))
	cf.outcome = "fled"
	t.eq(cf.grant_rewards().size(), 0, "no rewards when fled")
	# boss: shell then quake
	var sb = _hero(7)
	var cb = Combat.new(sb, "barrow_warden", _rng(5))
	t.check(cb.is_boss(), "warden is boss")
	t.eq(cb.boss_pattern(), ["attack", "attack", "shell", "quake"], "phase 1 pattern")
	cb.start()
	sb.hp = 999
	cb.player_fight()  # warden attacks
	cb.player_fight()  # warden attacks
	cb.player_fight()  # warden shells
	t.check(cb.shell, "shell up on 3rd turn")
	var hp_before: int = cb.m_hp
	var ev: Array = cb.player_fight()  # blow glances, then quake
	t.check(hp_before - cb.m_hp <= 1, "physical vs shell does at most 1")
	var texts := ""
	for e in ev:
		texts += e["text"]
	t.check(texts.contains("GRAVE QUAKE"), "quake follows unbroken shell")
	t.check(not cb.shell, "shell drops after quake")
	# firebolt breaks the shell and skips the quake
	var sb2 = _hero(7)
	var cb2 = Combat.new(sb2, "barrow_warden", _rng(9))
	sb2.hp = 999
	cb2.boss_step = 2
	cb2.player_fight()
	t.check(cb2.shell, "shell up")
	sb2.mp = 20
	var mhp: int = cb2.m_hp
	var ev2: Array = cb2.player_spell("firebolt")
	var t2 := ""
	for e in ev2:
		t2 += e["text"]
	t.check(t2.contains("shatters"), "firebolt shatters shell")
	t.check(t2.contains("reels"), "staggered warden loses its quake")
	t.check(not t2.contains("GRAVE QUAKE"), "no quake after shatter")
	t.check(mhp - cb2.m_hp >= int(round(9 * 1.5)), "shatter bonus damage")
	t.eq(sb2.mp, 18, "firebolt costs 2 MP")
	# boss phase 2 at half HP
	var sb3 = _hero(7)
	var cb3 = Combat.new(sb3, "barrow_warden", _rng(2))
	sb3.hp = 999
	cb3.m_hp = int(Data.MONSTERS["barrow_warden"]["hp"]) / 2 + 1
	var guard2 := 0
	while cb3.boss_phase == 1 and cb3.outcome == "" and guard2 < 40:
		cb3.player_fight()
		guard2 += 1
	t.eq(cb3.boss_phase, 2, "phase 2 reached")
	t.eq(cb3.boss_pattern().size(), 3, "phase 2 pattern is faster")
	# cannot run from the boss
	var sb4 = _hero(7)
	var cb4 = Combat.new(sb4, "barrow_warden", _rng(4))
	sb4.hp = 999
	for i in 30:
		cb4.player_run()
	t.check(cb4.outcome != "fled", "no running from the warden")
	# running works sometimes against normal monsters
	var fled := 0
	for seed_ in 400:
		var s = _hero(5)
		var c = Combat.new(s, "capshroom", _rng(seed_))
		s.hp = 999
		c.player_run()
		if c.outcome == "fled":
			fled += 1
	var expect := Combat.run_chance(int(_hero(5).stats()["agi"]), 3)
	t.check(absf(float(fled) / 400.0 - expect) < 0.08, "run rate matches formula")
	# heal spell
	var sh = _hero(3)
	sh.hp = 1
	var ch = Combat.new(sh, "thornhare", _rng(6))
	t.check(ch.can_cast("heal"), "can cast heal at L3")
	t.check(not ch.can_cast("firebolt"), "no firebolt before L4")
	var mp0: int = sh.mp
	ch.player_spell("heal")
	t.eq(sh.mp, mp0 - 3, "heal costs 3")
	t.check(sh.hp >= 1, "hero alive after heal")
	sh.hp = sh.max_hp() - 2
	sh.mp = 10
	var ch2 = Combat.new(sh, "thornhare", _rng(7))
	ch2.player_spell("heal")
	t.check(sh.hp <= sh.max_hp(), "heal capped at max")
	sh.mp = 1
	t.check(not ch2.can_cast("heal"), "not enough MP blocks cast")
	# fire resist
	var sm = _hero(5)
	var cm = Combat.new(sm, "cinder_moth", _rng(8))
	for i in 200:
		var d: int = cm.firebolt_damage(Data.SPELLS["firebolt"])
		t.check(d >= 4 and d <= 7, "moth halves firebolt")
	# harden only once
	var sc = _hero(4)
	var cc = Combat.new(sc, "pebblecrab", _rng(10))
	sc.hp = 999
	var base_def: int = cc.m_def
	for i in 40:
		cc._do_action("harden", sc.stats())
	t.eq(cc.m_def, int(round(base_def * 1.5)), "harden applies once")
	# spores poison and poison ticks
	var sp = _hero(2)
	sp.hp = 999
	var cpz = Combat.new(sp, "capshroom", _rng(11))
	var got := false
	for i in 20:
		cpz._do_action("spores", sp.stats())
		if sp.poisoned:
			got = true
	t.check(got, "spores can poison")
	var hp1: int = sp.hp
	cpz.player_fight()
	t.check(sp.hp < hp1 or cpz.outcome != "", "poison or attack costs HP")
	# herbs in battle
	var si = _hero(2)
	si.add_item("herb", 2)
	si.hp = 3
	var ci = Combat.new(si, "thornhare", _rng(12))
	ci.player_item("herb")
	t.eq(si.count("herb"), 1, "herb consumed")
	t.check(si.hp > 3, "herb heals")
	# losing
	var sl = _hero(1)
	var cl = Combat.new(sl, "gravewisp", _rng(13))
	var guard3 := 0
	while cl.outcome == "" and guard3 < 100:
		cl.player_fight()
		guard3 += 1
	t.eq(cl.outcome, "lost", "L1 hero loses to a gravewisp")
	t.eq(sl.hp, 0, "hp 0 on loss")
	# determinism: same seed, same fight
	var a1 = _hero(3)
	var a2 = _hero(3)
	var c1 = Combat.new(a1, "capshroom", _rng(77))
	var c2 = Combat.new(a2, "capshroom", _rng(77))
	var log1 := []
	var log2 := []
	for i in 8:
		for e in c1.player_fight(): log1.append(e["text"])
		for e in c2.player_fight(): log2.append(e["text"])
	t.eq(log1, log2, "seeded fights are deterministic")
	# every monster has art and valid data
	for id in Data.MONSTERS.keys():
		var m: Dictionary = Data.MONSTERS[id]
		t.check(ResourceLoader.exists("res://assets/monsters/%s.png" % id), "art for " + id)
		t.check(ResourceLoader.exists("res://assets/ui/backdrop_%s.png" % m["backdrop"]), "backdrop for " + id)
		for k in ["hp", "atk", "def", "agi", "xp", "gold"]:
			t.check(int(m[k]) > 0, "%s has %s" % [id, k])
	t.eq(Data.MONSTERS.size(), 7, "6 monsters plus the boss")
