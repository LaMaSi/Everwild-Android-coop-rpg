extends RefCounted
## Loads the game's data tables from JSON files under res://data/.


static func load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("Missing data file: " + path)
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


static func rules() -> Dictionary:
	var data = load_json("res://data/rules.json")
	return data if data is Dictionary else {}


static func feats_and_flaws() -> Array:
	var data = load_json("res://data/feats.json")
	if data is Dictionary and data.has("feats_and_flaws"):
		return data["feats_and_flaws"]
	return []
