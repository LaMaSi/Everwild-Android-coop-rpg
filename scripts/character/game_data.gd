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


## Point cost of a feat (positive) or point value of a flaw (negative cost),
## looked up by category in rules.json.
static func entry_cost(entry: Dictionary, rules: Dictionary) -> int:
	var category := str(entry.get("category", ""))
	if entry.get("kind", "") == "flaw":
		var values: Dictionary = rules.get("flaw_values", {})
		return -int(values.get(category, 0))
	var costs: Dictionary = rules.get("feat_costs", {})
	return int(costs.get(category, 0))


static func feats_and_flaws() -> Array:
	var data = load_json("res://data/feats.json")
	if data is Dictionary and data.has("feats_and_flaws"):
		return data["feats_and_flaws"]
	return []
