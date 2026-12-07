extends Node
## Headless test runner: godot --headless --path . res://tests/test_main.tscn
const Report = preload("res://tests/test_report.gd")
const SUITES := [
	"res://tests/test_combat.gd",
	"res://tests/test_leveling.gd",
	"res://tests/test_shop.gd",
	"res://tests/test_save.gd",
	"res://tests/test_encounters.gd",
	"res://tests/test_maps.gd",
	"res://tests/test_balance.gd",
	"res://tests/test_audio.gd",
]

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var r = Report.new()
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	for path in SUITES:
		if only != "" and not path.contains(only):
			continue
		r.begin(path.get_file().get_basename())
		var before: int = r.total()
		var script = load(path)
		if script == null or not script.can_instantiate():
			r.check(false, "suite failed to load")
			continue
		var s = script.new()
		s.run(r)
		print("%-18s %5d checks" % [path.get_file().get_basename(), r.total() - before])
	for f in r.failures:
		print("FAIL ", f)
	print("TESTS %d checks, %d passed, %d failed" % [r.total(), r.passed, r.failed])
	get_tree().quit(0 if r.failed == 0 else 1)
