extends RefCounted
const World = preload("res://scripts/logic/world.gd")
const MapData = preload("res://scripts/logic/map_data.gd")
const TileIds = preload("res://scripts/logic/tile_ids.gd")
const CharIds = preload("res://scripts/logic/char_ids.gd")
const Data = preload("res://scripts/logic/data.gd")
const Text = preload("res://scripts/logic/text.gd")

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


func _blocked(map_id: String, p: Vector2i, flags: Dictionary) -> bool:
	if not World.in_bounds(map_id, p):
		return true
	var ch := World.char_at(map_id, p, flags)
	if not World.walkable_char(ch):
		return true
	if World.chest_at(map_id, p) != null:
		return true
	for n in World.active_npcs(map_id, flags):
		if n["pos"] == p:
			return true
	return false


func _reach(map_id: String, start: Vector2i, flags: Dictionary) -> Dictionary:
	var seen := {start: true}
	var q := [start]
	while not q.is_empty():
		var p: Vector2i = q.pop_front()
		for d in DIRS:
			var n: Vector2i = p + d
			if seen.has(n) or _blocked(map_id, n, flags):
				continue
			seen[n] = true
			q.append(n)
	return seen


func _adjacent(seen: Dictionary, p: Vector2i) -> bool:
	for d in DIRS:
		if seen.has(p + d):
			return true
	return false


func run(t) -> void:
	for id in MapData.ROWS.keys():
		var rows: Array = MapData.ROWS[id]
		var w := str(rows[0]).length()
		for r in rows:
			t.eq(str(r).length(), w, "%s rows are equal width" % id)
			for ch in str(r):
				t.check(MapData.LEGEND.has(ch), "%s legend has %s" % [id, ch])
		t.check(World.MAPS.has(id), "meta for " + id)
	for ch in MapData.LEGEND.keys():
		t.check(TileIds.IDS.has(MapData.LEGEND[ch][0]), "tile art for " + MapData.LEGEND[ch][0])
	for id in World.MAPS.keys():
		var meta: Dictionary = World.MAPS[id]
		for p in meta["warps"].keys():
			var w: Array = meta["warps"][p]
			t.check(World.in_bounds(id, p), "warp source in bounds %s %s" % [id, p])
			t.check(World.MAPS.has(w[0]), "warp target map " + str(w[0]))
			t.check(not _blocked(w[0], w[1], {}), "warp lands on open ground %s %s" % [w[0], w[1]])
			t.check(not World.MAPS[w[0]]["warps"].has(w[1]), "warp does not land on another warp %s" % w[0])
		for n in meta["npcs"]:
			t.check(CharIds.IDS.has(n["char"]), "npc art " + n["char"])
			t.check(World.in_bounds(id, n["pos"]), "npc in bounds " + n["id"])
			var ch := World.char_at(id, n["pos"], {})
			t.check(World.walkable_char(ch) or ch == "Y", "npc stands on floor " + n["id"])
			var k: String = n["talk"]
			t.check(Text.TALK.has(k) or k in ["king", "inn", "smith", "grocer", "priest", "warden"], "npc has lines " + n["id"])
		for c in meta["chests"]:
			t.check(World.walkable_char(World.char_at(id, c["pos"], {})), "chest on floor " + c["id"])
			if c.has("item"):
				t.check(Data.ITEMS.has(c["item"]), "chest item exists " + c["id"])
		for p in meta["signs"].keys():
			t.check(Text.TALK.has(meta["signs"][p]), "sign text")
	# Emberhold: every service reachable from the throne-room start, and the gate exit too
	var town := _reach("emberhold", Vector2i(12, 2), {})
	for spot in [Vector2i(3, 16), Vector2i(19, 16), Vector2i(4, 21), Vector2i(19, 22), Vector2i(12, 29)]:
		t.check(town.has(spot), "town spot reachable %s" % spot)
	for n in World.MAPS["emberhold"]["npcs"]:
		var p: Vector2i = n["pos"]
		var ok := _adjacent(town, p)
		for d in DIRS:
			if World.char_at("emberhold", p + d, {}) == "c" and town.has(p + d * 2):
				ok = true
		t.check(ok, "can talk to " + n["id"])
	for c in World.MAPS["emberhold"]["chests"]:
		t.check(_adjacent(town, c["pos"]), "castle chest reachable " + c["id"])
	# Greenvale: castle to barrow; the east bank only after the shard
	var ow := _reach("greenvale", Vector2i(17, 8), {})
	t.check(ow.has(Vector2i(6, 26)), "barrow entrance reachable from the castle")
	t.check(not ow.has(Vector2i(33, 14)), "east bank sealed before the shard")
	var ow2 := _reach("greenvale", Vector2i(17, 8), {"shard_returned": true})
	t.check(ow2.has(Vector2i(33, 14)), "east bank open after the shard")
	t.check(_adjacent(ow2, Vector2i(37, 14)), "east sign readable after the shard")
	# Barrow 1: key reachable without the door; stairs only after; ring only via the odd wall
	var b1 := _reach("barrow1", Vector2i(12, 17), {})
	t.check(_adjacent(b1, Vector2i(6, 2)), "key chest reachable")
	t.check(not b1.has(Vector2i(12, 3)), "stairs down locked away")
	var b1o := _reach("barrow1", Vector2i(12, 17), {"barrow_door": true})
	t.check(b1o.has(Vector2i(12, 3)), "stairs down after unlocking")
	t.check(_adjacent(b1, Vector2i(18, 2)), "ring chest reachable")
	t.eq(MapData.ROWS["barrow1"][7][21], "%", "hidden passage tile")
	var walled := {}
	for p in b1.keys():
		walled[p] = true
	walled.erase(Vector2i(21, 7))
	var cut_seen := {Vector2i(12, 17): true}
	var q := [Vector2i(12, 17)]
	while not q.is_empty():
		var p: Vector2i = q.pop_front()
		for d in DIRS:
			var n: Vector2i = p + d
			if n == Vector2i(21, 7) or cut_seen.has(n) or _blocked("barrow1", n, {}):
				continue
			cut_seen[n] = true
			q.append(n)
	t.check(not _adjacent(cut_seen, Vector2i(18, 2)), "ring chest needs the hidden passage")
	# Barrow 2: stairs to the Warden's hall and every chest
	var b2 := _reach("barrow2", Vector2i(2, 17), {})
	t.check(_adjacent(b2, Vector2i(18, 3)), "warden reachable")
	for c in World.MAPS["barrow2"]["chests"]:
		t.check(_adjacent(b2, c["pos"]), "lower hall chest reachable " + c["id"])
	t.check(World.is_dark("barrow2", {}), "lower hall dark")
	t.check(not World.is_dark("barrow2", {"warden_defeated": true}), "lit after the Warden")
	t.check(not World.is_dark("barrow1", {}), "upper hall lit")
	# no em dashes anywhere the player reads
	for k in Text.TALK.keys():
		t.check(not str(Text.TALK[k]).contains("\u2014"), "no em dash in " + k)
	for k in [Text.KING_INTRO, Text.KING_GIFT, Text.KING_AGAIN, Text.KING_SHARD, Text.KING_AFTER, Text.WARDEN_INTRO,
			Text.WARDEN_WON, Text.SHARD_GET, Text.DEATH, Text.CHURCH_WAKE, Text.SLICE_END]:
		t.check(not str(k).contains("\u2014") and not str(k).contains("\u2013"), "no em or en dash in story text")
