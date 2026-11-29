extends RefCounted
## Saves and loads player characters, one file per character in
## user://characters/. A character belongs to its player, not to a world, so the
## same character can be played in different worlds.

const JsonDir = preload("res://scripts/data/json_dir_store.gd")
const DIR := "user://characters"
const LEGACY_PATH := "user://character.json"  # the single save of earlier builds


static func list_characters() -> Array:
	return JsonDir.list_all(DIR)


static func save_character(character: Dictionary) -> bool:
	if not character.has("id"):
		character["id"] = JsonDir.new_id("c")
	return JsonDir.write(DIR, str(character["id"]), character)


static func load_character(id: String) -> Dictionary:
	return JsonDir.read(DIR, id)


static func delete_character(id: String) -> void:
	JsonDir.remove(DIR, id)


## Moves the single character saved by earlier builds into the new folder.
static func migrate_legacy() -> void:
	if not FileAccess.file_exists(LEGACY_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(LEGACY_PATH))
	if data is Dictionary and not data.is_empty():
		save_character(data)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LEGACY_PATH))
