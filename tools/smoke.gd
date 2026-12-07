extends Node
## End-to-end smoke test of the real game scene, headless:
##   godot --headless --path . -- --shots=smoke
## Drives the actual UI by pressing A (always the first choice) and checks results.

const SaveSystem = preload("res://scripts/logic/save_system.gd")
const Progression = preload("res://scripts/logic/progression.gd")

var main
var fails := 0
var checks := 0


func _check(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("SMOKE FAIL ", what)


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _drive(limit := 30.0, key := "a") -> void:
	var t := 0.0
	await _wait(0.05)
	while t < limit:
		if not main.ui.is_busy() and main.events_running == 0:
			await _wait(0.1)
			if not main.ui.is_busy() and main.events_running == 0:
				return
		main.ui.handle(key)
		await _wait(0.03)
		t += 0.03
	print("SMOKE drive timed out")


func _press(seq: Array) -> void:
	for a in seq:
		var g := 0
		while main.ui._typing and g < 200:
			main.ui.handle("a")
			await _wait(0.02)
			g += 1
		await _wait(0.05)
		main.ui.handle(a)
		await _wait(0.08)


func _place(level: int, map: String, pos: Vector2i, face: Vector2i) -> void:
	var s = Game.state
	if level > s.level:
		s.add_xp(Progression.xp_for_level(level) - s.xp)
	s.restore_full()
	main.mode = "field"
	main.field.visible = true
	main.enter_map(map, pos, face)
	await _wait(0.1)


func run(main_node, _arg: String) -> void:
	main = main_node
	var watchdog := get_tree().create_timer(240.0)
	watchdog.timeout.connect(func(): print("SMOKE watchdog timeout"); get_tree().quit(2))
	var dir := OS.get_cache_dir().path_join("coe_smoke")
	DirAccess.make_dir_recursive_absolute(dir)
	Game.saves = SaveSystem.new(dir)
	for i in range(1, 4):
		Game.saves.erase(i)
	Game.settings["text_speed"] = "Fast"
	Game.rng.seed = 99
	await _wait(0.2)
	Game.new_game("Tess", 1)
	main._start_from_state(true)
	await _wait(1.0)
	await _drive()
	var s = Game.state
	_check(s.gold == 80, "king's gift gold (%d)" % s.gold)
	var mb := AudioServer.get_bus_index("Music")
	_check(mb != -1 and is_equal_approx(AudioServer.get_bus_volume_db(mb), -9.0), "music bus at -9 dB")
	_check(Game._music.bus == "Music" and Game._jingle.bus == "Jingle" and Game._sfx[0].bus == "SFX", "players on their buses")
	_check(Game.current_music() == "" or Game._music.volume_db <= Game.Mix.slider_db(int(Game.settings["music"])) + 0.01, "music trim applied")
	_check(s.count("herb") == 2 and s.count("torch") == 1, "king's gift items")
	_check(s.flags.get("intro_done", false), "intro flag")
	main.interact()
	await _drive()
	await _place(1, "emberhold", Vector2i(21, 3), Vector2i(0, -1))
	main.interact()
	await _drive()
	_check(s.gold == 105, "castle chest gold (%d)" % s.gold)
	main.interact()
	await _drive()
	_check(s.gold == 105, "empty chest gives nothing")
	await _place(1, "emberhold", Vector2i(19, 16), Vector2i(0, -1))
	main.interact()
	await _wait(0.4)
	await _press(["a", "a", "a", "a"])
	await _wait(0.3)
	await _press(["b", "down", "down", "a"])
	await _drive()
	_check(s.equipment["weapon"] == "oak_cudgel", "bought and equipped cudgel (%s)" % s.equipment["weapon"])
	_check(s.gold == 95, "cudgel cost 10 (%d)" % s.gold)
	await _place(1, "emberhold", Vector2i(4, 21), Vector2i(0, 1))
	main.interact()
	await _wait(0.4)
	await _press(["a", "a", "a"])
	await _wait(0.3)
	await _press(["a", "b", "down", "down", "a"])
	await _drive()
	_check(s.count("herb") == 3, "bought a herb (%d)" % s.count("herb"))
	await _place(1, "emberhold", Vector2i(3, 16), Vector2i(0, -1))
	s.hp = 3
	main.interact()
	await _drive(20.0)
	_check(s.hp == s.max_hp(), "inn heals")
	_check(Game.saves.exists(1), "inn autosaved slot 1")
	Game.saves.erase(1)
	s.poisoned = true
	await _place(1, "emberhold", Vector2i(19, 22), Vector2i(0, 1))
	main.interact()
	await _drive(20.0)
	_check(Game.saves.exists(1), "church saved slot 1")
	_check(not s.poisoned, "church cures poison")
	var loaded = Game.saves.load_slot(1)
	_check(loaded != null and loaded.hero_name == "Tess" and loaded.gold == s.gold, "saved slot loads back")
	await _place(1, "emberhold", Vector2i(12, 29), Vector2i(0, 1))
	main.field.try_move(Vector2i(0, 1))
	await _wait(1.0)
	await _drive()
	_check(main.field.map_id == "greenvale", "gate leads to Greenvale (%s)" % main.field.map_id)
	await _place(5, "greenvale", Vector2i(17, 10), Vector2i(0, 1))
	var xp0: int = s.xp
	main.start_battle("thornhare")
	await _drive(40.0)
	_check(not main.battle.visible, "battle screen closed")
	_check(s.xp > xp0 or main.battle.combat.outcome in ["monster_fled", "fled"], "won XP")
	await _place(5, "barrow1", Vector2i(12, 7), Vector2i(0, -1))
	main.field.try_move(Vector2i(0, -1))
	await _wait(0.3)
	await _drive()
	_check(not s.flags.get("barrow_door", false), "door stays locked without the key")
	s.add_item("barrow_key")
	main.field.try_move(Vector2i(0, -1))
	await _wait(0.3)
	await _drive()
	_check(s.flags.get("barrow_door", false), "key opens the door")
	await _place(5, "barrow1", Vector2i(12, 4), Vector2i(0, -1))
	main.field.try_move(Vector2i(0, -1))
	await _wait(1.0)
	await _drive()
	_check(main.field.map_id == "barrow2", "stairs to the lower hall")
	_check(main.dark_rect.visible, "lower hall is dark")
	s.torch_steps = 0
	main.use_item_field("torch")
	await _drive()
	_check(s.torch_steps == 160, "torch lit")
	s.gold = 77
	s.hp = 1
	main.start_battle("gravewisp")
	await _drive(60.0)
	_check(main.field.map_id == "emberhold", "woke in Emberhold after dying (%s)" % main.field.map_id)
	_check(s.gold == 38, "half gold lost (%d)" % s.gold)
	_check(s.hp == s.max_hp(), "full HP after waking")
	await _place(12, "barrow2", Vector2i(17, 7), Vector2i(0, -1))
	s.equipment["weapon"] = "bronze_sword"
	s.equipment["armor"] = "chain_vest"
	main.field.try_move(Vector2i(0, -1))
	await _wait(0.5)
	await _drive(120.0)
	_check(s.flags.get("warden_defeated", false), "Warden defeated")
	_check(s.count("crown_shard") == 1, "crown shard found")
	_check(not main.dark_rect.visible, "lower hall lit after the Warden")
	_check(main.field.npc_at(Vector2i(18, 3)) == null, "Warden gone from the map")
	await _place(12, "emberhold", Vector2i(12, 2), Vector2i(0, -1))
	main.interact()
	await _drive(30.0)
	_check(s.flags.get("shard_returned", false), "shard returned")
	_check(s.count("crown_shard") == 0, "shard given to the king")
	await _place(12, "greenvale", Vector2i(28, 14), Vector2i(1, 0))
	main.field.try_move(Vector2i(1, 0))
	await _wait(0.4)
	await _drive()
	_check(main.field.hero_pos == Vector2i(29, 14), "can step onto the woken bridge")
	main.field_menu()
	await _wait(0.2)
	await _press(["a"])
	await _wait(0.2)
	await _press(["a"])
	await _drive(5.0, "b")
	_check(main.events_running == 0, "menus close cleanly")
	print("SMOKE %d checks, %d failed" % [checks, fails])
	get_tree().quit(0 if fails == 0 else 1)
