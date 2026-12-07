extends RefCounted
## Three save slots as JSON files. `dir` is user:// in the game and a temp folder in tests.

const State = preload("res://scripts/logic/state.gd")
const SLOTS := 3

var dir := "user://"


func _init(base_dir: String = "user://") -> void:
	dir = base_dir


func path(slot: int) -> String:
	return dir.path_join("crown_slot_%d.json" % slot)


func exists(slot: int) -> bool:
	return FileAccess.file_exists(path(slot))


func save(state, slot: int) -> bool:
	state.slot = slot
	var d: Dictionary = state.to_dict()
	d["saved_at"] = Time.get_unix_time_from_system()
	var tmp := path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	# write then rename, so a crash mid-save never leaves a half-written slot
	var err := DirAccess.rename_absolute(tmp, path(slot))
	return err == OK


func load_slot(slot: int):
	if not exists(slot):
		return null
	var txt := FileAccess.get_file_as_string(path(slot))
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	if int(parsed.get("version", 0)) > State.SAVE_VERSION:
		return null
	var s = State.from_dict(parsed)
	s.slot = slot
	return s


## Short label for the slot menu.
func summary(slot: int) -> String:
	var s = load_slot(slot)
	if s == null:
		return "Slot %d: (empty)" % slot if not exists(slot) else "Slot %d: (damaged)" % slot
	var mins := int(s.playtime / 60.0)
	return "Slot %d: %s LV%d %d:%02d" % [slot, s.hero_name, s.level, mins / 60, mins % 60]


func erase(slot: int) -> void:
	if exists(slot):
		DirAccess.remove_absolute(path(slot))
