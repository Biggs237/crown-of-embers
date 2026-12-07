extends Node
## Autoload "Game": current state, RNG, saves, settings, audio and input actions.

const State = preload("res://scripts/logic/state.gd")
const SaveSystem = preload("res://scripts/logic/save_system.gd")
const Mix = preload("res://scripts/logic/audio_mix.gd")

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const SETTINGS_PATH := "user://settings.cfg"
const TEXT_SPEEDS := {"Slow": 30.0, "Normal": 60.0, "Fast": 140.0}

var state = State.new()
var rng := RandomNumberGenerator.new()
var saves = SaveSystem.new()
var settings := {"text_speed": "Normal", "music": 7, "sfx": 8}

var _music: AudioStreamPlayer
var _jingle: AudioStreamPlayer
var _sfx: Array[AudioStreamPlayer] = []
var _sfx_i := 0
var _current_music := ""
var _jingle_name := ""
var _streams := {}


func _ready() -> void:
	rng.randomize()
	var font: FontFile = load("res://assets/fonts/PressStart2P-Regular.ttf")
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_setup_input()
	_setup_buses()
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	_jingle = AudioStreamPlayer.new()
	_jingle.bus = "Jingle"
	add_child(_jingle)
	for i in 5:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx.append(p)
	load_settings()


func _setup_input() -> void:
	var map := {
		"move_up": [KEY_UP, KEY_W], "move_down": [KEY_DOWN, KEY_S],
		"move_left": [KEY_LEFT, KEY_A], "move_right": [KEY_RIGHT, KEY_D],
		"btn_a": [KEY_Z, KEY_ENTER, KEY_SPACE, KEY_J], "btn_b": [KEY_X, KEY_ESCAPE, KEY_BACKSPACE, KEY_K],
	}
	var pads := {
		"move_up": JOY_BUTTON_DPAD_UP, "move_down": JOY_BUTTON_DPAD_DOWN,
		"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT,
		"btn_a": JOY_BUTTON_A, "btn_b": JOY_BUTTON_B,
	}
	var axes := {
		"move_up": [JOY_AXIS_LEFT_Y, -1.0], "move_down": [JOY_AXIS_LEFT_Y, 1.0],
		"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
	}
	for action in map.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.5)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
		var jb := InputEventJoypadButton.new()
		jb.button_index = pads[action]
		InputMap.action_add_event(action, jb)
		if axes.has(action):
			var ja := InputEventJoypadMotion.new()
			ja.axis = axes[action][0]
			ja.axis_value = axes[action][1]
			InputMap.action_add_event(action, ja)
	# Start / Y also open the field menu on a controller
	var start := InputEventJoypadButton.new()
	start.button_index = JOY_BUTTON_START
	InputMap.action_add_event("btn_b", start)


func new_game(name: String, slot: int) -> void:
	state = State.new()
	state.hero_name = name
	state.slot = slot
	state.restore_full()


func text_cps() -> float:
	return float(TEXT_SPEEDS.get(settings["text_speed"], 60.0))


# ---------------- settings ----------------
func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings.keys():
			settings[k] = cf.get_value("settings", k, settings[k])
	_apply_volume()


func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings.keys():
		cf.set_value("settings", k, settings[k])
	cf.save(SETTINGS_PATH)
	_apply_volume()


func _setup_buses() -> void:
	for pair in [["Music", Mix.MUSIC_BUS_DB], ["Jingle", Mix.JINGLE_BUS_DB], ["SFX", Mix.SFX_BUS_DB]]:
		var idx := AudioServer.get_bus_index(pair[0])
		if idx == -1:
			AudioServer.add_bus()
			idx = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, pair[0])
			AudioServer.set_bus_send(idx, "Master")
		AudioServer.set_bus_volume_db(idx, pair[1])


func _apply_volume() -> void:
	if _music:
		_music.volume_db = Mix.slider_db(int(settings["music"])) + Mix.trim_db(_current_music)
		_jingle.volume_db = Mix.slider_db(int(settings["music"])) + Mix.trim_db(_jingle_name)
		for p in _sfx:
			p.volume_db = Mix.slider_db(int(settings["sfx"]))


# ---------------- audio ----------------
func _stream(path: String) -> AudioStream:
	if not _streams.has(path):
		var s = load(path) if ResourceLoader.exists(path) else null
		_streams[path] = s
	return _streams[path]


func play_music(name: String) -> void:
	if name == _current_music and _music.playing:
		return
	_current_music = name
	var s := _stream(MUSIC_DIR + name + ".ogg")
	if s == null:
		_music.stop()
		return
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	_music.stream = s
	_apply_volume()
	_music.play()


func stop_music() -> void:
	_current_music = ""
	_music.stop()


func current_music() -> String:
	return _current_music


## Plays a short jingle over paused music. Await it to wait until it ends.
func play_jingle(name: String) -> void:
	var s := _stream(MUSIC_DIR + "jingle_" + name + ".ogg")
	if s == null:
		return
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = false
	_music.stream_paused = true
	_jingle_name = "jingle_" + name
	_jingle.stream = s
	_apply_volume()
	_jingle.play()
	# wait on a timer rather than `finished`, which never fires with the dummy audio driver
	await get_tree().create_timer(maxf(0.3, s.get_length())).timeout
	_music.stream_paused = false


func sfx(name: String) -> void:
	if name == "":
		return
	var s := _stream(SFX_DIR + name + ".ogg")
	if s == null:
		return
	var p := _sfx[_sfx_i]
	_sfx_i = (_sfx_i + 1) % _sfx.size()
	p.stream = s
	p.play()


## Android back button acts as B (menu / back) instead of quitting the app.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		Input.action_press("btn_b")
		await get_tree().create_timer(0.08).timeout
		Input.action_release("btn_b")
