extends Node2D
## The walking view: draws the current map, NPCs, chests and the hero, and moves on a tile grid.

signal stepped(pos: Vector2i)
signal bumped(pos: Vector2i)

const World = preload("res://scripts/logic/world.gd")
const TileIds = preload("res://scripts/logic/tile_ids.gd")
const CharIds = preload("res://scripts/logic/char_ids.gd")

const TILE := 16
const STEP_TIME := 0.17
const MARGIN := 10

var tiles_tex: Texture2D = preload("res://assets/tiles/tiles.png")
var chars_tex: Texture2D = preload("res://assets/tiles/chars.png")

var map_id := ""
var map_size := Vector2i.ZERO
var flags: Dictionary = {}
var hero: Sprite2D
var camera: Camera2D
var npc_nodes := {}  # id -> {"node": Sprite2D, "pos": Vector2i, "data": Dictionary, "home": Vector2i}
var hero_pos := Vector2i.ZERO
var facing := Vector2i(0, -1)
var moving := false
var _wander_t := 0.0
var opened_chests: Dictionary = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hero = _make_char_sprite("hero")
	hero.z_index = 2
	add_child(hero)
	camera = Camera2D.new()
	camera.zoom = Vector2(2, 2)
	camera.position_smoothing_enabled = false
	hero.add_child(camera)
	camera.make_current()


func _make_char_sprite(char_name: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = chars_tex
	s.region_enabled = true
	var i: int = CharIds.IDS[char_name]
	s.region_rect = Rect2(i * TILE, 0, TILE, TILE)
	s.centered = false
	return s


func set_view_offset(y: float) -> void:
	camera.offset = Vector2(TILE / 2.0, TILE / 2.0 + y)


func load_map(id: String, pos: Vector2i, face: Vector2i, game_flags: Dictionary) -> void:
	map_id = id
	flags = game_flags
	map_size = World.size(id)
	hero_pos = pos
	facing = face
	hero.position = Vector2(pos * TILE)
	for n in npc_nodes.values():
		n["node"].queue_free()
	npc_nodes.clear()
	for d in World.active_npcs(id, flags):
		var s := _make_char_sprite(d["char"])
		s.position = Vector2(d["pos"] * TILE)
		s.z_index = 1
		add_child(s)
		npc_nodes[d["id"]] = {"node": s, "pos": d["pos"], "data": d, "home": d["pos"]}
	queue_redraw()


func refresh() -> void:
	queue_redraw()
	# drop NPCs whose story flag removed them (e.g. the Warden after the fight)
	var keep := {}
	for d in World.active_npcs(map_id, flags):
		keep[d["id"]] = true
	for id in npc_nodes.keys():
		if not keep.has(id):
			npc_nodes[id]["node"].queue_free()
			npc_nodes.erase(id)


func _tile_rect(name: String) -> Rect2:
	var i: int = TileIds.IDS[name]
	return Rect2((i % TileIds.COLS) * TILE, (i / TileIds.COLS) * TILE, TILE, TILE)


func _draw() -> void:
	if map_id == "":
		return
	for y in range(-MARGIN, map_size.y + MARGIN):
		for x in range(-MARGIN, map_size.x + MARGIN):
			var p := Vector2i(x, y)
			var ch := World.char_at(map_id, p, flags)
			var name := World.tile_name(ch)
			var chest = World.chest_at(map_id, p) if World.in_bounds(map_id, p) else null
			if chest != null:
				var open: bool = flags.get("chest_" + str(chest["id"]), false)
				var town: bool = World.meta(map_id)["kind"] == "town"
				name = ("chest_open" if open else "chest") + ("_t" if town else "")
			draw_texture_rect_region(tiles_tex, Rect2(x * TILE, y * TILE, TILE, TILE), _tile_rect(name))


func npc_at(p: Vector2i):
	for id in npc_nodes.keys():
		if npc_nodes[id]["pos"] == p:
			return npc_nodes[id]["data"]
	return null


func blocked(p: Vector2i) -> bool:
	var ch := World.char_at(map_id, p, flags)
	if not World.walkable_char(ch):
		return true
	if World.in_bounds(map_id, p) and World.chest_at(map_id, p) != null:
		return true
	if npc_at(p) != null:
		return true
	return false


## Try to move one tile. Returns true if a step started.
func try_move(dir: Vector2i) -> bool:
	if moving:
		return false
	facing = dir
	var target := hero_pos + dir
	var leaving := not World.in_bounds(map_id, target) and World.meta(map_id).has("exit_bottom")
	if not leaving and blocked(target):
		bumped.emit(target)
		return false
	moving = true
	hero.flip_h = not hero.flip_h
	var tw := create_tween()
	tw.tween_property(hero, "position", Vector2(target * TILE), STEP_TIME)
	await tw.finished
	hero_pos = target
	moving = false
	stepped.emit(hero_pos)
	return true


func facing_cell() -> Vector2i:
	return hero_pos + facing


func _process(delta: float) -> void:
	_wander_t += delta
	if _wander_t < 1.6:
		return
	_wander_t = 0.0
	for id in npc_nodes.keys():
		var n: Dictionary = npc_nodes[id]
		if not n["data"].get("wander", false) or randf() < 0.4:
			continue
		var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		var d: Vector2i = dirs[randi() % 4]
		var t: Vector2i = n["pos"] + d
		if t == hero_pos or (t - n["home"]).length() > 2.5 or blocked(t):
			continue
		if World.char_at(map_id, t, flags) in ["d"]:
			continue
		n["pos"] = t
		var tw := create_tween()
		tw.tween_property(n["node"], "position", Vector2(t * TILE), 0.3)
