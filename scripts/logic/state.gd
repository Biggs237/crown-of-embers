extends RefCounted
## The whole game state for one save slot. Serializes to a plain Dictionary.

const Data = preload("res://scripts/logic/data.gd")
const Progression = preload("res://scripts/logic/progression.gd")

const SAVE_VERSION := 1

var hero_name := "Rowan"
var level := 1
var xp := 0
var hp := 15
var mp := 0
var gold := Data.START_GOLD
var equipment := {"weapon": "", "armor": "", "shield": "", "accessory": ""}
var inventory: Array = []  # [{"id": String, "qty": int}]
var flags := {}
var map_id := "emberhold"
var pos := Vector2i(12, 2)
var facing := Vector2i(0, -1)
var church := {"map": "emberhold", "pos": Vector2i(19, 22)}
var poisoned := false
var torch_steps := 0
var playtime := 0.0
var battles := 0
var steps := 0
var slot := 1


func stats() -> Dictionary:
	var s := Progression.base_stats(level)
	var atk := int(s["str"])
	var def := int(s["def"])
	var agi := int(s["agi"])
	var luck := int(s["luck"])
	for slot_name in Data.SLOTS:
		var id: String = equipment.get(slot_name, "")
		if id == "":
			continue
		var it: Dictionary = Data.ITEMS[id]
		atk += int(it.get("atk", 0))
		def += int(it.get("def", 0))
		agi += int(it.get("agi", 0))
		luck += int(it.get("luck", 0))
	return {"max_hp": s["max_hp"], "max_mp": s["max_mp"], "atk": atk, "def": def, "agi": agi, "luck": luck, "str": s["str"]}


func max_hp() -> int:
	return int(stats()["max_hp"])


func max_mp() -> int:
	return int(stats()["max_mp"])


func spells() -> Array:
	return Progression.spells_at(level)


func restore_full() -> void:
	hp = max_hp()
	mp = max_mp()
	poisoned = false


## Adds XP. Returns the list of levels gained (empty if none).
func add_xp(amount: int) -> Array:
	var gained := []
	xp += amount
	var target := Progression.level_for_xp(xp)
	while level < target:
		var before_hp := max_hp()
		var before_mp := max_mp()
		var g := Progression.level_up_gains(level, level + 1)
		level += 1
		hp += max_hp() - before_hp
		mp += max_mp() - before_mp
		g["level"] = level
		gained.append(g)
	return gained


func xp_to_next() -> int:
	if level >= Progression.MAX_LEVEL:
		return 0
	return Progression.xp_for_level(level + 1) - xp


## Death: lose half your gold (rounded down) and wake at the last church, fully healed.
func apply_death() -> int:
	var lost := gold - gold / 2
	gold = gold / 2
	restore_full()
	torch_steps = 0
	map_id = church["map"]
	pos = church["pos"]
	facing = Vector2i(0, 1)
	return lost


## Inn: pay and recover. Returns false if you can't afford it.
func rest(price: int) -> bool:
	if gold < price:
		return false
	gold -= price
	restore_full()
	return true


# ---------------- inventory ----------------
func count(id: String) -> int:
	for e in inventory:
		if e["id"] == id:
			return int(e["qty"])
	return 0


func can_add(id: String, qty: int = 1) -> bool:
	var have := count(id)
	if have > 0:
		return have + qty <= Data.MAX_STACK
	return inventory.size() < Data.MAX_ITEM_KINDS and qty <= Data.MAX_STACK


func add_item(id: String, qty: int = 1) -> bool:
	if not can_add(id, qty):
		return false
	for e in inventory:
		if e["id"] == id:
			e["qty"] = int(e["qty"]) + qty
			return true
	inventory.append({"id": id, "qty": qty})
	return true


func remove_item(id: String, qty: int = 1) -> bool:
	for i in inventory.size():
		var e: Dictionary = inventory[i]
		if e["id"] == id:
			if int(e["qty"]) < qty:
				return false
			e["qty"] = int(e["qty"]) - qty
			if int(e["qty"]) <= 0:
				inventory.remove_at(i)
			return true
	return false


# ---------------- serialization ----------------
func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"hero_name": hero_name, "level": level, "xp": xp, "hp": hp, "mp": mp, "gold": gold,
		"equipment": equipment.duplicate(), "inventory": inventory.duplicate(true), "flags": flags.duplicate(true),
		"map_id": map_id, "pos": [pos.x, pos.y], "facing": [facing.x, facing.y],
		"church": {"map": church["map"], "pos": [church["pos"].x, church["pos"].y]},
		"poisoned": poisoned, "torch_steps": torch_steps, "playtime": playtime, "battles": battles,
		"steps": steps, "slot": slot,
	}


static func from_dict(d: Dictionary):
	var s = load("res://scripts/logic/state.gd").new()
	s.hero_name = str(d.get("hero_name", "Rowan"))
	s.level = int(d.get("level", 1))
	s.xp = int(d.get("xp", 0))
	s.hp = int(d.get("hp", 15))
	s.mp = int(d.get("mp", 0))
	s.gold = int(d.get("gold", 0))
	var eq: Dictionary = d.get("equipment", {})
	for k in s.equipment.keys():
		s.equipment[k] = str(eq.get(k, ""))
	s.inventory = []
	for e in d.get("inventory", []):
		s.inventory.append({"id": str(e["id"]), "qty": int(e["qty"])})
	s.flags = (d.get("flags", {}) as Dictionary).duplicate(true)
	s.map_id = str(d.get("map_id", "emberhold"))
	var p: Array = d.get("pos", [12, 2])
	s.pos = Vector2i(int(p[0]), int(p[1]))
	var f: Array = d.get("facing", [0, -1])
	s.facing = Vector2i(int(f[0]), int(f[1]))
	var c: Dictionary = d.get("church", {"map": "emberhold", "pos": [19, 22]})
	var cp: Array = c.get("pos", [19, 22])
	s.church = {"map": str(c.get("map", "emberhold")), "pos": Vector2i(int(cp[0]), int(cp[1]))}
	s.poisoned = bool(d.get("poisoned", false))
	s.torch_steps = int(d.get("torch_steps", 0))
	s.playtime = float(d.get("playtime", 0.0))
	s.battles = int(d.get("battles", 0))
	s.steps = int(d.get("steps", 0))
	s.slot = int(d.get("slot", 1))
	return s
