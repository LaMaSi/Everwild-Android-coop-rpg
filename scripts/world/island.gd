extends Node2D
## One island: generated from its seed the first time it is entered.
##
## Steps: land shape (noise inside an oval, largest piece kept) -> shore tiles ->
## tile map -> collision along the coast -> exits -> locations -> props.
## Everything is deterministic for a given seed. Only this island is loaded;
## travelling to another island frees this one.

signal exit_entered(info: Dictionary)
signal enemy_died(enemy: Node2D)

const BiomesScript = preload("res://scripts/world/biomes.gd")
const PropScript = preload("res://scripts/world/prop.gd")
const GateScript = preload("res://scripts/world/exit_gate.gd")
const LocationScript = preload("res://scripts/world/location.gd")
const SlimeScript = preload("res://scripts/world/slime.gd")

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


func _init() -> void:
	_tile_layer = TileMapLayer.new()
	_tile_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_tile_layer)
	# Characters and props live here so they are drawn in y-order.
	_entities = Node2D.new()
	_entities.y_sort_enabled = true
	add_child(_entities)


# --- Public ---------------------------------------------------------------


func generate() -> void:
	var started := Time.get_ticks_msec()
	cols = int(spec["cols"])
	rows = int(spec["rows"])
	_biome = BiomesScript.get_biome(str(spec["biome"]))
	_rng.seed = int(spec["seed"])
	_make_land()
	_build_tiles()
	_build_coast_collision()
	_choose_center_spawn()
	_place_exits()
	_place_locations()
	_scatter_props()
	_place_enemies()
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
	var best: Node2D = null
	var best_distance := radius
	for node in get_tree().get_nodes_in_group("locations"):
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
		gate.entered.connect(_on_gate_entered)
		_entities.add_child(gate)


func _on_gate_entered(info: Dictionary) -> void:
	exit_entered.emit(info)


func _place_locations() -> void:
	var wanted: Array = spec["locations"]
	for entry in wanted:
		for attempt in 600:
			var x := _rng.randi_range(5, cols - 6)
			var y := _rng.randi_range(5, rows - 6)
			var tile := Vector2i(x, y)
			if _kind(x, y) != GROUND or not _interior(x, y, 4):
				continue
			if _near_reserved(tile, 12.0):
				continue
			var location = LocationScript.new()
			location.kind = str(entry[0])
			location.display_name = str(entry[1])
			location.biome_id = str(spec["biome"])
			location.position = tile_center(tile)
			_entities.add_child(location)
			_reserved.append(tile)
			_location_tiles.append(tile)
			break


func _scatter_props() -> void:
	var tree_density: float = float(_biome["tree_density"])
	var rock_density: float = float(_biome["rock_density"])
	for y in rows:
		for x in cols:
			if _kind(x, y) != GROUND:
				continue
			var roll := _rng.randf()
			if roll >= tree_density + rock_density:
				continue
			if not _interior(x, y, 1) or _near_reserved(Vector2i(x, y), 5.0):
				continue
			var prop = PropScript.new()
			prop.kind = "tree" if roll < tree_density else "rock"
			prop.biome_id = str(spec["biome"])
			var jitter := Vector2(_rng.randf_range(-8.0, 8.0), _rng.randf_range(-6.0, 6.0))
			prop.position = _snap(Vector2((x + 0.5) * TILE, (y + 1) * TILE - 4) + jitter)
			_entities.add_child(prop)
			prop_count += 1


## Scatters slimes over the island, well away from the start, the exits and the
## locations (so arriving is always safe).
func _place_enemies() -> void:
	var wanted := maxi(3, int(float(cols * rows) / 700.0))
	var placed := 0
	for attempt in wanted * 40:
		if placed >= wanted:
			break
		var x := _rng.randi_range(4, cols - 5)
		var y := _rng.randi_range(4, rows - 5)
		var tile := Vector2i(x, y)
		if _kind(x, y) != GROUND or not _interior(x, y, 1) or _near_reserved(tile, 10.0):
			continue
		var slime = SlimeScript.new()
		slime.position = tile_center(tile)
		slime.died.connect(_on_enemy_died)
		_entities.add_child(slime)
		placed += 1
	enemy_count = placed


func _on_enemy_died(enemy: Node2D) -> void:
	enemy_died.emit(enemy)
