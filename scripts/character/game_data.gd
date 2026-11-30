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


## "Version 0.12 (a1b2c3d)" on cloud builds; "development build" when run from source.
static func build_label() -> String:
	if not FileAccess.file_exists("res://data/build_info.json"):
		return "development build"
	var info = load_json("res://data/build_info.json")
	if info is Dictionary:
		return "Version 0.%d (%s)" % [int(info.get("build", 0)), str(info.get("commit", "?"))]
	return "unknown build"


## All weapons from data/weapons.json, by id.
static func weapons() -> Dictionary:
	var data = load_json("res://data/weapons.json")
	if data is Dictionary and data.has("weapons"):
		return data["weapons"]
	return {}


## The selectable character icons from data/sprites.json (id, name, slider names).
static func sprites() -> Array:
	var data = load_json("res://data/sprites.json")
	if data is Dictionary and data.has("sprites"):
		return data["sprites"]
	return []


## The colour swatches for character creation, from data/palette.json.
static func palette() -> Array:
	var data = load_json("res://data/palette.json")
	if data is Dictionary and data.has("colors"):
		return data["colors"]
	return []


## All items from data/items.json, by id.
static func items() -> Dictionary:
	var data = load_json("res://data/items.json")
	if data is Dictionary and data.has("items"):
		return data["items"]
	return {}


## All spells from data/spells.json, by id.
static func spells() -> Dictionary:
	var data = load_json("res://data/spells.json")
	if data is Dictionary and data.has("spells"):
		return data["spells"]
	return {}


## The sellers from data/shops.json, by id.
static func shops() -> Dictionary:
	var data = load_json("res://data/shops.json")
	if data is Dictionary and data.has("shops"):
		return data["shops"]
	return {}


## The personal ambitions from data/ambitions.json (a list).
static func ambitions() -> Array:
	var data = load_json("res://data/ambitions.json")
	if data is Dictionary and data.has("ambitions"):
		return data["ambitions"]
	return []


## One ambition by id ({} if unknown).
static func ambition(id: String) -> Dictionary:
	for entry in ambitions():
		if str(entry.get("id", "")) == id:
			return entry
	return {}


## The people who give tasks, by the town they live in.
static func npcs() -> Dictionary:
	var data = load_json("res://data/npcs.json")
	if data is Dictionary and data.has("npcs"):
		return data["npcs"]
	return {}


## All quests from data/quests.json, by id.
static func quests() -> Dictionary:
	var data = load_json("res://data/quests.json")
	if data is Dictionary and data.has("quests"):
		return data["quests"]
	return {}
