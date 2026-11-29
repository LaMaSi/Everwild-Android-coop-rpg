extends RefCounted
## Builds the world's data: a graph of islands joined by paired exits.
##
## The prototype uses a fixed set of four islands (two biomes, three sizes) so
## load times and frame rates can be compared. Island shapes still come from the
## world seed. Later this will be generated randomly with the same data shape.

const WORLD_PATH := "user://world.json"

const SIZE_TILES := {
	"small": Vector2i(48, 48),
	"medium": Vector2i(80, 80),
	"large": Vector2i(128, 128),
}

const TEMPLATES := [
	{"name": "Greenhaven", "biome": "grass", "size": "small", "locations": [["town", "Greenhaven"]]},
	{
		"name": "Frostmere",
		"biome": "snow",
		"size": "medium",
		"locations": [["town", "Frostmere"], ["dungeon", "Ice Vault"]],
	},
	{
		"name": "Longmeadow",
		"biome": "grass",
		"size": "large",
		"locations": [["town", "Longmeadow"], ["bandit", "Bandit Camp"], ["dungeon", "Old Mine"]],
	},
	{"name": "Whitecap", "biome": "snow", "size": "small", "locations": [["bandit", "Raider Hideout"]]},
]

# Each pair is one connection: an exit on each island leading to the other.
const EDGES := [[0, 1], [0, 2], [1, 2], [2, 3]]


static func generate_world(world_seed: int) -> Dictionary:
	var islands: Array = []
	for i in TEMPLATES.size():
		var template: Dictionary = TEMPLATES[i]
		var tiles: Vector2i = SIZE_TILES[template["size"]]
		islands.append(
			{
				"id": i,
				"name": template["name"],
				"biome": template["biome"],
				"size": template["size"],
				"cols": tiles.x,
				"rows": tiles.y,
				"seed": world_seed + i * 7919,
				"locations": template["locations"].duplicate(true),
				"exits": [],
			}
		)
	for edge in EDGES:
		var island_a: Dictionary = islands[edge[0]]
		var island_b: Dictionary = islands[edge[1]]
		var exits_a: Array = island_a["exits"]
		var exits_b: Array = island_b["exits"]
		var id_a: int = exits_a.size()
		var id_b: int = exits_b.size()
		exits_a.append({"id": id_a, "to_island": edge[1], "to_exit": id_b, "to_name": island_b["name"]})
		exits_b.append({"id": id_b, "to_island": edge[0], "to_exit": id_a, "to_name": island_a["name"]})
	return {"seed": world_seed, "islands": islands}


static func load_or_create_seed() -> int:
	if FileAccess.file_exists(WORLD_PATH):
		var data = JSON.parse_string(FileAccess.get_file_as_string(WORLD_PATH))
		if data is Dictionary and data.has("seed"):
			return int(data["seed"])
	var new_seed: int = randi() % 1000000 + 1
	var file := FileAccess.open(WORLD_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"seed": new_seed}))
	return new_seed
