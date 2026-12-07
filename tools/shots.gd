extends Node
## Screenshot driver. Run with a real (virtual) display:
##   godot --path . --resolution 720x1280 -- --shots=<dir> --shot=<name>
## Each shot runs in a fresh process so state never leaks between them.

const SaveSystem = preload("res://scripts/logic/save_system.gd")

var main
var dir := ""


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _press(a: String, times := 1, gap := 0.25) -> void:
	for i in times:
		main.ui.handle(a)
		await _wait(gap)


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(name + ".png"))
	print("SHOT ", name, " ", img.get_size())


func _state(level: int, map: String, pos: Vector2i, face := Vector2i(0, -1)) -> void:
	Game.new_game("Rowan", 1)
	var s = Game.state
	s.add_xp(load("res://scripts/logic/progression.gd").xp_for_level(level))
	s.restore_full()
	s.gold = 214
	s.flags["intro_done"] = true
	s.equipment["weapon"] = "hunting_knife" if level >= 3 else "oak_cudgel"
	s.equipment["armor"] = "padded_tunic"
	s.add_item("herb", 3)
	s.add_item("torch", 2)
	s.map_id = map
	s.pos = pos
	s.facing = face
	main.mode = "field"
	main.field.visible = true
	main.enter_map(map, pos, face)


func run(main_node, out_dir: String) -> void:
	main = main_node
	dir = out_dir
	Game.saves = SaveSystem.new(OS.get_cache_dir())
	Game.rng.seed = 1234
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.substr(7)
	await _wait(0.3)
	match shot:
		"title":
			main.scripted = false
			main.title_screen()
			await _wait(1.5)
			await _snap("01_title")
		"throne":
			Game.new_game("Rowan", 1)
			main._start_from_state(true)
			await _wait(2.6)
			await _press("a")
			await _wait(2.4)
			await _snap("02_throne_dialogue")
		"town":
			_state(2, "emberhold", Vector2i(12, 19))
			await _wait(1.0)
			main.ui.update_hud(Game.state)
			main.ui.show_hud(true)
			await _snap("03_town")
		"overworld":
			_state(3, "greenvale", Vector2i(12, 14), Vector2i(0, 1))
			await _wait(1.0)
			main.ui.update_hud(Game.state)
			main.ui.show_hud(true)
			await _snap("04_overworld")
		"battle":
			_state(4, "greenvale", Vector2i(20, 18))
			main.start_battle("bramblewolf")
			await _wait(2.6)
			main.battle.combat.m_hp = 60
			await _press("a")  # Fight
			await _wait(4.0)
			await _snap("05_battle")
		"boss":
			_state(7, "barrow2", Vector2i(18, 5))
			Game.state.flags["warden_defeated"] = false
			main.start_battle("barrow_warden")
			await _wait(2.6)
			main.battle.combat.boss_step = 2
			await _press("a")
			await _wait(5.0)
			await _snap("08_boss_shell")
		"dungeon":
			_state(5, "barrow1", Vector2i(12, 12))
			await _wait(1.0)
			await _snap("06_dungeon")
		"dark":
			_state(6, "barrow2", Vector2i(11, 9))
			Game.state.torch_steps = 80
			await _wait(1.0)
			await _snap("07_dungeon_dark_torch")
		"levelup":
			_state(1, "greenvale", Vector2i(16, 11))
			Game.state.xp = 4
			main.start_battle("thornhare")
			await _wait(2.6)
			main.battle.combat.m_hp = 1
			main.battle.combat.m["evade"] = 0.0
			await _press("a")
			var t := 0.0
			while t < 20.0 and not ("level rose" in main.ui.msg_label.text and main.ui.msg_label.visible_ratio >= 1.0):
				if main.ui._waiting and not ("level rose" in main.ui.msg_label.text):
					main.ui.handle("a")
				await _wait(0.1)
				t += 0.1
			await _wait(2.2)
			await _snap("09_level_up")
		"shop":
			_state(2, "emberhold", Vector2i(19, 16))
			Game.state.gold = 75
			main.interact()
			await _wait(2.5)
			await _press("a")
			await _wait(2.0)
			await _snap("10_shop")
		"status":
			_state(5, "greenvale", Vector2i(17, 9))
			main.field_menu()
			await _wait(0.6)
			await _press("a")
			await _wait(0.8)
			await _snap("11_status")
		"name":
			main.scripted = false
			main._name_entry()
			await _wait(1.0)
			await _snap("12_name_entry")
	get_tree().quit()
