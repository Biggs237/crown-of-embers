extends RefCounted
## Turn-based battle logic: one hero against one monster, DW1 style.
## Every action returns a list of events ({"text", "sfx", "fx"}) that the battle screen plays in order.

const Data = preload("res://scripts/logic/data.gd")

var state  # GameState
var rng: RandomNumberGenerator
var monster_id := ""
var m: Dictionary = {}
var m_hp := 0
var m_def := 0
var outcome := ""  # "", "won", "lost", "fled", "monster_fled"
var reward_xp := 0
var reward_gold := 0
var level_ups: Array = []
var round_no := 0
# boss state
var boss_step := 0
var boss_phase := 1
var shell := false
var staggered := false
var hardened := false


func _init(game_state, id: String, random: RandomNumberGenerator) -> void:
	state = game_state
	rng = random
	monster_id = id
	m = (Data.MONSTERS[id] as Dictionary).duplicate(true)
	m_hp = int(m["hp"])
	m_def = int(m["def"])


func is_boss() -> bool:
	return bool(m.get("boss", false))


func mname() -> String:
	return str(m["name"])


# ---------------- formulas (static, tested directly) ----------------
static func phys_damage(atk: float, def: float, rng_: RandomNumberGenerator) -> int:
	var base := atk - def / 2.0
	if base < 1.0:
		return rng_.randi_range(0, 1)
	return maxi(1, int(floor(base * rng_.randf_range(0.6, 1.0))))


static func crit_chance(luck: int) -> float:
	return 1.0 / 32.0 + float(luck) / 400.0


static func crit_damage(atk: float, rng_: RandomNumberGenerator) -> int:
	return maxi(1, int(floor(atk * rng_.randf_range(0.85, 1.0))))


static func run_chance(p_agi: int, m_agi: int) -> float:
	return clampf(0.45 + float(p_agi - m_agi) * 0.05, 0.15, 0.95)


static func ambush_chance(p_agi: int, m_agi: int) -> float:
	if m_agi <= p_agi:
		return 0.0
	return clampf(0.05 + float(m_agi - p_agi) * 0.04, 0.0, 0.4)


static func player_evade(luck: int, agi: int) -> float:
	return clampf(1.0 / 48.0 + float(luck) / 800.0 + float(agi) / 1600.0, 0.0, 0.12)


func _ev(text: String, sfx: String = "", fx: String = "") -> Dictionary:
	return {"text": text, "sfx": sfx, "fx": fx}


# ---------------- battle flow ----------------
func start() -> Array:
	var ev := [_ev("%s %s bars the way!" % [_article(mname()), mname()] if not is_boss() else "The %s rises from its stone seat!" % mname(), "encounter")]
	if not is_boss():
		var s: Dictionary = state.stats()
		if rng.randf() < ambush_chance(int(s["agi"]), int(m["agi"])):
			ev.append(_ev("The %s strikes before you are ready!" % mname()))
			ev.append_array(_monster_turn())
	return ev


static func _article(n: String) -> String:
	return "An" if "AEIOU".contains(n.substr(0, 1)) else "A"


func player_fight() -> Array:
	var ev := []
	round_no += 1
	var s: Dictionary = state.stats()
	ev.append(_ev("%s attacks!" % state.hero_name))
	if rng.randf() < float(m.get("evade", 0.0)):
		ev.append(_ev("The %s dodges!" % mname(), "miss"))
	elif shell:
		var d := rng.randi_range(0, 1)
		ev.append(_ev("Your blow glances off the stone shell!", "bump"))
		ev.append_array(_hurt_monster(d))
	elif rng.randf() < crit_chance(int(s["luck"])):
		var d := crit_damage(float(s["atk"]), rng)
		ev.append(_ev("A mighty blow!", "crit", "flash"))
		ev.append_array(_hurt_monster(d))
	else:
		var d := phys_damage(float(s["atk"]), float(m_def), rng)
		if d == 0:
			ev.append(_ev("A miss! No damage.", "miss"))
		else:
			ev.append_array(_hurt_monster(d))
	return _after_player(ev)


func can_cast(spell_id: String) -> bool:
	var sp: Dictionary = Data.SPELLS[spell_id]
	return state.spells().has(spell_id) and state.mp >= int(sp["mp"]) and bool(sp["battle"])


func player_spell(spell_id: String) -> Array:
	var ev := []
	round_no += 1
	var sp: Dictionary = Data.SPELLS[spell_id]
	if state.mp < int(sp["mp"]):
		return [_ev("Not enough MP.")]
	state.mp -= int(sp["mp"])
	ev.append(_ev("%s casts %s!" % [state.hero_name, sp["name"]], "spell"))
	if spell_id == "heal":
		var amt := rng.randi_range(int(sp["heal"][0]), int(sp["heal"][1]))
		var before: int = state.hp
		state.hp = mini(state.max_hp(), state.hp + amt)
		ev.append(_ev("%s recovers %d HP." % [state.hero_name, state.hp - before], "heal"))
	elif spell_id == "firebolt":
		var d := firebolt_damage(sp)
		if shell:
			d = int(round(d * 1.5))
			shell = false
			staggered = true
			ev.append(_ev("The stone shell shatters! The Warden staggers!", "shatter", "shake"))
		elif m.has("fire_resist"):
			ev.append(_ev("The %s is wreathed in flame already. It resists!" % mname(), "fire"))
		else:
			ev.append(_ev("Fire bursts over the %s!" % mname(), "fire", "flash"))
		ev.append_array(_hurt_monster(d))
	return _after_player(ev)


func firebolt_damage(sp: Dictionary) -> int:
	var d := rng.randi_range(int(sp["dmg"][0]), int(sp["dmg"][1]))
	if m.has("fire_resist"):
		d = int(round(d * (1.0 - float(m["fire_resist"]))))
	return maxi(1, d)


func player_item(item_id: String) -> Array:
	var ev := []
	round_no += 1
	var it: Dictionary = Data.ITEMS[item_id]
	if not state.remove_item(item_id):
		return [_ev("You have none left.")]
	ev.append(_ev("%s uses the %s." % [state.hero_name, it["name"]]))
	if it.has("heal"):
		var amt := rng.randi_range(int(it["heal"][0]), int(it["heal"][1]))
		var before: int = state.hp
		state.hp = mini(state.max_hp(), state.hp + amt)
		ev.append(_ev("%s recovers %d HP." % [state.hero_name, state.hp - before], "heal"))
	elif it.get("cure", "") == "poison":
		state.poisoned = false
		ev.append(_ev("The poison fades.", "heal"))
	else:
		state.add_item(item_id)
		ev.append(_ev("Nothing happens."))
	return _after_player(ev)


func player_run() -> Array:
	var ev := []
	round_no += 1
	ev.append(_ev("%s tries to run." % state.hero_name, "run"))
	if is_boss():
		ev.append(_ev("The Warden blocks the only way out!"))
		return _after_player(ev)
	var s: Dictionary = state.stats()
	if rng.randf() < run_chance(int(s["agi"]), int(m["agi"])):
		outcome = "fled"
		ev.append(_ev("You got away!"))
		return ev
	ev.append(_ev("But the %s cuts you off!" % mname()))
	return _after_player(ev)


func _hurt_monster(d: int) -> Array:
	m_hp -= d
	var ev := [_ev("The %s takes %d damage." % [mname(), d], "hit", "blink")]
	if m_hp <= 0:
		m_hp = 0
		outcome = "won"
		reward_xp = int(m["xp"])
		var g := float(m["gold"])
		reward_gold = maxi(1, int(round(g * rng.randf_range(0.85, 1.15)))) if not is_boss() else int(g)
		ev.append(_ev("You defeated the %s!" % mname(), "", "vanish"))
	return ev


func _after_player(ev: Array) -> Array:
	if outcome != "":
		return ev
	if is_boss() and boss_phase == 1 and m_hp * 2 <= int(m["hp"]):
		boss_phase = 2
		boss_step = 2 if shell else 0
		ev.append(_ev("The Warden's eyes burn red. It moves faster now!", "shell"))
	ev.append_array(_monster_turn())
	if outcome == "" and state.poisoned:
		var p := rng.randi_range(1, 2)
		state.hp = maxi(1, state.hp - p)
		ev.append(_ev("The poison burns. You lose %d HP." % p, "poison"))
	return ev


func _hurt_player(d: int) -> Array:
	state.hp = maxi(0, state.hp - d)
	var ev := [_ev("%s takes %d damage." % [state.hero_name, d], "hurt", "shake")]
	if state.hp <= 0:
		outcome = "lost"
		ev.append(_ev("%s has fallen..." % state.hero_name))
	return ev


func _pick_action() -> String:
	var total := 0
	for a in m["actions"]:
		total += int(a[1])
	var roll := rng.randi_range(1, total)
	for a in m["actions"]:
		roll -= int(a[1])
		if roll <= 0:
			return str(a[0])
	return "attack"


func boss_pattern() -> Array:
	return ["attack", "attack", "shell", "quake"] if boss_phase == 1 else ["attack", "shell", "quake"]


func _monster_turn() -> Array:
	var s: Dictionary = state.stats()
	if not is_boss() and float(m.get("flee", 0.0)) > 0.0 and int(s["atk"]) >= 2 * int(m["atk"]):
		if rng.randf() < float(m["flee"]):
			outcome = "monster_fled"
			return [_ev("The %s runs away!" % mname(), "run")]
	var action := "attack"
	if is_boss():
		var pat := boss_pattern()
		action = pat[boss_step % pat.size()]
		boss_step += 1
	else:
		action = _pick_action()
	return _do_action(action, s)


func _do_action(action: String, s: Dictionary) -> Array:
	var ev := []
	var atk := float(m["atk"])
	match action:
		"attack":
			ev.append(_ev("The %s attacks!" % mname()))
			if rng.randf() < player_evade(int(s["luck"]), int(s["agi"])):
				ev.append(_ev("You dodge!", "miss"))
			else:
				var d := phys_damage(atk, float(s["def"]), rng)
				if d == 0:
					ev.append(_ev("It misses!", "miss"))
				else:
					ev.append_array(_hurt_player(d))
		"spores":
			ev.append(_ev("The Capshroom puffs a cloud of spores!", "poison"))
			if not state.poisoned and rng.randf() < 0.7:
				state.poisoned = true
				ev.append(_ev("You are poisoned!", "poison"))
			else:
				ev.append(_ev("You hold your breath in time."))
		"ember_dust":
			ev.append(_ev("The Cinder Moth scatters burning dust!", "fire"))
			ev.append_array(_hurt_player(rng.randi_range(3, 6)))
		"harden":
			if hardened:
				return _do_action("attack", s)
			hardened = true
			m_def = int(round(m_def * 1.5))
			ev.append(_ev("The Pebblecrab pulls into its shell. Its defense rises!", "shell"))
		"savage_bite":
			ev.append(_ev("The Bramblewolf lunges with a savage bite!"))
			ev.append_array(_hurt_player(phys_damage(atk * 1.5, float(s["def"]), rng)))
		"chill_touch":
			ev.append(_ev("The Gravewisp's cold hand passes through you!", "poison"))
			var mp_loss := mini(state.mp, rng.randi_range(1, 3))
			state.mp -= mp_loss
			ev.append_array(_hurt_player(rng.randi_range(4, 8)))
			if mp_loss > 0 and outcome == "":
				ev.append(_ev("You lose %d MP." % mp_loss))
		"shell":
			shell = true
			staggered = false
			ev.append(_ev("The Warden drags the barrow stone over its body!", "shell"))
			ev.append(_ev("The ground trembles. It is gathering strength!"))
		"quake":
			if staggered:
				staggered = false
				ev.append(_ev("The Warden reels and cannot strike!"))
			else:
				shell = false
				ev.append(_ev("GRAVE QUAKE! The whole barrow shakes!", "quake", "bigshake"))
				ev.append_array(_hurt_player(maxi(6, phys_damage(atk * 1.6, float(s["def"]), rng))))
	return ev


## Applies rewards to state after a win. Returns level-up gain dictionaries.
func grant_rewards() -> Array:
	if outcome != "won":
		return []
	state.gold += reward_gold
	state.battles += 1
	level_ups = state.add_xp(reward_xp)
	return level_ups
