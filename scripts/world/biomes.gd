extends RefCounted
## Biome definitions: the colours of terrain and props, and how dense the
## props are. A new biome is a new entry here (later also tiles and enemies).
## The tile lists must keep their lengths: water 2, shore 3, ground 4.

const BIOMES := {
	"grass":
	{
		"name": "Grassland",
		"water": [Color(0.16, 0.36, 0.62), Color(0.18, 0.40, 0.66)],
		"shore": [Color(0.80, 0.72, 0.50), Color(0.77, 0.69, 0.47), Color(0.83, 0.75, 0.53)],
		"ground":
		[Color(0.30, 0.55, 0.28), Color(0.33, 0.58, 0.30), Color(0.28, 0.51, 0.26), Color(0.31, 0.56, 0.27)],
		"trunk": Color(0.35, 0.24, 0.14),
		"canopy": [Color(0.15, 0.38, 0.18), Color(0.18, 0.43, 0.20), Color(0.13, 0.34, 0.16)],
		"rock": [Color(0.50, 0.50, 0.52), Color(0.62, 0.62, 0.64)],
		"tree_density": 0.05,
		"rock_density": 0.012,
		"pine_share": 0.25,
		"log_density": 0.002,
		"plants": ["herb", "mushroom", "berries"],
		"building": {"wall": Color(0.47, 0.32, 0.20), "floor": Color(0.62, 0.45, 0.28), "roof": Color(0.60, 0.25, 0.20), "roof_light": Color(0.74, 0.36, 0.28), "rug": Color(0.62, 0.22, 0.22)},
	},
	"snow":
	{
		"name": "Snowfield",
		"water": [Color(0.30, 0.48, 0.62), Color(0.33, 0.52, 0.66)],
		"shore": [Color(0.75, 0.85, 0.92), Color(0.70, 0.80, 0.89), Color(0.80, 0.88, 0.95)],
		"ground":
		[Color(0.93, 0.95, 0.98), Color(0.89, 0.92, 0.97), Color(0.96, 0.97, 1.00), Color(0.91, 0.94, 0.98)],
		"trunk": Color(0.30, 0.22, 0.16),
		"canopy": [Color(0.16, 0.36, 0.30), Color(0.19, 0.41, 0.33), Color(0.13, 0.31, 0.26)],
		"rock": [Color(0.58, 0.62, 0.68), Color(0.90, 0.93, 0.97)],
		"tree_density": 0.04,
		"rock_density": 0.015,
		"pine_share": 0.6,
		"log_density": 0.0015,
		"plants": ["frostbloom", "snow_mushroom", "winterberry"],
		"building": {"wall": Color(0.42, 0.32, 0.24), "floor": Color(0.58, 0.44, 0.30), "roof": Color(0.52, 0.30, 0.24), "roof_light": Color(0.70, 0.46, 0.36), "rug": Color(0.26, 0.38, 0.58)},
	},
	"desert":
	{
		"name": "Desert",
		"water": [Color(0.20, 0.45, 0.62), Color(0.22, 0.49, 0.66)],
		"shore": [Color(0.93, 0.85, 0.66), Color(0.90, 0.81, 0.62), Color(0.96, 0.89, 0.70)],
		"ground":
		[Color(0.86, 0.75, 0.55), Color(0.83, 0.72, 0.52), Color(0.89, 0.78, 0.58), Color(0.85, 0.74, 0.53)],
		"trunk": Color(0.36, 0.58, 0.32),
		"canopy": [Color(0.36, 0.58, 0.32), Color(0.30, 0.50, 0.28), Color(0.40, 0.62, 0.35)],
		"rock": [Color(0.72, 0.54, 0.38), Color(0.86, 0.72, 0.54)],
		"tree_density": 0.022,
		"rock_density": 0.016,
		"pine_share": 0.4,
		"tree_kind": "cactus",
		"tall_kind": "cactus_tall",
		"log_density": 0.001,
		"plants": ["aloe", "prickly_pear"],
		"building": {"wall": Color(0.84, 0.68, 0.46), "floor": Color(0.72, 0.58, 0.40), "roof": Color(0.80, 0.62, 0.42), "roof_light": Color(0.92, 0.78, 0.58), "rug": Color(0.70, 0.30, 0.22)},
	},
}


static func get_biome(id: String) -> Dictionary:
	return BIOMES.get(id, BIOMES["grass"])
