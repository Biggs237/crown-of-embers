extends Control
## First-person battle screen: monster portrait on a painted backdrop, Fight / Spell / Item / Run.

const Combat = preload("res://scripts/logic/combat.gd")
const Data = preload("res://scripts/logic/data.gd")

var ui
var combat
var scene_panel: Panel
var backdrop: TextureRect
var monster: TextureRect
var base_pos := Vector2.ZERO


func setup(ui_node) -> void:
	ui = ui_node
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 1)
	bg.size = Vector2(ui.screen.x, ui.play_h)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var w := 300.0
	var h := 196.0
	scene_panel = ui.window(Rect2((ui.screen.x - w) / 2.0, 90, w, h), self)
	scene_panel.clip_contents = true
	backdrop = TextureRect.new()
	backdrop.position = Vector2(2, 2)
	backdrop.size = Vector2(w - 4, h - 4)
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scene_panel.add_child(backdrop)
	monster = TextureRect.new()
	monster.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	monster.stretch_mode = TextureRect.STRETCH_SCALE
	scene_panel.add_child(monster)
	base_pos = position


func _set_monster(id: String) -> void:
	var tex: Texture2D = load("res://assets/monsters/%s.png" % id)
	monster.texture = tex
	var scale := 3.0 if tex.get_width() <= 48 else 2.6
	var sz := Vector2(tex.get_width(), tex.get_height()) * scale
	monster.size = sz
	monster.position = Vector2((scene_panel.size.x - sz.x) / 2.0, scene_panel.size.y - sz.y - 14)
	monster.modulate = Color(1, 1, 1, 1)
	var bd: String = Data.MONSTERS[id]["backdrop"]
	backdrop.texture = load("res://assets/ui/backdrop_%s.png" % bd)


## Runs a whole battle. Returns "won", "lost", "fled" or "monster_fled".
func run(monster_id: String, state, rng: RandomNumberGenerator) -> String:
	combat = Combat.new(state, monster_id, rng)
	_set_monster(monster_id)
	visible = true
	ui.show_hud(true)
	ui.update_hud(state)
	ui.clear_log()
	await _play(combat.start(), state)
	while combat.outcome == "":
		var events := await _command(state)
		if events.is_empty():
			continue
		await _play(events, state)
	if combat.outcome == "won":
		await _victory(state)
	return combat.outcome


func _command(state) -> Array:
	var opts := ["Fight", "Spell", "Item", "Run"]
	var r: int = await ui.choose(opts, Rect2(116, 6, 238, 52), false, 0, 2)
	match r:
		0:
			return combat.player_fight()
		1:
			var spells: Array = state.spells()
			if spells.is_empty():
				await ui.log_line("You don't know any spells yet.", 0.7)
				return []
			var names := []
			for id in spells:
				names.append("%s %dMP" % [Data.SPELLS[id]["name"], Data.SPELLS[id]["mp"]])
			var s: int = await ui.choose(names, Rect2(116, 62, 238, 20 + 16 * names.size()))
			if s < 0:
				return []
			if not combat.can_cast(spells[s]):
				await ui.log_line("Not enough MP.", 0.7)
				return []
			return combat.player_spell(spells[s])
		2:
			var usable := []
			for e in state.inventory:
				if Data.ITEMS[e["id"]]["type"] == "use" and (Data.ITEMS[e["id"]].has("heal") or Data.ITEMS[e["id"]].has("cure")):
					usable.append(e["id"])
			if usable.is_empty():
				await ui.log_line("You have nothing to use in battle.", 0.7)
				return []
			var names := []
			for id in usable:
				names.append("%s x%d" % [Data.ITEMS[id]["name"], state.count(id)])
			var s: int = await ui.choose(names, Rect2(116, 62, 238, 20 + 16 * names.size()))
			if s < 0:
				return []
			return combat.player_item(usable[s])
		3:
			return combat.player_run()
	return []


func _play(events: Array, state) -> void:
	for e in events:
		Game.sfx(e.get("sfx", ""))
		match e.get("fx", ""):
			"blink":
				_blink()
			"shake":
				_shake(4.0)
			"bigshake":
				_shake(9.0)
			"flash":
				ui.flash()
			"vanish":
				var tw := create_tween()
				tw.tween_property(monster, "modulate:a", 0.0, 0.5)
		await ui.log_line(e["text"], 0.55)
		ui.update_hud(state)


func _blink() -> void:
	for i in 3:
		monster.visible = false
		await get_tree().create_timer(0.05).timeout
		monster.visible = true
		await get_tree().create_timer(0.05).timeout


func _shake(amount: float) -> void:
	for i in 6:
		position = base_pos + Vector2(randf_range(-amount, amount), randf_range(-amount * 0.5, amount * 0.5))
		await get_tree().create_timer(0.03).timeout
	position = base_pos


func _victory(state) -> void:
	var xp: int = combat.reward_xp
	var gold: int = combat.reward_gold
	var ups: Array = combat.grant_rewards()
	ui.update_hud(state)
	if combat.is_boss():
		Game.play_jingle("victory")
	else:
		Game.play_jingle("victory")
	await ui.log_line("You gain %d EXP and %d gold." % [xp, gold], 0.0, true)
	for g in ups:
		Game.play_jingle("levelup")
		ui.clear_log()
		await ui.log_line("Your level rose to %d!" % g["level"], 0.4)
		var parts := []
		if g["max_hp"] > 0: parts.append("HP +%d" % g["max_hp"])
		if g["max_mp"] > 0: parts.append("MP +%d" % g["max_mp"])
		if g["str"] > 0: parts.append("STR +%d" % g["str"])
		if g["def"] > 0: parts.append("DEF +%d" % g["def"])
		if g["agi"] > 0: parts.append("AGI +%d" % g["agi"])
		if g["luck"] > 0: parts.append("LUCK +%d" % g["luck"])
		await ui.log_line("  ".join(parts), 0.4, g["spells"].is_empty())
		for sp in g["spells"]:
			Game.sfx("spell")
			await ui.log_line("You learned %s!" % Data.SPELLS[sp]["name"], 0.0, true)
		ui.update_hud(state)
