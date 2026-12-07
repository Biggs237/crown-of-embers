extends CanvasLayer
## On-screen touch controls below the play area: D-pad on the left, A and B on the right.
## They press the same input actions as the keyboard and controller.

var panel: ColorRect
var dpad: Sprite2D
var btn_a: TouchScreenButton
var btn_b: TouchScreenButton
var dirs := {}
var hint: Label


func _ready() -> void:
	layer = 10
	panel = ColorRect.new()
	panel.color = Color(0.06, 0.06, 0.12)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var edge := ColorRect.new()
	edge.name = "Edge"
	edge.color = Color(0.25, 0.25, 0.4)
	edge.size = Vector2(360, 2)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(edge)
	dpad = Sprite2D.new()
	dpad.texture = preload("res://assets/ui/dpad.png")
	dpad.scale = Vector2(1.45, 1.45)
	dpad.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(dpad)
	for d in [["move_up", Vector2(0, -1)], ["move_down", Vector2(0, 1)], ["move_left", Vector2(-1, 0)], ["move_right", Vector2(1, 0)]]:
		var b := TouchScreenButton.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(50, 50)
		b.shape = sh
		b.action = d[0]
		b.passby_press = true
		b.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
		add_child(b)
		dirs[d[0]] = [b, d[1]]
	btn_a = _round_button("btn_a", preload("res://assets/ui/btn_a.png"))
	btn_b = _round_button("btn_b", preload("res://assets/ui/btn_b.png"))
	for pair in [[btn_a, "A"], [btn_b, "B"]]:
		var l := Label.new()
		l.text = pair[1]
		l.add_theme_font_override("font", preload("res://assets/fonts/PressStart2P-Regular.ttf"))
		l.add_theme_font_size_override("font_size", 16)
		l.position = Vector2(25, 25)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair[0].add_child(l)
	hint = Label.new()
	hint.add_theme_font_override("font", preload("res://assets/fonts/PressStart2P-Regular.ttf"))
	hint.add_theme_font_size_override("font_size", 8)
	hint.add_theme_color_override("font_color", Color(0.55, 0.55, 0.7))
	hint.text = "A: talk / OK     B: menu / back"
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hint)


func _round_button(action: String, tex: Texture2D) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.texture_normal = tex
	var sh := CircleShape2D.new()
	sh.radius = 36
	b.shape = sh
	b.shape_centered = true
	b.action = action
	b.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	add_child(b)
	return b


func layout(size: Vector2, play_h: float) -> void:
	var h := size.y - play_h
	panel.position = Vector2(0, play_h)
	panel.size = Vector2(size.x, h)
	panel.get_node("Edge").size = Vector2(size.x, 2)
	var cy := play_h + h * 0.48
	var c := Vector2(92, cy)
	dpad.position = c
	for k in dirs.keys():
		var b: TouchScreenButton = dirs[k][0]
		var dir: Vector2 = dirs[k][1]
		b.position = c + dir * 46
	btn_a.position = Vector2(size.x - 84, cy - 52)
	btn_b.position = Vector2(size.x - 150, cy - 2)
	hint.position = Vector2(56, h - 18)
