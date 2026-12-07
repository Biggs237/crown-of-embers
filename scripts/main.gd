extends Node
## Root of the game: title screen, field, events, shops, battles. Owns input routing.

const World = preload("res://scripts/logic/world.gd")
const Data = preload("res://scripts/logic/data.gd")
const Shop = preload("res://scripts/logic/shop.gd")
const Encounters = preload("res://scripts/logic/encounters.gd")
const Text = preload("res://scripts/logic/text.gd")
const FieldScript = preload("res://scripts/field.gd")
const UIScript = preload("res://scripts/ui/ui.gd")
const ControlsScript = preload("res://scripts/ui/controls.gd")
const BattleScript = preload("res://scripts/battle.gd")
const DARK_SHADER = preload("res://scripts/dark.gdshader")

const CONTROLS_H := 220.0
const DIRS := {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}

var field
var ui
var controls
var battle
var dark_layer: CanvasLayer
var dark_rect: ColorRect
var title_root: Control
var enc := Encounters.new()
var mode := "boot"  # boot, title, field
var events_running := 0
var screen := Vector2(360, 640)
var play_h := 420.0
var _repeat := {}
var _idle := 0.0
var _bump_cd := 0.0
var scripted := false  # true while the screenshot tool drives the game


func _ready() -> void:
	field = FieldScript.new()
	add_child(field)
	dark_layer = CanvasLayer.new()
	dark_layer.layer = 3
	add_child(dark_layer)
	dark_rect = ColorRect.new()
	dark_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = DARK_SHADER
	dark_rect.material = mat
	dark_rect.visible = false
	dark_layer.add_child(dark_rect)
	ui = UIScript.new()
	add_child(ui)
	battle = BattleScript.new()
	controls = ControlsScript.new()
	add_child(controls)
	field.stepped.connect(_on_stepped)
	field.bumped.connect(_on_bumped)
	get_viewport().size_changed.connect(_layout)
	_layout()
	battle.setup(ui)
	battle.visible = false
	ui.root.add_child(battle)
	ui.root.move_child(battle, 0)
	field.visible = false
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--shots="):
			scripted = true
			var tool = load("res://tools/smoke.gd" if a == "--shots=smoke" else "res://tools/shots.gd").new()
			add_child(tool)
			tool.run(self, a.substr(8))
			return
	title_screen()


func _layout() -> void:
	screen = get_viewport().get_visible_rect().size
	play_h = screen.y - CONTROLS_H
	ui.layout(screen, play_h)
	controls.layout(screen, play_h)
	field.set_view_offset((screen.y / 2.0 - play_h / 2.0) / 2.0)
	dark_rect.size = Vector2(screen.x, play_h)
	(dark_rect.material as ShaderMaterial).set_shader_parameter("rect_size", dark_rect.size)


func st():
	return Game.state


func fmt(t: String) -> String:
	return t.replace("{name}", st().hero_name)


# ---------------- input ----------------
func _pressed_actions(delta: float) -> Array:
	var out := []
	if Input.is_action_just_pressed("btn_a"):
		out.append("a")
	if Input.is_action_just_pressed("btn_b"):
		out.append("b")
	for d in DIRS.keys():
		var act: String = "move_" + d
		if Input.is_action_just_pressed(act):
			out.append(d)
			_repeat[d] = -0.28
		elif Input.is_action_pressed(act):
			_repeat[d] = float(_repeat.get(d, 0.0)) + delta
			if _repeat[d] > 0.09:
				_repeat[d] = 0.0
				out.append(d)
	return out


func held_dir() -> Vector2i:
	for d in DIRS.keys():
		if Input.is_action_pressed("move_" + d):
			return DIRS[d]
	return Vector2i.ZERO


func _process(delta: float) -> void:
	if mode == "field":
		st().playtime += delta
	_bump_cd -= delta
	_update_dark()
	if scripted:
		return
	var acts := _pressed_actions(delta)
	if ui.is_busy():
		for a in acts:
			ui.handle(a)
		return
	if mode != "field" or events_running > 0 or field.moving:
		return
	if acts.has("a"):
		interact()
		return
	if acts.has("b"):
		field_menu()
		return
	var d := held_dir()
	if d != Vector2i.ZERO:
		_idle = 0.0
		ui.show_hud(false)
		field.try_move(d)
	else:
		_idle += delta
		if _idle > 0.35:
			ui.update_hud(st())
			ui.show_hud(true)


func _begin() -> void:
	events_running += 1


func _end() -> void:
	events_running = maxi(0, events_running - 1)


# ---------------- title ----------------
func title_screen() -> void:
	mode = "title"
	field.visible = false
	dark_rect.visible = false
	ui.show_hud(false)
	ui.close_box()
	Game.play_music("ending")
	if title_root:
		title_root.queue_free()
	title_root = Control.new()
	title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.root.add_child(title_root)
	ui.root.move_child(title_root, 0)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.08)
	bg.size = Vector2(screen.x, play_h)
	title_root.add_child(bg)
	var icon := TextureRect.new()
	icon.texture = preload("res://assets/ui/icon_432.png")
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.size = Vector2(96, 96)
	icon.position = Vector2(screen.x / 2 - 48, 40)
	title_root.add_child(icon)
	var t = ui.label("CROWN OF EMBERS", Vector2(0, 154), title_root, ui.GOLD)
	t.add_theme_font_size_override("font_size", 16)
	t.size = Vector2(screen.x, 20)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub = ui.label("The first shard", Vector2(0, 182), title_root, Color(0.75, 0.75, 0.9))
	sub.size = Vector2(screen.x, 12)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var v = ui.label("v%s  vertical slice" % ProjectSettings.get_setting("application/config/version"), Vector2(0, play_h - 18), title_root, Color(0.45, 0.45, 0.6))
	v.size = Vector2(screen.x, 12)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_menu()


func _any_save() -> bool:
	for i in range(1, 4):
		if Game.saves.exists(i):
			return true
	return false


func _title_menu() -> void:
	while true:
		var opts := ["New Game", "Options"]
		if _any_save():
			opts.push_front("Continue")
		var r: int = await ui.choose(opts, Rect2(screen.x / 2 - 70, 220, 140, 20 + 16 * opts.size()), false)
		var pick: String = opts[r]
		if pick == "Continue":
			var slot := await _slot_menu(false)
			if slot > 0:
				var s = Game.saves.load_slot(slot)
				if s != null:
					Game.state = s
					await _start_from_state(false)
					return
		elif pick == "New Game":
			var slot := await _slot_menu(true)
			if slot > 0:
				if Game.saves.exists(slot):
					var ok: bool = await ui.yes_no("Slot %d already holds a journey. Overwrite it?" % slot)
					ui.close_box()
					if not ok:
						continue
				var name := await _name_entry()
				Game.new_game(name, slot)
				await _start_from_state(true)
				return
		elif pick == "Options":
			await options_menu()


func _slot_menu(for_new: bool) -> int:
	var opts := []
	var valid := []
	for i in range(1, 4):
		if for_new or Game.saves.exists(i):
			opts.append(Game.saves.summary(i))
			valid.append(i)
	var r: int = await ui.choose(opts, Rect2(20, 220, screen.x - 40, 40 + 16 * opts.size()), true, 0, 1, "Choose a journal")
	return -1 if r < 0 else valid[r]


func _name_entry() -> String:
	var name := "Rowan"
	var letters := []
	for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
		letters.append(c)
	for c in "abcdefghijklmnopqrstuvwxyz":
		letters.append(c)
	letters.append_array(["-", "'", "DEL", "END"])
	var idx := letters.size() - 1
	while true:
		var r: int = await ui.choose(letters, Rect2(8, 180, screen.x - 16, 150), true, idx, 8, "Your name: %s_" % name)
		if r < 0:
			name = name.substr(0, maxi(0, name.length() - 1))
			continue
		idx = r
		var c: String = letters[r]
		if c == "END":
			if name.strip_edges() != "":
				return name.strip_edges()
		elif c == "DEL":
			name = name.substr(0, maxi(0, name.length() - 1))
		elif name.length() < 8:
			name += c
	return name


func _start_from_state(new_game: bool) -> void:
	await ui.fade_out()
	if title_root:
		title_root.queue_free()
		title_root = null
	mode = "field"
	field.visible = true
	enter_map(st().map_id, st().pos, st().facing)
	await ui.fade_in()
	if new_game:
		await opening()


# ---------------- maps ----------------
func enter_map(id: String, pos: Vector2i, face: Vector2i) -> void:
	st().map_id = id
	st().pos = pos
	st().facing = face
	field.load_map(id, pos, face, st().flags)
	enc.reset()
	Game.play_music(World.meta(id)["music"])
	_update_dark()


func change_map(id: String, pos: Vector2i, face: Vector2i, sfx := "door") -> void:
	_begin()
	Game.sfx(sfx)
	await ui.fade_out(0.2)
	enter_map(id, pos, face)
	await ui.fade_in(0.2)
	_end()


func _update_dark() -> void:
	if mode != "field" or field.map_id == "" or battle.visible:
		dark_rect.visible = false
		return
	var dark := World.is_dark(field.map_id, st().flags)
	dark_rect.visible = dark
	if dark:
		var m := dark_rect.material as ShaderMaterial
		m.set_shader_parameter("hero_px", field.hero.get_global_transform_with_canvas().origin)
		m.set_shader_parameter("radius", 3.0 if st().torch_steps > 0 else 1.0)


# ---------------- stepping ----------------
func _on_stepped(pos: Vector2i) -> void:
	_begin()
	var s = st()
	s.pos = pos
	s.facing = field.facing
	s.steps += 1
	var meta: Dictionary = World.meta(field.map_id)
	if not World.in_bounds(field.map_id, pos) and meta.has("exit_bottom"):
		var ex: Array = meta["exit_bottom"]
		await change_map(ex[0], ex[1], ex[2], "")
		_end()
		return
	if s.poisoned and s.steps % 4 == 0 and s.hp > 1:
		s.hp -= 1
		Game.sfx("poison")
		ui.flash()
	if World.is_dark(field.map_id, s.flags) and s.torch_steps > 0:
		s.torch_steps -= 1
		if s.torch_steps == 0:
			await ui.say("Your torch sputters out.")
			ui.close_box()
	if meta["warps"].has(pos):
		var w: Array = meta["warps"][pos]
		var stairs = World.meta(w[0])["kind"] == "dungeon" or meta["kind"] == "dungeon"
		await change_map(w[0], w[1], w[2], "stairs" if stairs else "door")
		_end()
		return
	if meta.has("boss_zone") and not s.flags.get("warden_defeated", false) and (meta["boss_zone"] as Rect2i).has_point(pos):
		await boss_fight()
		_end()
		return
	var ch := World.char_at(field.map_id, pos, s.flags)
	var terrain := Encounters.terrain_for(ch, meta["kind"])
	if enc.step(terrain, Game.rng):
		var zone: String
		if meta["kind"] == "overworld":
			zone = Encounters.overworld_zone(pos, World.CASTLE_POS, terrain)
		else:
			zone = meta.get("zone", "lowlands_0")
		await start_battle(Encounters.pick(zone, Game.rng))
	_end()


func _on_bumped(pos: Vector2i) -> void:
	var ch := World.char_at(field.map_id, pos, st().flags)
	if ch == "L":
		_begin()
		await try_unlock(pos)
		_end()
		return
	if ch == "X":
		_begin()
		await ui.say("The bridge has turned to solid stone, rails and all. It will not let you pass.")
		ui.close_box()
		_end()
		return
	if _bump_cd <= 0.0:
		Game.sfx("bump")
		_bump_cd = 0.3


func try_unlock(pos: Vector2i) -> void:
	var lk: Dictionary = World.meta(field.map_id).get("locked", {})
	if st().count("barrow_key") > 0:
		Game.sfx("door")
		st().flags[lk[pos]] = true
		field.refresh()
		await ui.say("You turn the Barrow Key. The iron door grinds open.")
	else:
		await ui.say("An iron door, locked tight. There must be a key somewhere in the barrow.")
	ui.close_box()


# ---------------- interacting ----------------
func interact() -> void:
	_begin()
	ui.show_hud(false)
	var cell: Vector2i = field.facing_cell()
	var ch := World.char_at(field.map_id, cell, st().flags)
	var npc = field.npc_at(cell)
	if npc == null and ch == "c":
		npc = field.npc_at(cell + field.facing)
	var meta: Dictionary = World.meta(field.map_id)
	if npc != null:
		await talk(npc)
	elif World.in_bounds(field.map_id, cell) and World.chest_at(field.map_id, cell) != null:
		await open_chest(World.chest_at(field.map_id, cell))
	elif meta["signs"].has(cell):
		await ui.say(Text.TALK[meta["signs"][cell]])
	elif ch == "L":
		await try_unlock(cell)
	else:
		await ui.say("No one is there.")
	ui.close_box()
	_end()


func open_chest(c: Dictionary) -> void:
	var key := "chest_" + str(c["id"])
	if st().flags.get(key, false):
		await ui.say("The chest is empty.")
		return
	if c.has("item") and not st().can_add(c["item"]):
		await ui.say("Your pack is too full to carry what is inside.")
		return
	st().flags[key] = true
	field.refresh()
	Game.play_jingle("item")
	if c.has("gold"):
		st().gold += int(c["gold"])
		await ui.say("You open the chest and find %d gold." % c["gold"])
	else:
		st().add_item(c["item"])
		await ui.say("You open the chest and find the %s!" % Data.ITEMS[c["item"]]["name"])


func talk(npc: Dictionary) -> void:
	var key: String = npc["talk"]
	match key:
		"king":
			await king()
		"inn":
			await inn()
		"smith":
			await shop("smith")
		"grocer":
			await shop("grocer")
		"priest":
			await church()
		"warden":
			await boss_fight()
		_:
			await ui.say(fmt(Text.TALK[key]))


func opening() -> void:
	_begin()
	await ui.say(fmt(Text.KING_INTRO))
	st().gold += Data.KING_GIFT_GOLD
	st().add_item("herb", 2)
	st().add_item("torch", 1)
	st().flags["intro_done"] = true
	Game.play_jingle("item")
	await ui.say(fmt(Text.KING_GIFT))
	await ui.say("The smith and the grocer are in the town below. The Sisters of the chapel will record your journey.|Speak with me whenever you need counsel.")
	ui.close_box()
	_end()


func king() -> void:
	var s = st()
	if s.count("crown_shard") > 0 and not s.flags.get("shard_returned", false):
		await ui.say(fmt(Text.KING_SHARD))
		s.flags["shard_returned"] = true
		s.remove_item("crown_shard")
		s.flags["shards"] = 1
		Game.play_music("ending")
		await slice_end_card()
		Game.play_music("town")
	elif s.flags.get("shard_returned", false):
		await ui.say(fmt(Text.KING_AFTER))
	else:
		await ui.say(fmt(Text.KING_AGAIN).replace("{xp}", str(s.xp_to_next())))


func slice_end_card() -> void:
	var s = st()
	var mins := int(s.playtime / 60.0)
	var txt := Text.SLICE_END.replace("{time}", "%d:%02d" % [mins / 60, mins % 60]).replace("{level}", str(s.level)).replace("{battles}", str(s.battles))
	var card = ui.window(Rect2(16, 40, screen.x - 32, play_h - 80))
	var pages := txt.split("|")
	var head = ui.label(pages[0], Vector2(0, 18), card, ui.GOLD)
	head.size = Vector2(card.size.x, 12)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var body = ui.label("\n\n".join(pages.slice(1)), Vector2(14, 48), card)
	body.size = Vector2(card.size.x - 28, card.size.y - 60)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui.busy_count += 1
	ui._waiting = true
	await ui._advance
	ui.busy_count -= 1
	card.queue_free()


func inn() -> void:
	var s = st()
	var ok: bool = await ui.yes_no("Welcome to the Ember Hearth Inn. A bed for the night is %d gold. Will you stay?" % Data.INN_PRICE)
	if not ok:
		await ui.say("Safe travels, then.")
		return
	if not s.rest(Data.INN_PRICE):
		await ui.say("You don't have enough gold, I'm afraid.")
		return
	ui.close_box()
	await ui.fade_out(0.5)
	await Game.play_jingle("inn")
	Game.saves.save(s, s.slot)
	await ui.fade_in(0.5)
	ui.update_hud(s)
	await ui.say("Good morning! You look well rested.|(Your journey was saved to slot %d.)" % s.slot)


func church() -> void:
	var s = st()
	await ui.say(fmt("Welcome to the Chapel of the First Flame, {name}."))
	s.church = {"map": field.map_id, "pos": field.hero_pos}
	Game.play_jingle("save")
	Game.saves.save(s, s.slot)
	await ui.say("I have written your journey into the Book of Embers.|(Saved to slot %d.)" % s.slot)
	if s.poisoned:
		s.poisoned = false
		Game.sfx("heal")
		await ui.say("You have poison in you. There. It is drawn out.")
	await ui.say("May the embers light your way.")


func shop(kind: String) -> void:
	var s = st()
	var greet := "Welcome to the Emberhold forge. Steel, leather, and good honest iron. What will it be?" if kind == "smith" else "Herbs, roots, and torches! Everything a traveler needs. What can I get you?"
	ui.update_hud(s)
	ui.show_hud(true)
	while true:
		await ui.show_text(greet)
		var r: int = await ui.choose(["Buy", "Sell", "Leave"], Rect2(262, play_h - 196, 92, 70))
		if r == 0:
			await _shop_buy(kind)
		elif r == 1:
			await _shop_sell()
		else:
			break
		greet = "Anything else?"
	ui.show_hud(false)
	await ui.say("Come back anytime.")


func _shop_buy(kind: String) -> void:
	var s = st()
	var items: Array = Data.SHOPS[kind]
	var names := []
	for id in items:
		names.append("%-15s%4d" % [Data.ITEMS[id]["name"], Shop.price(id)])
	var idx := 0
	while true:
		await ui.show_text("What would you like? You have %d gold." % s.gold)
		var r: int = await ui.choose(names, Rect2(6, 88, 348, 24 + 16 * names.size()), true, idx)
		if r < 0:
			return
		idx = r
		var id: String = items[r]
		var it: Dictionary = Data.ITEMS[id]
		var extra := ""
		if Shop.is_gear(id):
			var key := "ATK" if it["type"] == "weapon" else "DEF"
			var d := Shop.delta(s, id)
			extra = " (%s %s%d)" % [key, "+" if d >= 0 else "", d]
		var yes: bool = await ui.yes_no("The %s? That's %d gold.%s Buy it?" % [it["name"], Shop.price(id), extra])
		if not yes:
			continue
		var res := Shop.buy(s, id)
		if not res["ok"]:
			await ui.say(res["msg"])
			continue
		Game.sfx("coin")
		ui.update_hud(s)
		if Shop.is_gear(id):
			var eq: bool = await ui.yes_no("Thank you! Shall I help you put it on now?")
			if eq:
				var old: String = s.equipment[it["type"]]
				Shop.equip(s, id)
				if old != "" and Shop.can_sell(old):
					var sell: bool = await ui.yes_no("I'll buy your old %s for %d gold. Deal?" % [Data.ITEMS[old]["name"], Shop.sell_price(old)])
					if sell:
						Shop.sell(s, old)
						Game.sfx("coin")
				ui.update_hud(s)
		else:
			await ui.say("Thank you kindly!")


func _shop_sell() -> void:
	var s = st()
	while true:
		var ids := []
		var names := []
		for e in s.inventory:
			if Shop.can_sell(e["id"]):
				ids.append(e["id"])
				names.append("%-12s x%d %4d" % [Data.ITEMS[e["id"]]["name"], e["qty"], Shop.sell_price(e["id"])])
		if ids.is_empty():
			await ui.say("You have nothing I can buy.")
			return
		await ui.show_text("What will you sell?")
		var r: int = await ui.choose(names, Rect2(6, 88, 348, 24 + 16 * names.size()))
		if r < 0:
			return
		var id: String = ids[r]
		var yes: bool = await ui.yes_no("I can give you %d gold for the %s. Sell it?" % [Shop.sell_price(id), Data.ITEMS[id]["name"]])
		if yes:
			Shop.sell(s, id)
			Game.sfx("coin")
			ui.update_hud(s)


# ---------------- field menu ----------------
func field_menu() -> void:
	_begin()
	ui.update_hud(st())
	ui.show_hud(true)
	while true:
		var r: int = await ui.choose(["Status", "Spell", "Item", "Equip", "Options", "Title"], Rect2(232, 6, 122, 116))
		if r < 0:
			break
		match r:
			0:
				await status_screen()
			1:
				await field_spell()
			2:
				await field_items()
			3:
				await equip_menu()
			4:
				await options_menu()
			5:
				var q: bool = await ui.yes_no("Return to the title screen? Anything since your last save will be lost.")
				ui.close_box()
				if q:
					_end()
					await ui.fade_out()
					title_screen()
					await ui.fade_in()
					return
		ui.close_box()
		ui.update_hud(st())
		if mode != "field":
			break
	ui.close_box()
	_end()


func status_screen() -> void:
	var s = st()
	var sx: Dictionary = s.stats()
	var eq := []
	for slot in Data.SLOTS:
		var id: String = s.equipment[slot]
		eq.append("%-9s %s" % [slot.capitalize(), Data.ITEMS[id]["name"] if id != "" else "-"])
	var mins := int(s.playtime / 60.0)
	var txt := "%s   LV %d\n\nHP   %d / %d\nMP   %d / %d\nEXP  %d   Next %d\nGold %d\n\nSTR  %d    ATK  %d\nDEF  %d    AGI  %d\nLUCK %d\n\n%s\n\nStatus  %s\nTime    %d:%02d" % [
		s.hero_name, s.level, s.hp, sx["max_hp"], s.mp, sx["max_mp"], s.xp, s.xp_to_next(), s.gold,
		sx["str"], sx["atk"], sx["def"], sx["agi"], sx["luck"], "\n".join(eq), "Poisoned" if s.poisoned else "Fine", mins / 60, mins % 60]
	var p = ui.window(Rect2(6, 6, 348, play_h - 12))
	var l = ui.label(txt, Vector2(14, 14), p)
	ui.busy_count += 1
	ui._waiting = true
	await ui._advance
	ui.busy_count -= 1
	p.queue_free()


func field_spell() -> void:
	var s = st()
	var spells: Array = s.spells()
	if spells.is_empty():
		await ui.say("You don't know any spells yet. Heal comes with experience.")
		return
	var names := []
	for id in spells:
		names.append("%s %dMP" % [Data.SPELLS[id]["name"], Data.SPELLS[id]["mp"]])
	var r: int = await ui.choose(names, Rect2(232, 126, 122, 24 + 16 * names.size()))
	if r < 0:
		return
	var sp: Dictionary = Data.SPELLS[spells[r]]
	if not sp["field"]:
		await ui.say("That spell is only for battle.")
		return
	if s.mp < int(sp["mp"]):
		await ui.say("Not enough MP.")
		return
	s.mp -= int(sp["mp"])
	var before: int = s.hp
	s.hp = mini(s.max_hp(), s.hp + Game.rng.randi_range(int(sp["heal"][0]), int(sp["heal"][1])))
	Game.sfx("heal")
	ui.update_hud(s)
	await ui.say("%s casts Heal and recovers %d HP." % [s.hero_name, s.hp - before])


func field_items() -> void:
	var s = st()
	if s.inventory.is_empty():
		await ui.say("Your pack is empty.")
		return
	var names := []
	for e in s.inventory:
		names.append("%s x%d" % [Data.ITEMS[e["id"]]["name"], e["qty"]])
	var r: int = await ui.choose(names, Rect2(6, 88, 348, 24 + 16 * names.size()))
	if r < 0:
		return
	await use_item_field(s.inventory[r]["id"])


func use_item_field(id: String) -> void:
	var s = st()
	var it: Dictionary = Data.ITEMS[id]
	var kind = World.meta(field.map_id)["kind"]
	if Shop.is_gear(id):
		var yes: bool = await ui.yes_no("Equip the %s?" % it["name"])
		if yes:
			await ui.say(Shop.equip(s, id)["msg"])
		return
	if it["type"] == "key":
		await ui.say(it["desc"])
		return
	if it.has("heal"):
		s.remove_item(id)
		var before: int = s.hp
		s.hp = mini(s.max_hp(), s.hp + Game.rng.randi_range(int(it["heal"][0]), int(it["heal"][1])))
		Game.sfx("heal")
		await ui.say("You eat the Herb and recover %d HP." % (s.hp - before))
	elif it.get("cure", "") == "poison":
		s.remove_item(id)
		s.poisoned = false
		Game.sfx("heal")
		await ui.say("You chew the bitter root. The poison fades.")
	elif it.has("light"):
		if not World.is_dark(field.map_id, s.flags):
			await ui.say("It's bright enough here. Better save the torch.")
			return
		s.remove_item(id)
		s.torch_steps = int(it["light"])
		Game.sfx("fire")
		await ui.say("You light a torch. The walls leap out of the dark.")
	elif it.get("warp", false):
		if kind == "dungeon":
			await ui.say("The plume trembles, but the barrow roof holds it down.")
			return
		if kind == "town":
			await ui.say("You are already in Emberhold.")
			return
		s.remove_item(id)
		ui.close_box()
		Game.sfx("run")
		await change_map("emberhold", Vector2i(12, 29), Vector2i(0, -1), "")
		await ui.say("A warm wind carries you home to Emberhold.")
	ui.update_hud(s)


func equip_menu() -> void:
	var s = st()
	while true:
		var names := []
		for slot in Data.SLOTS:
			var id: String = s.equipment[slot]
			names.append("%-9s %s" % [slot.capitalize(), Data.ITEMS[id]["name"] if id != "" else "-"])
		var sx: Dictionary = s.stats()
		var r: int = await ui.choose(names, Rect2(6, 88, 348, 104), true, 0, 1, "ATK %d  DEF %d  AGI %d  LUCK %d" % [sx["atk"], sx["def"], sx["agi"], sx["luck"]])
		if r < 0:
			return
		var slot: String = Data.SLOTS[r]
		var ids := []
		var opts := []
		for e in s.inventory:
			if Data.ITEMS[e["id"]]["type"] == slot:
				ids.append(e["id"])
				opts.append(Data.ITEMS[e["id"]]["name"])
		if s.equipment[slot] != "":
			ids.append("")
			opts.append("(take off)")
		if ids.is_empty():
			await ui.say("You have nothing to wear there.")
			ui.close_box()
			continue
		var c: int = await ui.choose(opts, Rect2(60, 200, 240, 24 + 16 * opts.size()))
		if c < 0:
			continue
		var res: Dictionary = Shop.unequip(s, slot) if ids[c] == "" else Shop.equip(s, ids[c])
		Game.sfx("confirm" if res["ok"] else "cancel")


func options_menu() -> void:
	while true:
		var opts := [
			"Text speed  %s" % Game.settings["text_speed"],
			"Music       %d" % Game.settings["music"],
			"Sound       %d" % Game.settings["sfx"],
			"Credits",
			"Back",
		]
		var r: int = await ui.choose(opts, Rect2(20, 120, screen.x - 40, 104), true, 0, 1, "Options")
		if r < 0 or r == 4:
			Game.save_settings()
			return
		match r:
			0:
				var keys := Game.TEXT_SPEEDS.keys()
				Game.settings["text_speed"] = keys[(keys.find(Game.settings["text_speed"]) + 1) % keys.size()]
			1:
				Game.settings["music"] = (int(Game.settings["music"]) + 1) % 11
			2:
				Game.settings["sfx"] = (int(Game.settings["sfx"]) + 1) % 11
			3:
				await ui.say("Crown of Embers. Design, code, pixel art, and chiptune score made for this game.|Tiles and characters: Kenney Tiny Town and Tiny Dungeon (CC0), recolored.|Font: Press Start 2P by codeman38 (SIL Open Font License).")
				ui.close_box()
		Game.save_settings()


# ---------------- battles ----------------
func start_battle(monster_id: String) -> void:
	_begin()
	var s = st()
	ui.show_hud(false)
	var prev_music := Game.current_music()
	Game.sfx("encounter")
	await ui.flash(2)
	battle.visible = true
	dark_rect.visible = false
	Game.play_music("boss" if Data.MONSTERS[monster_id].get("boss", false) else "battle")
	var outcome: String = await battle.run(monster_id, s, Game.rng)
	if outcome == "lost":
		await on_death()
		battle.visible = false
		_end()
		return
	battle.visible = false
	ui.close_box()
	ui.show_hud(false)
	enc.reset()
	Game.play_music(prev_music if prev_music != "" else World.meta(field.map_id)["music"])
	_end()


func on_death() -> void:
	var s = st()
	ui.close_box()
	Game.stop_music()
	await Game.play_jingle("death")
	await ui.fade_out(0.8)
	battle.visible = false
	ui.close_box()
	ui.show_hud(false)
	var lost: int = s.apply_death()
	enter_map(s.map_id, s.pos, Vector2i(0, 1))
	await ui.fade_in(0.8)
	await ui.say(fmt(Text.CHURCH_WAKE).replace("{lost}", str(lost)))
	ui.close_box()


func boss_fight() -> void:
	_begin()
	var s = st()
	await ui.say(fmt(Text.WARDEN_INTRO))
	ui.close_box()
	await start_battle("barrow_warden")
	if s.flags.get("warden_defeated", false) or battle.combat.outcome != "won":
		if battle.combat.outcome != "won":
			_end()
			return
	s.flags["warden_defeated"] = true
	field.refresh()
	await ui.say(fmt(Text.WARDEN_WON))
	s.add_item("crown_shard")
	Game.play_jingle("item")
	await ui.say(fmt(Text.SHARD_GET))
	ui.close_box()
	_end()
