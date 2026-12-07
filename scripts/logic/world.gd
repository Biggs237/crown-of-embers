extends RefCounted
## Map metadata: what each map is, who lives there, chests, warps, and tiles that change with story flags.

const MapData = preload("res://scripts/logic/map_data.gd")

const CASTLE_POS := Vector2i(17, 7)

const MAPS := {
	"greenvale": {
		"name": "Greenvale", "kind": "overworld", "music": "overworld", "edge": "~",
		"warps": {Vector2i(17, 7): ["emberhold", Vector2i(12, 29), Vector2i(0, -1)],
			Vector2i(6, 26): ["barrow1", Vector2i(12, 17), Vector2i(0, -1)]},
		"signs": {Vector2i(37, 14): "east_sign"},
		"npcs": [], "chests": [],
	},
	"emberhold": {
		"name": "Emberhold", "kind": "town", "music": "town", "edge": "t",
		"exit_bottom": ["greenvale", Vector2i(17, 8), Vector2i(0, 1)],
		"warps": {}, "signs": {},
		"npcs": [
			{"id": "king", "char": "king", "pos": Vector2i(12, 1), "talk": "king"},
			{"id": "chancellor", "char": "chancellor", "pos": Vector2i(9, 3), "talk": "chancellor"},
			{"id": "scholar", "char": "scholar", "pos": Vector2i(2, 2), "talk": "scholar"},
			{"id": "guard_l", "char": "guard", "pos": Vector2i(10, 8), "talk": "guard_l"},
			{"id": "guard_r", "char": "guard2", "pos": Vector2i(14, 8), "talk": "guard_r"},
			{"id": "innkeeper", "char": "innkeeper", "pos": Vector2i(3, 14), "talk": "inn"},
			{"id": "smith", "char": "smith", "pos": Vector2i(19, 14), "talk": "smith"},
			{"id": "grocer", "char": "grocer", "pos": Vector2i(4, 23), "talk": "grocer"},
			{"id": "priest", "char": "priest", "pos": Vector2i(19, 23), "talk": "priest"},
			{"id": "fire_man", "char": "townsman", "pos": Vector2i(6, 19), "talk": "fire_man", "wander": true},
			{"id": "sister_talk", "char": "townswoman", "pos": Vector2i(15, 26), "talk": "fallen", "wander": true},
			{"id": "mott", "char": "oldman", "pos": Vector2i(9, 22), "talk": "mott"},
			{"id": "knife_kid", "char": "townsman", "pos": Vector2i(14, 13), "talk": "knife", "wander": true},
			{"id": "gate", "char": "guard", "pos": Vector2i(10, 28), "talk": "gate"},
		],
		"chests": [
			{"id": "castle_gold", "pos": Vector2i(21, 2), "gold": 25},
			{"id": "castle_herb", "pos": Vector2i(21, 4), "item": "herb"},
		],
	},
	"barrow1": {
		"name": "Briar Barrow", "kind": "dungeon", "music": "dungeon", "edge": "#", "zone": "barrow_1",
		"warps": {Vector2i(12, 18): ["greenvale", Vector2i(6, 27), Vector2i(0, 1)],
			Vector2i(12, 3): ["barrow2", Vector2i(2, 17), Vector2i(0, -1)]},
		"signs": {}, "npcs": [],
		"chests": [
			{"id": "b1_key", "pos": Vector2i(6, 2), "item": "barrow_key"},
			{"id": "b1_herb", "pos": Vector2i(8, 10), "item": "herb"},
			{"id": "b1_ring", "pos": Vector2i(18, 2), "item": "ember_ring"},
		],
		"locked": {Vector2i(12, 6): "barrow_door"},
	},
	"barrow2": {
		"name": "Briar Barrow, Lower Hall", "kind": "dungeon", "music": "dungeon", "edge": "#", "zone": "barrow_2",
		"dark": true,
		"warps": {Vector2i(2, 18): ["barrow1", Vector2i(12, 4), Vector2i(0, 1)]},
		"signs": {},
		"npcs": [{"id": "warden", "char": "warden", "pos": Vector2i(18, 3), "talk": "warden", "unless": "warden_defeated"}],
		"chests": [
			{"id": "b2_torch", "pos": Vector2i(2, 2), "item": "torch"},
			{"id": "b2_gold", "pos": Vector2i(14, 15), "gold": 60},
			{"id": "b2_herb", "pos": Vector2i(17, 17), "item": "herb"},
		],
		"boss_zone": Rect2i(15, 2, 7, 5),
	},
}


static func rows(map_id: String) -> Array:
	return MapData.ROWS[map_id]


static func size(map_id: String) -> Vector2i:
	var r := rows(map_id)
	return Vector2i(str(r[0]).length(), r.size())


static func meta(map_id: String) -> Dictionary:
	return MAPS[map_id]


static func in_bounds(map_id: String, p: Vector2i) -> bool:
	var s := size(map_id)
	return p.x >= 0 and p.y >= 0 and p.x < s.x and p.y < s.y


## The tile character at a cell after story flags are applied.
static func char_at(map_id: String, p: Vector2i, flags: Dictionary) -> String:
	if not in_bounds(map_id, p):
		return str(meta(map_id).get("edge", "#"))
	var ch := str(rows(map_id)[p.y])[p.x]
	if ch == "X" and flags.get("shard_returned", false):
		return "B"
	if ch == "L":
		var lk: Dictionary = meta(map_id).get("locked", {})
		if lk.has(p) and flags.get(lk[p], false):
			return "_"
	return ch


static func tile_name(ch: String) -> String:
	return str(MapData.LEGEND[ch][0])


static func walkable_char(ch: String) -> bool:
	return bool(MapData.LEGEND[ch][1])


static func chest_at(map_id: String, p: Vector2i):
	for c in meta(map_id)["chests"]:
		if c["pos"] == p:
			return c
	return null


static func active_npcs(map_id: String, flags: Dictionary) -> Array:
	var out := []
	for n in meta(map_id)["npcs"]:
		if n.has("unless") and flags.get(n["unless"], false):
			continue
		out.append(n)
	return out


static func is_dark(map_id: String, flags: Dictionary) -> bool:
	return bool(meta(map_id).get("dark", false)) and not flags.get("warden_defeated", false)
