extends RefCounted
## Saves one JSON file per record in a folder under user://. Writing goes to a
## temporary file first and is then renamed, so an interrupted save cannot
## corrupt an existing record.


static func ensure_dir(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))


static func new_id(prefix: String) -> String:
	return "%s%d-%d" % [prefix, int(Time.get_unix_time_from_system()), randi() % 100000]


static func write(dir: String, id: String, data: Dictionary) -> bool:
	ensure_dir(dir)
	var path := "%s/%s.json" % [dir, id]
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("Could not write " + path)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path)) == OK


static func read(dir: String, id: String) -> Dictionary:
	var path := "%s/%s.json" % [dir, id]
	if id == "" or not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


static func remove(dir: String, id: String) -> void:
	var path := "%s/%s.json" % [dir, id]
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## All records in the folder, sorted by their "name" field.
static func list_all(dir: String) -> Array:
	var result: Array = []
	var folder := DirAccess.open(dir)
	if folder == null:
		return result
	folder.list_dir_begin()
	var file := folder.get_next()
	while file != "":
		if not folder.current_is_dir() and file.ends_with(".json"):
			var data = JSON.parse_string(FileAccess.get_file_as_string(dir + "/" + file))
			if data is Dictionary:
				result.append(data)
		file = folder.get_next()
	folder.list_dir_end()
	result.sort_custom(func(a, b) -> bool: return str(a.get("name", "")).to_lower() < str(b.get("name", "")).to_lower())
	return result
