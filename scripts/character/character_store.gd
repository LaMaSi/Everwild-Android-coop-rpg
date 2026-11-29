extends RefCounted
## Saves and loads the player's character (user://character.json).
##
## Saving writes a temporary file first and then renames it, so an interrupted
## save cannot corrupt the existing one.

const SAVE_PATH := "user://character.json"
const TEMP_PATH := "user://character.json.tmp"


static func exists() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func save_character(character: Dictionary) -> bool:
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not write the character save file.")
		return false
	file.store_string(JSON.stringify(character, "\t"))
	file.close()
	var err := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(TEMP_PATH), ProjectSettings.globalize_path(SAVE_PATH)
	)
	return err == OK


static func load_character() -> Dictionary:
	if not exists():
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return data if data is Dictionary else {}


static func delete() -> void:
	if exists():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
