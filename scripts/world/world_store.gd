extends RefCounted
## Saves and loads worlds, one file per world in user://worlds/. A world record
## holds its name and seed; islands are generated from the seed. (Changes made
## to islands will be stored with the world later.)

const JsonDir = preload("res://scripts/data/json_dir_store.gd")
const DIR := "user://worlds"
const LEGACY_PATH := "user://world.json"  # the single world seed of earlier builds


static func list_worlds() -> Array:
	return JsonDir.list_all(DIR)


static func create_world(world_name: String, world_seed: int = 0) -> Dictionary:
	var world := {
		"id": JsonDir.new_id("w"),
		"name": world_name,
		"seed": world_seed if world_seed > 0 else randi() % 1000000 + 1,
		"created": int(Time.get_unix_time_from_system()),
	}
	JsonDir.write(DIR, str(world["id"]), world)
	return world


static func save_world(world: Dictionary) -> bool:
	return JsonDir.write(DIR, str(world["id"]), world)


static func load_world(id: String) -> Dictionary:
	return JsonDir.read(DIR, id)


static func delete_world(id: String) -> void:
	JsonDir.remove(DIR, id)


## Turns the single world of earlier builds into a saved world called "My World".
static func migrate_legacy() -> void:
	if not FileAccess.file_exists(LEGACY_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(LEGACY_PATH))
	if data is Dictionary and data.has("seed"):
		create_world("My World", int(data["seed"]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LEGACY_PATH))
