extends RefCounted
## Remembers which world and character were played last, so the game can
## continue there on the next launch.

const PATH := "user://session.json"


static func save_last(world_id: String, character_id: String) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"world_id": world_id, "character_id": character_id}))


static func load_last() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return data if data is Dictionary else {}
