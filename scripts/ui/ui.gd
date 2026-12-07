extends CanvasLayer
## Retro window system: blue message box with letter-by-letter text, list menus, status window, fades.
## Everything is async: `await ui.say("...")`, `var i = await ui.choose([...], rect)`.

signal _advance
signal _menu_done(index: int)

const FONT: FontFile = preload("res://assets/fonts/PressStart2P-Regular.ttf")
const BOX_BG := Color(0.05, 0.08, 0.38, 0.96)
const BOX_EDGE := Color(0.99, 0.99, 0.99)
const GOLD := Color(0.97, 0.85, 0.47)
const LINE_H := 14
const MAX_LINES := 6

var screen := Vector2(360, 640)
var play_h := 420.0
var root: Control
var msg_panel: Panel
var msg_label: Label
var more_label: Label
var hud_panel: Panel
var hud_label: Label
var fade_rect: ColorRect
var flash_rect: ColorRect

var _lines: Array = []
var _typing := false
var _waiting := false
var _skip := false
var _visible_f := 0.0
var _blip := 0
var _menu = null  # {"panel","labels","idx","cols","n","cancel","options"}
var busy_count := 0


func _ready() -> void:
	layer = 5
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var th := Theme.new()
	th.default_font = FONT
	th.default_font_size = 8
	th.set_constant("line_spacing", "Label", LINE_H - 8)
	th.set_color("font_color", "Label", Color(1, 1, 1))
	root.theme = th
	msg_panel = window(Rect2(6, 300, 348, 112))
	msg_panel.visible = false
	msg_panel.gui_input.connect(_on_msg_input)
	msg_label = Label.new()
	msg_label.position = Vector2(10, 11)
	msg_label.size = Vector2(328, 92)
	msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# reveal glyphs after layout so words never jump lines mid-typing
	msg_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	msg_panel.add_child(msg_label)
	more_label = Label.new()
	more_label.text = "v"
	more_label.position = Vector2(326, 96)
	more_label.visible = false
	msg_panel.add_child(more_label)
	hud_panel = window(Rect2(6, 6, 104, 76))
	hud_label = Label.new()
	hud_label.position = Vector2(9, 9)
	hud_panel.add_child(hud_label)
	hud_panel.visible = false
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash_rect)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade_rect)


func layout(size: Vector2, play_height: float) -> void:
	screen = size
	play_h = play_height
	msg_panel.position = Vector2(6, play_h - 118)
	fade_rect.size = size
	flash_rect.size = size


func window(rect: Rect2, parent: Control = null) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = BOX_BG
	sb.border_color = BOX_EDGE
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.anti_aliasing = false
	p.add_theme_stylebox_override("panel", sb)
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	(parent if parent else root).add_child(p)
	if parent == null and flash_rect != null:
		root.move_child(p, root.get_child_count() - 3)
	return p


func label(text: String, pos: Vector2, parent: Control, color := Color(1, 1, 1)) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func is_busy() -> bool:
	return busy_count > 0 or _menu != null or _typing or _waiting


# ---------------- input ----------------
func handle(action: String) -> void:
	if _menu != null:
		_menu_input(action)
		return
	if action == "a" or action == "b":
		if _typing:
			_skip = true
		elif _waiting:
			_waiting = false
			Game.sfx("cursor")
			_advance.emit()


func _on_msg_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and _menu == null:
		handle("a")


func _process(delta: float) -> void:
	if _typing:
		if _skip:
			msg_label.visible_characters = -1
			msg_label.queue_redraw()
			_typing = false
			_skip = false
			return
		_visible_f += Game.text_cps() * delta
		var total := msg_label.get_total_character_count()
		var v := int(_visible_f)
		if v / 3 != _blip:
			_blip = v / 3
			Game.sfx("text")
		if v >= total:
			msg_label.visible_characters = -1
			msg_label.queue_redraw()
			_typing = false
		else:
			msg_label.visible_characters = v
	if _waiting:
		more_label.visible = int(Time.get_ticks_msec() / 300) % 2 == 0
	else:
		more_label.visible = false


# ---------------- message box ----------------
func _type_from(start_chars: int) -> void:
	msg_panel.visible = true
	_visible_f = float(start_chars)
	msg_label.visible_characters = start_chars
	_typing = true
	_skip = false
	while _typing:
		await get_tree().process_frame


func _wait_a() -> void:
	_waiting = true
	await _advance


## Shows a page of text and waits for A. Pages split on "|".
func say(text: String) -> void:
	busy_count += 1
	for page in text.split("|"):
		_lines = [page.strip_edges()]
		msg_label.text = _lines[0]
		await _type_from(0)
		await _wait_a()
	busy_count -= 1


## Shows text without waiting (used before a menu).
func show_text(text: String) -> void:
	busy_count += 1
	_lines = [text]
	msg_label.text = text
	await _type_from(0)
	busy_count -= 1


## Battle log: appends a line, scrolls old ones off, then holds briefly (A skips).
func log_line(text: String, hold := 0.5, wait := false) -> void:
	busy_count += 1
	_lines.append(text)
	var shown := _fit_lines()
	var start := 0
	if shown.size() > 1:
		msg_label.text = "\n".join(shown.slice(0, shown.size() - 1)) + "\n"
		start = msg_label.get_total_character_count()
	msg_label.text = "\n".join(shown)
	await _type_from(start)
	if wait:
		await _wait_a()
	else:
		var t := 0.0
		_skip = false
		while t < hold and not _skip:
			await get_tree().process_frame
			t += get_process_delta_time()
		_skip = false
	busy_count -= 1


func _fit_lines() -> Array:
	# keep as many recent entries as fit in the box (each entry may wrap)
	var out := []
	var used := 0
	for i in range(_lines.size() - 1, -1, -1):
		var n := ceili(float(str(_lines[i]).length()) / 40.0)
		if used + n > MAX_LINES and out.size() > 0:
			break
		used += n
		out.push_front(_lines[i])
	_lines = out
	return out


func clear_log() -> void:
	_lines = []
	msg_label.text = ""


func close_box() -> void:
	msg_panel.visible = false
	_lines = []
	msg_label.text = ""


# ---------------- menus ----------------
## Shows a list (or grid) menu. Returns the chosen index, or -1 if cancelled with B.
func choose(options: Array, rect: Rect2, cancelable := true, start := 0, cols := 1, title := "") -> int:
	busy_count += 1
	var panel := window(rect)
	var labels: Array = []
	var col_w := (rect.size.x - 16) / cols
	var top := 10.0
	if title != "":
		label(title, Vector2(10, 8), panel, GOLD)
		top = 24.0
	for i in options.size():
		var l := label("  " + str(options[i]), Vector2(8 + (i % cols) * col_w, top + (i / cols) * 16), panel)
		l.size = Vector2(col_w, 16)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.gui_input.connect(_on_item_input.bind(i))
		labels.append(l)
	_menu = {"panel": panel, "labels": labels, "idx": clampi(start, 0, options.size() - 1), "cols": cols,
		"n": options.size(), "cancel": cancelable, "options": options}
	_menu_refresh()
	var r: int = await _menu_done
	panel.queue_free()
	_menu = null
	busy_count -= 1
	return r


func _menu_refresh() -> void:
	for i in _menu["labels"].size():
		var l: Label = _menu["labels"][i]
		l.text = ("> " if i == _menu["idx"] else "  ") + str(_menu["options"][i])


func _menu_input(action: String) -> void:
	var idx: int = _menu["idx"]
	var cols: int = _menu["cols"]
	var n: int = _menu["n"]
	match action:
		"up":
			idx = (idx - cols + n) % n if cols > 1 else (idx - 1 + n) % n
		"down":
			idx = (idx + cols) % n if cols > 1 else (idx + 1) % n
		"left":
			if cols > 1:
				idx = (idx - 1 + n) % n
		"right":
			if cols > 1:
				idx = (idx + 1) % n
		"a":
			Game.sfx("confirm")
			_menu_done.emit(idx)
			return
		"b":
			if _menu["cancel"]:
				Game.sfx("cancel")
				_menu_done.emit(-1)
			return
	if idx != _menu["idx"]:
		Game.sfx("cursor")
		_menu["idx"] = idx
		_menu_refresh()


func _on_item_input(ev: InputEvent, i: int) -> void:
	if _menu == null:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_menu["idx"] = i
		_menu_refresh()
		Game.sfx("confirm")
		_menu_done.emit(i)


func yes_no(text: String) -> bool:
	await show_text(text)
	var r := await choose(["Yes", "No"], Rect2(262, play_h - 176, 92, 54))
	return r == 0


# ---------------- HUD ----------------
func update_hud(st) -> void:
	hud_label.text = "%s\nLV %d\nHP %d\nMP %d\nG  %d" % [st.hero_name, st.level, st.hp, st.mp, st.gold]
	var low: bool = st.hp * 4 <= st.max_hp()
	hud_label.add_theme_color_override("font_color", Color(0.98, 0.45, 0.35) if low else (Color(0.6, 1.0, 0.5) if st.poisoned else Color(1, 1, 1)))


func show_hud(v: bool) -> void:
	hud_panel.visible = v


# ---------------- screen effects ----------------
func fade_out(t := 0.35) -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, t)
	await tw.finished


func fade_in(t := 0.35) -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, t)
	await tw.finished


func flash(times := 1) -> void:
	for i in times:
		flash_rect.color.a = 0.8
		var tw := create_tween()
		tw.tween_property(flash_rect, "color:a", 0.0, 0.12)
		await tw.finished
