extends Node
## One save slot. Written to a temporary file first, so a crash while saving never loses the old one.

const VERSION := 1
var path := "user://save.json"


func has() -> bool:
	return not read().is_empty()


func write(d: Dictionary) -> void:
	d["version"] = VERSION
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(d))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	DirAccess.rename_absolute(path + ".tmp", path)


func read() -> Dictionary:
	for p: String in [path, path + ".bak"]:
		if FileAccess.file_exists(p):
			var j := JSON.new()
			if j.parse(FileAccess.get_file_as_string(p)) == OK and j.data is Dictionary and j.data.get("version") == VERSION:
				return j.data
	return {}


func clear() -> void:
	for p: String in [path, path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
