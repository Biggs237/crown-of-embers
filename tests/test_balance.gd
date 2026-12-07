extends RefCounted
## Plays the slice with a simple bot many times to check pacing and the boss.
const Combat = preload("res://scripts/logic/combat.gd")
const State = preload("res://scripts/logic/state.gd")
const Data = preload("res://scripts/logic/data.gd")
const Shop = preload("res://scripts/logic/shop.gd")
const Enc = preload("res://scripts/logic/encounters.gd")
const Progression = preload("res://scripts/logic/progression.gd")

const UPGRADES := ["hunting_knife", "leather_jerkin", "buckler", "iron_mace", "chain_vest"]


## One fight with a sensible player. Returns [outcome, rounds].
static func fight(s, id: String, rng: RandomNumberGenerator, allow_run := true) -> Array:
	var c = Combat.new(s, id, rng)
	c.start()
	var rounds := 0
	while c.outcome == "" and rounds < 80:
		rounds += 1
		var low: bool = s.hp * 100 < s.max_hp() * (45 if c.is_boss() else 35)
		if c.is_boss() and c.shell and c.can_cast("firebolt"):
			c.player_spell("firebolt")
		elif low and c.can_cast("heal") and s.max_hp() - s.hp >= 12:
			c.player_spell("heal")
		elif low and s.count("herb") > 0:
			c.player_item("herb")
		elif id == "pebblecrab" and c.can_cast("firebolt"):
			c.player_spell("firebolt")
		elif allow_run and not c.is_boss() and (int(s.stats()["atk"]) - c.m_def / 2.0 < 2.0 or (low and s.count("herb") == 0)):
			c.player_run()  # a real player runs from fights they can't win
		else:
			c.player_fight()
	if c.outcome == "won":
		c.grant_rewards()
	return [c.outcome, rounds]


static func _shop(s) -> void:
	for id in UPGRADES:
		var slot: String = Data.ITEMS[id]["type"]
		var cur: String = s.equipment[slot]
		if cur != "" and Shop.price(cur) >= Shop.price(id):
			continue
		var refund := Shop.sell_price(cur) if cur != "" else 0
		if s.gold + refund >= Shop.price(id) + 8:
			Shop.buy(s, id)
			Shop.equip(s, id)
			if cur != "":
				Shop.sell(s, cur)
		break
	while s.count("herb") < 3 and s.gold >= 8 + 20:
		Shop.buy(s, "herb")


## Whole-slice run. Returns stats about it.
static func playthrough(seed_: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var s = State.new()
	s.restore_full()
	s.gold = Data.START_GOLD + Data.KING_GIFT_GOLD
	s.add_item("herb", 2)
	Shop.buy(s, "oak_cudgel"); Shop.equip(s, "oak_cudgel")
	Shop.buy(s, "padded_tunic"); Shop.equip(s, "padded_tunic")
	var battles := 0
	var rounds := 0
	var deaths := 0
	var knife_at := -1
	var inns := 0
	var boss_tries := 0
	var won := false
	var death_log := []
	while battles < 400 and not won:
		# where to hunt
		var zone := "lowlands_0"
		if s.level >= 2: zone = "lowlands_1"
		if s.level >= 4: zone = "lowlands_2"
		var ready: bool = s.level >= 7 or (s.level >= 6 and s.equipment["shield"] != "")
		if ready:
			# the barrow: about 7 fights on the way down, then the Warden
			var retreat := false
			for i in 7:
				var r := fight(s, Enc.pick("barrow_1" if i < 4 else "barrow_2", rng), rng)
				battles += 1
				rounds += int(r[1])
				if r[0] == "lost":
					death_log.append("barrow L%d" % s.level)
					break
				while s.hp * 100 < s.max_hp() * 70 and s.mp >= 3 + 6:
					s.mp -= 3  # field Heal between fights, keeping MP for Firebolt
					s.hp = mini(s.max_hp(), s.hp + rng.randi_range(10, 16))
				if s.hp * 100 < s.max_hp() * 45 and s.count("herb") == 0 and s.mp < 3:
					retreat = true
					break
			if not retreat and (s.hp * 100 < s.max_hp() * 60 or s.mp < 6):
				retreat = true  # too worn for the Warden: walk out and rest
			if retreat:
				s.rest(Data.INN_PRICE)
				_shop(s)
				continue
			if s.hp > 0:
				boss_tries += 1
				var rb := fight(s, "barrow_warden", rng)
				battles += 1
				rounds += int(rb[1])
				if rb[0] == "won":
					won = true
					break
				death_log.append("boss L%d %s/%s/%s" % [s.level, s.equipment["weapon"], s.equipment["armor"], s.equipment["shield"]])
			deaths += 1
			s.apply_death()
			_shop(s)
			continue
		var r2 := fight(s, Enc.pick(zone, rng), rng)
		battles += 1
		rounds += int(r2[1])
		if r2[0] == "lost":
			death_log.append("%s L%d %s" % [zone, s.level, s.equipment["weapon"]])
			deaths += 1
			s.apply_death()
			_shop(s)
			continue
		if s.hp * 100 < s.max_hp() * 45:
			if s.rest(Data.INN_PRICE):
				inns += 1
			else:
				s.hp = s.max_hp()  # rough: walks it off with herbs and Heal
		_shop(s)
		if knife_at < 0 and (s.equipment["weapon"] == "hunting_knife" or s.equipment["weapon"] == "iron_mace"):
			knife_at = battles
	return {"won": won, "battles": battles, "rounds": rounds, "deaths": deaths, "level": s.level, "knife_at": knife_at,
		"inns": inns, "boss_tries": boss_tries, "gold": s.gold, "death_log": death_log}


## Boss win rate for a given level and gear, full HP/MP and 4 herbs.
static func boss_rate(level: int, weapon: String, armor: String, shield: String, n: int) -> float:
	var wins := 0
	for i in n:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5000 + i
		var s = State.new()
		s.add_xp(Progression.xp_for_level(level))
		s.restore_full()
		s.equipment["weapon"] = weapon
		s.equipment["armor"] = armor
		s.equipment["shield"] = shield
		s.add_item("herb", 4)
		if fight(s, "barrow_warden", rng)[0] == "won":
			wins += 1
	return float(wins) / float(n)


static func win_rate(level: int, weapon: String, armor: String, id: String, n: int) -> float:
	var wins := 0
	for i in n:
		var rng := RandomNumberGenerator.new()
		rng.seed = 9000 + i
		var s = State.new()
		s.add_xp(Progression.xp_for_level(level))
		s.restore_full()
		s.equipment["weapon"] = weapon
		s.equipment["armor"] = armor
		var r := fight(s, id, rng, false)
		if r[0] != "lost":
			wins += 1
	return float(wins) / float(n)


func run(t) -> void:
	# early fights are safe for a fresh hero, the woods are not
	t.check(win_rate(1, "oak_cudgel", "padded_tunic", "thornhare", 300) > 0.97, "L1 beats Thornhares")
	t.check(win_rate(1, "oak_cudgel", "padded_tunic", "capshroom", 300) > 0.9, "L1 beats Capshrooms")
	t.check(win_rate(1, "oak_cudgel", "padded_tunic", "bramblewolf", 300) < 0.5, "L1 should fear Bramblewolves")
	t.check(win_rate(5, "hunting_knife", "leather_jerkin", "bramblewolf", 300) > 0.85, "L5 with gear handles wolves")
	# the Warden is a real wall that gear and the Firebolt trick get you past
	var weak := boss_rate(4, "hunting_knife", "padded_tunic", "", 300)
	var ready := boss_rate(6, "hunting_knife", "leather_jerkin", "buckler", 300)
	var strong := boss_rate(7, "iron_mace", "leather_jerkin", "buckler", 300)
	t.check(weak < 0.15, "L4 loses to the Warden (%.2f)" % weak)
	t.check(ready > 0.5 and ready < 0.95, "L6 with shop gear beats the Warden most of the time (%.2f)" % ready)
	t.check(strong >= ready, "more levels and a better weapon help (%.2f)" % strong)
	# full playthroughs
	var n := 60
	var tot_b := 0
	var tot_r := 0
	var tot_k := 0
	var k_n := 0
	var wins := 0
	var lv := 0
	var deaths := 0
	for i in n:
		var p := playthrough(100 + i)
		if p["won"]:
			wins += 1
		tot_b += int(p["battles"])
		tot_r += int(p["rounds"])
		lv += int(p["level"])
		deaths += int(p["deaths"])
		if int(p["knife_at"]) > 0:
			tot_k += int(p["knife_at"])
			k_n += 1
	var avg_b := float(tot_b) / n
	var avg_r := float(tot_r) / n
	var avg_k := float(tot_k) / maxf(1.0, k_n)
	# Rough clock: ~22 steps per fight at 0.17 s, ~8 s per fight for intro and rewards, ~6 s per round,
	# plus about 9 minutes of talking, shopping, walking to the barrow and exploring it.
	var minutes := (avg_b * (22.0 * 0.17 + 8.0) + avg_r * 6.0) / 60.0 + 9.0
	print("  balance: %d/%d runs win, avg %.1f battles, %.1f rounds, level %.1f at the end, %.2f deaths, knife after %.1f fights, ~%.0f min" % [wins, n, avg_b, avg_r, float(lv) / n, float(deaths) / n, avg_k, minutes])
	print("  boss win rate (full HP, 4 herbs): L4 knife %.2f, L6 knife/jerkin/buckler %.2f, L7 mace/jerkin/buckler %.2f" % [weak, ready, strong])
	t.check(wins == n, "every bot run finishes the slice")
	t.check(avg_k >= 4.0 and avg_k <= 16.0, "first upgrade takes a little grinding (%.1f fights)" % avg_k)
	t.check(minutes >= 28.0 and minutes <= 50.0, "slice length about 30 to 45 minutes (%.0f)" % minutes)
