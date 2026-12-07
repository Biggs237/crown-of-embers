extends RefCounted
## Random encounters: per-step chance by terrain, then a weighted monster pick by zone.

const Data = preload("res://scripts/logic/data.gd")

const GRACE_STEPS := 4  # no encounter for this many steps after a fight or map change

var grace := GRACE_STEPS


static func terrain_for(ch: String, map_kind: String) -> String:
	if map_kind == "town":
		return "none"
	if map_kind == "dungeon":
		return "dungeon" if ch in ["_", "%"] else "none"
	match ch:
		".", ",", "m", "x":
			return "grass"
		"T":
			return "forest"
		"h":
			return "hills"
		"=", ":", "B":
			return "road"
	return "none"


static func chance(terrain: String) -> float:
	var r := int(Data.TERRAIN_RATE.get(terrain, 0))
	return 0.0 if r <= 0 else 1.0 / float(r)


## Zone on the overworld by distance from the castle, pushed up one tier in forest.
static func overworld_zone(pos: Vector2i, castle: Vector2i, terrain: String) -> String:
	var d := absi(pos.x - castle.x) + absi(pos.y - castle.y)
	var tier := 0 if d < 10 else (1 if d < 20 else 2)
	if terrain == "forest":
		tier = mini(2, tier + 1)
	return "lowlands_%d" % tier


static func pick(zone: String, rng: RandomNumberGenerator) -> String:
	var table: Array = Data.ZONES[zone]
	var total := 0
	for e in table:
		total += int(e[1])
	var roll := rng.randi_range(1, total)
	for e in table:
		roll -= int(e[1])
		if roll <= 0:
			return str(e[0])
	return str(table[0][0])


func reset() -> void:
	grace = GRACE_STEPS


## Call once per step. Returns true if a battle starts.
func step(terrain: String, rng: RandomNumberGenerator) -> bool:
	if grace > 0:
		grace -= 1
		return false
	var c := chance(terrain)
	if c > 0.0 and rng.randf() < c:
		grace = GRACE_STEPS
		return true
	return false
