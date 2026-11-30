extends RefCounted
## Builds the world's data: a graph of islands joined by paired exits.
##
## The prototype uses a fixed set of four islands (two biomes, three sizes) so
## load times and frame rates can be compared. Island shapes still come from the
## world seed. Later this will be generated randomly with the same data shape.

const SIZE_TILES := {
	"small": Vector2i(48, 48),
	"medium": Vector2i(80, 80),
	"large": Vector2i(128, 128),
}

const TEMPLATES := [
	{"name": "Greenhaven", "biome": "grass", "size": "small", "pos": [0.0, 0.0], "locations": [["village", "Greenhaven", ["house", "shop"]]]},
	{
		"name": "Frostmere",
		"biome": "snow",
		"size": "medium",
		"pos": [3.0, -1.0],
		"locations": [["village", "Frostmere", ["house", "inn"]], ["dungeon", "Ice Vault"]],
	},
	{
		"name": "Longmeadow",
		"biome": "grass",
		"size": "large",
		"pos": [1.0, 3.0],
		"locations": [["village", "Longmeadow", ["house", "inn", "shop"]], ["bandit", "Bandit Camp"], ["dungeon", "Old Mine"]],
	},
	{"name": "Whitecap", "biome": "snow", "size": "small", "pos": [4.0, 2.0], "locations": [["bandit", "Raider Hideout"]]},
	{
		"name": "Dunehaven",
		"biome": "desert",
		"size": "medium",
		"pos": [6.0, 0.5],
		"locations": [["village", "Dunehaven", ["house", "shop"]], ["dungeon", "Sunken Temple"]],
	},
]

## How far (on the sea chart) a bridge can reach. Every bridge of an island offers
## all islands within this distance, so you choose where to go.
const SEA_RANGE := 4.0
const MAX_BRIDGES := 3


## The islands within reach of island `from`, nearest first (at least one).
static func neighbours(from: int) -> Array:
	var here := Vector2(TEMPLATES[from]["pos"][0], TEMPLATES[from]["pos"][1])
	var found: Array = []
	for i in TEMPLATES.size():
		if i == from:
			continue
		var there := Vector2(TEMPLATES[i]["pos"][0], TEMPLATES[i]["pos"][1])
		found.append({"id": i, "distance": here.distance_to(there)})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["distance"] < b["distance"])
	var near: Array = []
	for entry in found:
		if float(entry["distance"]) <= SEA_RANGE:
			near.append(int(entry["id"]))
	if near.is_empty() and not found.is_empty():
		near.append(int(found[0]["id"]))
	return near


## Which bridge of the target island faces the island you come from.
static func arrival_exit(target: int, origin: int, bridge_count: int) -> int:
	var to_origin := Vector2(TEMPLATES[origin]["pos"][0] - TEMPLATES[target]["pos"][0], TEMPLATES[origin]["pos"][1] - TEMPLATES[target]["pos"][1])
	var fraction := (to_origin.angle() + PI) / TAU
	return clampi(roundi(fraction * float(bridge_count) - 0.5), 0, bridge_count - 1)


static func generate_world(world_seed: int) -> Dictionary:
	var islands: Array = []
	for i in TEMPLATES.size():
		var template: Dictionary = TEMPLATES[i]
		var tiles: Vector2i = SIZE_TILES[template["size"]]
		var bridge_count := clampi(neighbours(i).size(), 1, MAX_BRIDGES)
		var exits: Array = []
		for b in bridge_count:
			exits.append({"id": b, "options": []})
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
				"exits": exits,
			}
		)
	for i in islands.size():
		var options: Array = []
		for target in neighbours(i):
			var target_island: Dictionary = islands[target]
			options.append(
				{
					"to_island": target,
					"to_exit": arrival_exit(target, i, (target_island["exits"] as Array).size()),
					"to_name": target_island["name"],
					"biome": target_island["biome"],
					"size": target_island["size"],
				}
			)
		for exit_info in islands[i]["exits"]:
			exit_info["options"] = options.duplicate(true)
	return {"seed": world_seed, "islands": islands}
