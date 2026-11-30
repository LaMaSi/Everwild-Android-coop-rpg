extends Node2D
## One island: generated from its seed the first time it is entered.
##
## Steps: land shape (noise inside an oval, largest piece kept) -> shore tiles ->
## tile map -> collision along the coast -> exits -> locations -> props.
## Everything is deterministic for a given seed. Only this island is loaded;
## travelling to another island frees this one.

signal exit_entered(info: Dictionary)
signal enemy_died(enemy: Node2D)
## Something about the island changed (an enemy died, a tree fell, a plant was
## picked, the map was uncovered): the world should be saved soon.
signal state_changed
## A tree or plant changed because of something done here (not a copy of what the other phone did).
signal object_changed(kind: String, uid: int)

const BiomesScript = preload("res://scripts/world/biomes.gd")
const PropScript = preload("res://scripts/world/prop.gd")
const GateScript = preload("res://scripts/world/exit_gate.gd")
const LocationScript = preload("res://scripts/world/location.gd")
const SlimeScript = preload("res://scripts/world/slime.gd")
const PlantScript = preload("res://scripts/world/plant.gd")
const MerchantScript = preload("res://scripts/world/merchant_camp.gd")
const NpcScript = preload("res://scripts/world/npc.gd")
const BuildingScript = preload("res://scripts/world/building.gd")
const GameData = preload("res://scripts/character/game_data.gd")
## How long (in real seconds) things stay gone before they come back. 0 = never.
const SLIME_RESPAWN := 1200.0
const PLANT_RESPAWN := 600.0
const TREE_RESPAWN := 0.0
const PLANT_DENSITY := 0.007
const DECOR_DENSITY := 0.07
const DECOR_VARIANTS := 8

const TILE := 32
const WATER := 0
const SHORE := 1
const GROUND := 2
const NEIGHBORS4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
# Where each kind of tile starts in the generated tile atlas, and how many variants it has.
const ATLAS_START := [0, 2, 5]
const ATLAS_COUNT := [2, 3, 4]

## The island's data (see world_gen.gd). Set before adding to the scene.
var spec: Dictionary = {}
var cols := 0
var rows := 0
var gen_ms := 0
var prop_count := 0
var enemy_count := 0
var plant_count := 0
## What has changed on this island so far (set by the world before generating; a
## reference to the dictionary that gets saved). Keys: killed, chopped, harvested,
## merchant, seen.
var state: Dictionary = {}
## The current time in seconds, to tell whether things have come back yet.
var world_now := 0.0
## Whose map to uncover (the player's character id).
var character_id := ""
## The exit the player arrives by (-1 for the island centre).
var arrival_exit := -1
## The chance that a travelling merchant is camping here (1.0 forces one).
var merchant_chance := 0.4
var merchant_tile := Vector2i(-1, -1)
var merchant_is_new := false
## A guest in somebody else's world: enemies come from the host, nothing is rolled here.
var client_mode := false
var _applying_remote := false

var _grid := PackedByteArray()
var _rng := RandomNumberGenerator.new()
var _biome: Dictionary = {}
var _tile_layer: TileMapLayer
var _entities: Node2D
var _gate_tiles: Dictionary = {}
var _spawn_tiles: Dictionary = {}
var _reserved: Array = []
var _center_spawn := Vector2i.ZERO
var _location_tiles: Array = []
var _decor_layer: TileMapLayer
var _variety_rng := RandomNumberGenerator.new()
var _prop_tiles := {}
var _seen := PackedByteArray()
var _floor_layer: Node2D
var _roof_layer: Node2D
var _village_rects: Array = []


func _init() -> void:
	_tile_layer = TileMapLayer.new()
	_tile_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_tile_layer)
	# Small ground details (grass tufts, pebbles, flowers) lie on top of the ground.
	_decor_layer = TileMapLayer.new()
	_decor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_decor_layer)
	# The floors of buildings lie on the ground, below every character.
	_floor_layer = Node2D.new()
	add_child(_floor_layer)
	# Characters and props live here so they are drawn in y-order.
	_entities = Node2D.new()
	_entities.y_sort_enabled = true
	add_child(_entities)
	# Roofs are above everything and fade out when someone is inside.
	_roof_layer = Node2D.new()
	_roof_layer.z_index = 30
	add_child(_roof_layer)


# --- Public ---------------------------------------------------------------


func generate() -> void:
	var started := Time.get_ticks_msec()
	cols = int(spec["cols"])
	rows = int(spec["rows"])
	_biome = BiomesScript.get_biome(str(spec["biome"]))
	_rng.seed = int(spec["seed"])
	# Separate random streams for the decoration, so adding or changing it never
	# moves the trees, enemies and places that were already generated.
	_variety_rng.seed = int(spec["seed"]) + 13
	if world_now <= 0.0:
		world_now = Time.get_unix_time_from_system()
	_make_land()
	_build_tiles()
	_build_decor()
	_build_coast_collision()
	_choose_center_spawn()
	_place_exits()
	_place_locations()
	_scatter_props()
	_scatter_logs()
	_place_plants()
	_place_enemies()
	_maybe_place_merchant()
	_restore_seen()
	gen_ms = Time.get_ticks_msec() - started


func add_entity(node: Node2D) -> void:
	_entities.add_child(node)


func remove_entity(node: Node2D) -> void:
	_entities.remove_child(node)


func bounds() -> Rect2:
	return Rect2(0, 0, cols * TILE, rows * TILE)


## Snaps a position to the 2-unit art-pixel grid, so everything lines up with the
## pixel art (characters, props and tiles all use 2x2-unit art pixels).
func _snap(position_in_world: Vector2) -> Vector2:
	return (position_in_world / 2.0).round() * 2.0


func tile_center(tile: Vector2i) -> Vector2:
	return _snap(Vector2((tile.x + 0.5) * TILE, (tile.y + 0.9) * TILE))


func spawn_for_exit(exit_id: int) -> Vector2:
	if _spawn_tiles.has(exit_id):
		return tile_center(_spawn_tiles[exit_id])
	return tile_center(_center_spawn)


func spawn_tile(exit_id: int) -> Vector2i:
	return _spawn_tiles.get(exit_id, _center_spawn)


func gate_tile(exit_id: int) -> Vector2i:
	return _gate_tiles.get(exit_id, Vector2i(-1, -1))


func location_tiles() -> Array:
	return _location_tiles


func nearest_location(pos: Vector2, radius: float) -> Node2D:
	return nearest_in_group("locations", pos, radius)


## The closest node of a group (such as "plants" or "merchants") within `radius`.
func nearest_in_group(group_name: String, pos: Vector2, radius: float) -> Node2D:
	var best: Node2D = null
	var best_distance := radius
	for node in get_tree().get_nodes_in_group(group_name):
		var distance: float = node.global_position.distance_to(pos)
		if distance < best_distance:
			best_distance = distance
			best = node
	return best


## True if one can walk from tile a to tile b over land.
func is_reachable(a: Vector2i, b: Vector2i) -> bool:
	if not _is_land(a.x, a.y) or not _is_land(b.x, b.y):
		return false
	var seen := {}
	var stack: Array = [a]
	seen[a] = true
	while not stack.is_empty():
		var current: Vector2i = stack.pop_back()
		if current == b:
			return true
		for offset in NEIGHBORS4:
			var next: Vector2i = current + offset
			if not seen.has(next) and _is_land(next.x, next.y):
				seen[next] = true
				stack.append(next)
	return false


# --- Grid helpers ----------------------------------------------------------


func _idx(x: int, y: int) -> int:
	return y * cols + x


func _in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < cols and y < rows


func _kind(x: int, y: int) -> int:
	return _grid[_idx(x, y)] if _in_bounds(x, y) else WATER


func _is_land(x: int, y: int) -> bool:
	return _kind(x, y) != WATER


## True if every tile within `radius` of (x, y) is land.
func _interior(x: int, y: int, radius: int) -> bool:
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if not _is_land(x + dx, y + dy):
				return false
	return true


func _near_reserved(tile: Vector2i, distance: float) -> bool:
	for center in _reserved:
		if Vector2(tile).distance_to(Vector2(center)) < distance:
			return true
	return false


# --- Generation steps ------------------------------------------------------


@warning_ignore("integer_division")
func _make_land() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = int(spec["seed"])
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 4.0 / float(maxi(cols, rows))
	noise.fractal_octaves = 3

	var total := cols * rows
	var land := PackedByteArray()
	land.resize(total)
	var cx := (cols - 1) * 0.5
	var cy := (rows - 1) * 0.5
	for y in rows:
		for x in cols:
			var dx := (x - cx) / (cols * 0.5)
			var dy := (y - cy) / (rows * 0.5)
			var d := sqrt(dx * dx + dy * dy)
			var s := 1.0 - pow(d, 1.8)
			var n := noise.get_noise_2d(x, y)
			var inside := x > 1 and y > 1 and x < cols - 2 and y < rows - 2
			if inside and s + n * 0.40 > 0.22:
				land[_idx(x, y)] = 1

	# Keep only the largest connected piece of land, so nothing is cut off.
	var component := PackedInt32Array()
	component.resize(total)
	component.fill(-1)
	var sizes: Array = []
	var stack: Array = []
	for start in total:
		if land[start] == 0 or component[start] != -1:
			continue
		var id := sizes.size()
		var count := 0
		component[start] = id
		stack.append(start)
		while not stack.is_empty():
			var current: int = stack.pop_back()
			count += 1
			var x := current % cols
			var y := current / cols
			for offset in NEIGHBORS4:
				var nx: int = x + offset.x
				var ny: int = y + offset.y
				if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
					continue
				var next := ny * cols + nx
				if land[next] == 1 and component[next] == -1:
					component[next] = id
					stack.append(next)
		sizes.append(count)
	var best := 0
	for i in sizes.size():
		if sizes[i] > sizes[best]:
			best = i

	_grid.resize(total)
	_grid.fill(WATER)
	for i in total:
		if component[i] == best and sizes.size() > 0:
			_grid[i] = GROUND
	# Land tiles that touch water become shore.
	for y in rows:
		for x in cols:
			if _grid[_idx(x, y)] != GROUND:
				continue
			for offset in NEIGHBORS4:
				if _kind(x + offset.x, y + offset.y) == WATER:
					_grid[_idx(x, y)] = SHORE
					break


func _make_tileset() -> TileSet:
	var colors: Array = []
	colors.append_array(_biome["water"])
	colors.append_array(_biome["shore"])
	colors.append_array(_biome["ground"])
	var image := Image.create(TILE * colors.size(), TILE, false, Image.FORMAT_RGBA8)
	var texture_rng := RandomNumberGenerator.new()
	texture_rng.seed = 99
	for i in colors.size():
		var base: Color = colors[i]
		# Blocks of 2x2 units: the same pixel size as the character art.
		for by in 16:
			for bx in 16:
				var shade := 0.95 + texture_rng.randf() * 0.10
				var block := Color(base.r * shade, base.g * shade, base.b * shade, 1.0)
				image.fill_rect(Rect2i(i * TILE + bx * 2, by * 2, 2, 2), block)
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(image)
	source.texture_region_size = Vector2i(TILE, TILE)
	for i in colors.size():
		source.create_tile(Vector2i(i, 0))
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(TILE, TILE)
	tileset.add_source(source, 0)
	return tileset


func _build_tiles() -> void:
	_tile_layer.tile_set = _make_tileset()
	for y in rows:
		for x in cols:
			var kind := _kind(x, y)
			var variant: int = _rng.randi() % int(ATLAS_COUNT[kind])
			_tile_layer.set_cell(Vector2i(x, y), 0, Vector2i(int(ATLAS_START[kind]) + variant, 0))


## Water tiles next to land are solid, which keeps the player on the island.
func _is_coast_water(x: int, y: int) -> bool:
	if _kind(x, y) != WATER:
		return false
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if _is_land(x + dx, y + dy):
				return true
	return false


func _build_coast_collision() -> void:
	var body := StaticBody2D.new()
	for y in rows:
		var x := 0
		while x < cols:
			if _is_coast_water(x, y):
				var start := x
				while x < cols and _is_coast_water(x, y):
					x += 1
				var shape := CollisionShape2D.new()
				var rect := RectangleShape2D.new()
				rect.size = Vector2((x - start) * TILE, TILE)
				shape.shape = rect
				shape.position = Vector2((start + x) * 0.5 * TILE, (y + 0.5) * TILE)
				body.add_child(shape)
			else:
				x += 1
	add_child(body)


## The nearest ground tile to `target`, searching outwards.
func _nearest_ground(target: Vector2i) -> Vector2i:
	for radius in range(0, 12):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				if _kind(target.x + dx, target.y + dy) == GROUND:
					return Vector2i(target.x + dx, target.y + dy)
	return target


@warning_ignore("integer_division")
func _choose_center_spawn() -> void:
	_center_spawn = _nearest_ground(Vector2i(cols / 2, rows / 2))
	_reserved.append(_center_spawn)


func _place_exits() -> void:
	var center := Vector2(cols * 0.5, rows * 0.5)
	var shore: Array = []
	for y in rows:
		for x in cols:
			if _kind(x, y) == SHORE:
				shore.append(Vector2i(x, y))
	shore.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool:
			return (Vector2(a) - center).angle() < (Vector2(b) - center).angle()
	)
	var exits: Array = spec["exits"]
	var placed: Array = []
	for i in exits.size():
		var info: Dictionary = exits[i]
		# Spread the exits evenly around the coast.
		var wanted := int(float(shore.size()) * (float(i) + 0.5) / float(exits.size()))
		var chosen := Vector2i(-1, -1)
		for step in range(0, shore.size()):
			var candidate: Vector2i = shore[(wanted + step) % shore.size()]
			var inward := Vector2(candidate) + (center - Vector2(candidate)).normalized() * 3.0
			var inward_tile := Vector2i(int(inward.x), int(inward.y))
			var too_close := false
			for other in placed:
				if Vector2(candidate).distance_to(Vector2(other)) < 8.0:
					too_close = true
			if not too_close and _kind(inward_tile.x, inward_tile.y) == GROUND:
				chosen = candidate
				break
		if chosen == Vector2i(-1, -1):
			continue
		placed.append(chosen)
		var inward_target := Vector2(chosen) + (center - Vector2(chosen)).normalized() * 3.0
		var arrival := _nearest_ground(Vector2i(int(inward_target.x), int(inward_target.y)))
		_gate_tiles[int(info["id"])] = chosen
		_spawn_tiles[int(info["id"])] = arrival
		_reserved.append(chosen)
		_reserved.append(arrival)
		var gate = GateScript.new()
		gate.info = info
		gate.position = tile_center(chosen)
		gate.facing = _water_facing(chosen, center)
		gate.entered.connect(_on_gate_entered)
		_entities.add_child(gate)


## Which way a pier at this shore tile should reach: toward open water, preferring
## the direction away from the middle of the island.
func _water_facing(tile: Vector2i, center: Vector2) -> String:
	var outward := Vector2(tile) - center
	var options: Array = [["e", Vector2(1, 0)], ["w", Vector2(-1, 0)], ["s", Vector2(0, 1)], ["n", Vector2(0, -1)]]
	options.sort_custom(func(a: Array, b: Array) -> bool: return outward.dot(a[1]) > outward.dot(b[1]))
	for option in options:
		var step: Vector2 = option[1]
		var first := tile + Vector2i(step)
		var second := tile + Vector2i(step * 2.0)
		if _kind(first.x, first.y) == WATER and _kind(second.x, second.y) == WATER:
			return str(option[0])
	return str(options[0][0])


func _on_gate_entered(info: Dictionary) -> void:
	exit_entered.emit(info)


func _place_locations() -> void:
	var wanted: Array = spec["locations"]
	for entry in wanted:
		var is_village := str(entry[0]) == "village"
		var kinds: Array = entry[2] if entry.size() > 2 else []
		var placed := false
		# A village that does not fit anywhere is tried again with only its first building.
		for pass_number in 2:
			if pass_number == 1:
				if not is_village or kinds.size() < 2 or placed:
					break
				kinds = [kinds[0]]
			for attempt in 600:
				var x := _rng.randi_range(5, cols - 6)
				var y := _rng.randi_range(5, rows - 6)
				var tile := Vector2i(x, y)
				if is_village:
					if _kind(x, y) != GROUND or _near_reserved(tile, 12.0):
						continue
					if not _footprint_is_ground(_village_rect(tile_center(tile), kinds)):
						continue
				elif _kind(x, y) != GROUND or not _interior(x, y, 4) or _near_reserved(tile, 12.0):
					continue
				var location = LocationScript.new()
				location.kind = str(entry[0])
				location.display_name = str(entry[1])
				location.biome_id = str(spec["biome"])
				location.position = tile_center(tile)
				_reserved.append(tile)
				_location_tiles.append(tile)
				if is_village:
					location.label_y = -BuildingScript.footprint_height("inn") - 10.0
					_entities.add_child(location)
					_place_village(location, kinds)
				else:
					_entities.add_child(location)
				placed = true
				break
			if placed:
				break


## The area a village takes up (world units): its buildings in a row, a margin around.
func _village_rect(center: Vector2, kinds: Array) -> Rect2:
	var width := 0.0
	var height := 0.0
	for building_kind in kinds:
		width += BuildingScript.footprint_width(str(building_kind)) + 28.0
		height = maxf(height, BuildingScript.footprint_height(str(building_kind)))
	width -= 28.0
	return Rect2(center.x - width * 0.5 - 24.0, center.y - height - 24.0, width + 48.0, height + 56.0)


func _footprint_is_ground(rect: Rect2) -> bool:
	var x0 := int(rect.position.x / TILE)
	var x1 := int(rect.end.x / TILE)
	var y0 := int(rect.position.y / TILE)
	var y1 := int(rect.end.y / TILE)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if _kind(x, y) != GROUND:
				return false
	return true


func _in_village(tile: Vector2i) -> bool:
	var center := tile_center(tile)
	for rect in _village_rects:
		if (rect as Rect2).has_point(center):
			return true
	return false


## Builds the buildings of a village in a row, and the people inside them.
func _place_village(location: Node2D, kinds: Array) -> void:
	var rect := _village_rect(location.position, kinds)
	_village_rects.append(rect)
	var cursor := rect.position.x + 24.0
	var base_y := location.position.y
	var colors: Dictionary = _biome.get("building", {})
	var house_done := false
	for building_kind in kinds:
		var width := BuildingScript.footprint_width(str(building_kind))
		var building = BuildingScript.new()
		building.kind = str(building_kind)
		building.biome_id = str(spec["biome"])
		building.colors = colors
		building.position = _snap(Vector2(cursor + width * 0.5, base_y))
		add_child(building)
		building.build(_floor_layer, _entities, _roof_layer)
		_reserved.append(Vector2i(int(building.position.x / TILE), int(building.position.y / TILE)))
		cursor += width + 28.0
		if str(building_kind) == "house" and house_done:
			continue
		var person = NpcScript.new()
		var keepers: Dictionary = GameData.npcs().get("keepers", {})
		if str(building_kind) == "house":
			house_done = true
			var info: Dictionary = GameData.npcs().get(location.display_name, {})
			person.town = location.display_name
			person.display_name = str(info.get("name", "Villager"))
			person.sprite_id = str(info.get("sprite", "adventurer"))
			person.role = "tasks"
		else:
			var keeper: Dictionary = keepers.get(str(building_kind), {})
			person.town = location.display_name
			person.display_name = str(keeper.get("name", "Keeper"))
			person.sprite_id = str(keeper.get("sprite", "adventurer"))
			person.role = str(building_kind)
			person.data_id = "general_store" if str(building_kind) == "shop" else "inn"
		person.position = _snap(building.resident_spot())
		_entities.add_child(person)


## The person who gives tasks stands in front of the town.
func _place_town_npc(location: Node2D) -> void:
	var info: Dictionary = GameData.npcs().get(location.display_name, {})
	if info.is_empty():
		return
	var npc = NpcScript.new()
	npc.town = location.display_name
	npc.display_name = str(info.get("name", "Villager"))
	npc.sprite_id = str(info.get("sprite", "adventurer"))
	npc.position = _snap(location.position + Vector2(0, 26))
	_entities.add_child(npc)


## True if the thing with this id was removed and has not come back yet.
func _gone(stamps: Dictionary, uid: int, respawn_seconds: float) -> bool:
	var key := str(uid)
	if not stamps.has(key):
		return false
	if respawn_seconds <= 0.0:
		return true
	return world_now - float(stamps[key]) < respawn_seconds


func _state_dict(key: String) -> Dictionary:
	if not state.has(key):
		state[key] = {}
	return state[key]


func _scatter_props() -> void:
	var tree_density: float = float(_biome["tree_density"])
	var rock_density: float = float(_biome["rock_density"])
	var pine_share: float = float(_biome.get("pine_share", 0.3))
	var round_kind := str(_biome.get("tree_kind", "tree"))
	var tall_kind := str(_biome.get("tall_kind", "pine"))
	var chopped: Dictionary = _state_dict("chopped")
	for y in rows:
		for x in cols:
			if _kind(x, y) != GROUND:
				continue
			var roll := _rng.randf()
			if roll >= tree_density + rock_density:
				continue
			if not _interior(x, y, 1) or _near_reserved(Vector2i(x, y), 5.0) or _in_village(Vector2i(x, y)):
				continue
			var jitter := Vector2(_rng.randf_range(-8.0, 8.0), _rng.randf_range(-6.0, 6.0))
			var prop_kind := "rock"
			if roll < tree_density:
				prop_kind = tall_kind if _variety_rng.randf() < pine_share else round_kind
			else:
				var pick := _variety_rng.randf()
				prop_kind = "rock" if pick < 0.5 else ("rock2" if pick < 0.8 else "rock3")
			var uid := y * cols + x
			_prop_tiles[uid] = true
			var is_stump := PropScript.HEALTH.has(prop_kind) and _gone(chopped, uid, TREE_RESPAWN)
			var prop = PropScript.new()
			prop.kind = "stump" if is_stump else prop_kind
			prop.uid = uid
			prop.biome_id = str(spec["biome"])
			prop.position = _snap(Vector2((x + 0.5) * TILE, (y + 1) * TILE - 4) + jitter)
			prop.felled.connect(_on_prop_felled)
			_entities.add_child(prop)
			prop_count += 1


func _on_prop_felled(uid: int) -> void:
	if not client_mode:
		_state_dict("chopped")[str(uid)] = world_now
		state_changed.emit()
	if not _applying_remote:
		object_changed.emit("tree", uid)


## Does here what the other player did on their phone (a chopped tree, a picked plant).
func apply_remote_object(kind: String, uid: int) -> void:
	_applying_remote = true
	if kind == "tree":
		for node in get_tree().get_nodes_in_group("destructibles"):
			if int(node.uid) == uid:
				node.take_damage(9999, Vector2.RIGHT)
				break
	elif kind == "plant":
		for node in get_tree().get_nodes_in_group("plants"):
			if int(node.uid) == uid:
				node.harvest()
				break
	_applying_remote = false


## Fallen logs here and there.
func _scatter_logs() -> void:
	var density: float = float(_biome.get("log_density", 0.0015))
	for y in rows:
		for x in cols:
			if _kind(x, y) != GROUND or _variety_rng.randf() >= density:
				continue
			var uid := y * cols + x
			if _prop_tiles.has(uid) or not _interior(x, y, 1) or _near_reserved(Vector2i(x, y), 5.0) or _in_village(Vector2i(x, y)):
				continue
			_prop_tiles[uid] = true
			var log_prop = PropScript.new()
			log_prop.kind = "log"
			log_prop.biome_id = str(spec["biome"])
			log_prop.position = _snap(Vector2((x + 0.5) * TILE, (y + 1) * TILE - 4))
			_entities.add_child(log_prop)
			prop_count += 1


## Small ground details on a second tile layer: cheap, no collision.
func _build_decor() -> void:
	var path := "res://assets/world/decor_%s.png" % str(spec["biome"])
	if not ResourceLoader.exists(path):
		return
	var source := TileSetAtlasSource.new()
	source.texture = load(path)
	source.texture_region_size = Vector2i(TILE, TILE)
	for i in DECOR_VARIANTS:
		source.create_tile(Vector2i(i, 0))
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(TILE, TILE)
	tileset.add_source(source, 0)
	_decor_layer.tile_set = tileset
	var decor_rng := RandomNumberGenerator.new()
	decor_rng.seed = int(spec["seed"]) + 29
	for y in rows:
		for x in cols:
			if _kind(x, y) == GROUND and decor_rng.randf() < DECOR_DENSITY:
				_decor_layer.set_cell(Vector2i(x, y), 0, Vector2i(decor_rng.randi() % DECOR_VARIANTS, 0))


## Herbs, mushrooms and berries that can be picked up.
func _place_plants() -> void:
	var kinds: Array = _biome.get("plants", [])
	if kinds.is_empty():
		return
	var plant_rng := RandomNumberGenerator.new()
	plant_rng.seed = int(spec["seed"]) + 7
	var picked: Dictionary = _state_dict("harvested")
	for y in rows:
		for x in cols:
			if _kind(x, y) != GROUND or plant_rng.randf() >= PLANT_DENSITY:
				continue
			var kind_index := plant_rng.randi() % kinds.size()
			var jitter := Vector2(plant_rng.randf_range(-6.0, 6.0), plant_rng.randf_range(-4.0, 4.0))
			var uid := y * cols + x
			if _prop_tiles.has(uid) or not _interior(x, y, 1) or _near_reserved(Vector2i(x, y), 4.0) or _in_village(Vector2i(x, y)):
				continue
			if _gone(picked, uid, PLANT_RESPAWN):
				continue
			var plant = PlantScript.new()
			plant.plant_id = str(kinds[kind_index])
			plant.uid = uid
			plant.position = _snap(Vector2((x + 0.5) * TILE, (y + 0.8) * TILE) + jitter)
			plant.harvested.connect(_on_plant_harvested)
			_entities.add_child(plant)
			plant_count += 1


func _on_plant_harvested(plant: Node2D) -> void:
	if not client_mode:
		_state_dict("harvested")[str(plant.uid)] = world_now
		state_changed.emit()
	if not _applying_remote:
		object_changed.emit("plant", int(plant.uid))


## Scatters slimes over the island, well away from the start, the exits and the
## locations (so arriving is always safe).
func _place_enemies() -> void:
	var wanted := maxi(3, int(float(cols * rows) / 700.0))
	var killed: Dictionary = _state_dict("killed")
	var placed := 0
	for attempt in wanted * 40:
		if placed >= wanted:
			break
		var x := _rng.randi_range(4, cols - 5)
		var y := _rng.randi_range(4, rows - 5)
		var tile := Vector2i(x, y)
		if _kind(x, y) != GROUND or not _interior(x, y, 1) or _near_reserved(tile, 10.0):
			continue
		var uid := placed
		placed += 1
		if _gone(killed, uid, SLIME_RESPAWN) or client_mode:
			continue
		var slime = SlimeScript.new()
		slime.uid = uid
		# On snow islands about half of the slimes are the stronger frost kind;
		# the desert belongs to the scorpions.
		if str(spec["biome"]) == "snow" and uid % 2 == 0:
			slime.variant = "frost"
		elif str(spec["biome"]) == "desert":
			slime.variant = "scorpion"
		slime.position = tile_center(tile)
		slime.died.connect(_on_enemy_died)
		_entities.add_child(slime)
		enemy_count += 1


func _on_enemy_died(enemy: Node2D) -> void:
	_state_dict("killed")[str(enemy.uid)] = world_now
	state_changed.emit()
	enemy_died.emit(enemy)


# --- The travelling merchant (a random event) --------------------------------


## Sometimes a merchant camps on the island for a while. Once one has appeared it
## stays (also when you leave and come back) until its time is up.
func _maybe_place_merchant() -> void:
	var record: Dictionary = _state_dict("merchant")
	var present := record.has("tile") and world_now < float(record.get("expires", 0.0))
	if not present:
		if client_mode:
			return
		if world_now < float(record.get("next_roll", 0.0)) and merchant_chance < 1.0:
			return
		var chance := RandomNumberGenerator.new()
		chance.randomize()
		if chance.randf() >= merchant_chance:
			record["next_roll"] = world_now + 90.0
			return
		var chosen := _pick_merchant_tile(chance)
		if chosen.x < 0:
			return
		record = {"tile": chosen.y * cols + chosen.x, "expires": world_now + 900.0, "next_roll": world_now + 2400.0}
		state["merchant"] = record
		merchant_is_new = true
		state_changed.emit()
	var index := int(record["tile"])
	var tile := Vector2i(index % cols, int(float(index) / float(cols)))
	var camp = MerchantScript.new()
	camp.position = tile_center(tile)
	_clear_area(camp.position, Vector2(130, 70))
	_entities.add_child(camp)
	merchant_tile = tile
	_reserved.append(tile)


## A spot a short walk from where the player arrives.
func _pick_merchant_tile(chance: RandomNumberGenerator) -> Vector2i:
	var anchor: Vector2i = spawn_tile(arrival_exit)
	for attempt in 400:
		var near := attempt < 250
		var distance := chance.randf_range(11.0, 22.0) if near else chance.randf_range(5.0, 34.0)
		var angle := chance.randf() * TAU
		var tile := anchor + Vector2i(roundi(cos(angle) * distance), roundi(sin(angle) * distance))
		if not _in_bounds(tile.x, tile.y) or _kind(tile.x, tile.y) != GROUND:
			continue
		if not _interior(tile.x, tile.y, 4) or _near_reserved(tile, 8.0):
			continue
		return tile
	return Vector2i(-1, -1)


## Removes props, plants and enemies from the ground where a camp is going to stand.
func _clear_area(center: Vector2, half_size: Vector2) -> void:
	for child in _entities.get_children():
		if not child is Node2D:
			continue
		var offset: Vector2 = (child as Node2D).position - center
		if absf(offset.x) < half_size.x and absf(offset.y) < half_size.y:
			if child.is_in_group("players") or child is Area2D:
				continue
			child.queue_free()


# --- What the player has seen (for the map) ----------------------------------


## Marks every tile inside the given area (around the player, as large as the
## screen) as seen. Returns true if something new was uncovered.
func reveal_around(center: Vector2, half_extent: Vector2) -> bool:
	if _seen.size() != cols * rows:
		_seen.resize(cols * rows)
	var x0 := maxi(0, int((center.x - half_extent.x) / TILE))
	var x1 := mini(cols - 1, int((center.x + half_extent.x) / TILE))
	var y0 := maxi(0, int((center.y - half_extent.y) / TILE))
	var y1 := mini(rows - 1, int((center.y + half_extent.y) / TILE))
	var changed := false
	for y in range(y0, y1 + 1):
		var base := y * cols
		for x in range(x0, x1 + 1):
			if _seen[base + x] == 0:
				_seen[base + x] = 1
				changed = true
	return changed


func is_seen(tile: Vector2i) -> bool:
	return _in_bounds(tile.x, tile.y) and _seen.size() == cols * rows and _seen[_idx(tile.x, tile.y)] == 1


## Stores the uncovered part of the map in the island's saved state.
func save_seen() -> void:
	if _seen.size() != cols * rows or character_id == "":
		return
	var bytes := PackedByteArray()
	bytes.resize((cols * rows + 7) >> 3)
	for i in _seen.size():
		if _seen[i] == 1:
			bytes[i >> 3] = bytes[i >> 3] | (1 << (i & 7))
	_state_dict("seen")[character_id] = Marshalls.raw_to_base64(bytes)
	state_changed.emit()


func _restore_seen() -> void:
	_seen.resize(cols * rows)
	_seen.fill(0)
	var saved: Dictionary = _state_dict("seen")
	if character_id == "" or not saved.has(character_id):
		return
	var bytes := Marshalls.base64_to_raw(str(saved[character_id]))
	for i in _seen.size():
		if (i >> 3) < bytes.size() and (bytes[i >> 3] & (1 << (i & 7))) != 0:
			_seen[i] = 1


## A small picture of the island: one pixel per tile, only where the player has been.
func map_image() -> Image:
	var image := Image.create(cols, rows, false, Image.FORMAT_RGBA8)
	var hidden := Color(0.05, 0.04, 0.06, 1.0)
	var water: Color = (_biome["water"] as Array)[0]
	var shore: Color = (_biome["shore"] as Array)[0]
	var ground: Color = (_biome["ground"] as Array)[0]
	image.fill(hidden)
	for y in rows:
		for x in cols:
			if _seen.size() != cols * rows or _seen[_idx(x, y)] == 0:
				continue
			var kind := _kind(x, y)
			image.set_pixel(x, y, water.darkened(0.25) if kind == WATER else (shore if kind == SHORE else ground.darkened(0.12)))
	return image


## Things to show on the map: exits, places and the merchant, each with whether
## the player has seen that spot yet.
func map_markers() -> Array:
	var markers: Array = []
	for exit_info in spec["exits"]:
		var tile: Vector2i = gate_tile(int(exit_info["id"]))
		if tile.x >= 0:
			markers.append({"kind": "exit", "tile": tile, "label": "Dock", "seen": is_seen(tile)})
	for node in get_tree().get_nodes_in_group("locations"):
		var location_tile := Vector2i(int(node.position.x / TILE), int(node.position.y / TILE))
		markers.append({"kind": str(node.kind), "tile": location_tile, "label": str(node.display_name), "seen": is_seen(location_tile)})
	if merchant_tile.x >= 0:
		markers.append({"kind": "merchant", "tile": merchant_tile, "label": "Merchant", "seen": is_seen(merchant_tile)})
	return markers
