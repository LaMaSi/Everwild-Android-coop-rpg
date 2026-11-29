extends Node2D
## A test chunk: one scrollable area of the world (grass, a road, trees,
## rocks, and the five placeholder characters standing around).
##
## The layout is generated from a fixed seed, so it is identical every run.
## Later, chunks will be loaded from saved region data in the same shape.

const PropScript = preload("res://scripts/world/prop.gd")

const TILE := 32
const COLS := 40
const ROWS := 32
const SEED := 1234

var _entities: Node2D


func _init() -> void:
	# All characters and props live here so they are drawn in y-order.
	_entities = Node2D.new()
	_entities.y_sort_enabled = true
	add_child(_entities)


func _ready() -> void:
	_build_border_collision()
	_scatter_props()
	_place_characters()


func add_entity(node: Node2D) -> void:
	_entities.add_child(node)


func bounds() -> Rect2:
	return Rect2(0, 0, COLS * TILE, ROWS * TILE)


func spawn_point() -> Vector2:
	return Vector2(COLS * TILE * 0.5, ROWS * TILE * 0.5 + 48)


func _is_border(x: int, y: int) -> bool:
	return x == 0 or y == 0 or x == COLS - 1 or y == ROWS - 1


func _is_road(x: int, y: int) -> bool:
	var mid_row := int(ROWS * 0.5)
	var mid_col := int(COLS * 0.5)
	return abs(y - mid_row) <= 1 or abs(x - mid_col) <= 1


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var greens := [Color(0.30, 0.55, 0.28), Color(0.33, 0.58, 0.30), Color(0.28, 0.51, 0.26)]
	var dirts := [Color(0.62, 0.50, 0.34), Color(0.58, 0.46, 0.31)]
	for y in ROWS:
		for x in COLS:
			var color: Color
			if _is_border(x, y):
				color = Color(0.12, 0.28, 0.14)
			elif _is_road(x, y):
				color = dirts[rng.randi() % 2]
			else:
				color = greens[rng.randi() % 3]
			draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), color)


func _build_border_collision() -> void:
	var wall := StaticBody2D.new()
	var w := float(COLS * TILE)
	var h := float(ROWS * TILE)
	for rect in [
		Rect2(0, 0, w, TILE),
		Rect2(0, h - TILE, w, TILE),
		Rect2(0, 0, TILE, h),
		Rect2(w - TILE, 0, TILE, h),
	]:
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		shape.position = rect.position + rect.size * 0.5
		wall.add_child(shape)
	add_child(wall)


func _scatter_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 1
	var spawn_tile := Vector2(COLS * 0.5, ROWS * 0.5 + 1.5)
	var placed := 0
	var attempts := 0
	while placed < 70 and attempts < 1000:
		attempts += 1
		var x := rng.randi_range(2, COLS - 3)
		var y := rng.randi_range(2, ROWS - 3)
		if _is_road(x, y) or Vector2(x, y).distance_to(spawn_tile) < 5.0:
			continue
		var prop = PropScript.new()
		prop.kind = "tree" if rng.randf() < 0.7 else "rock"
		prop.position = Vector2(x * TILE + TILE * 0.5, (y + 1) * TILE - 2)
		_entities.add_child(prop)
		placed += 1


func _place_characters() -> void:
	var ids := ["long_hair", "wizard", "demon", "werewolf"]
	var center := spawn_point()
	for i in ids.size():
		var npc = PropScript.new()
		npc.kind = "npc"
		npc.sprite_id = ids[i]
		npc.position = center + Vector2(-84 + i * 56, -70)
		_entities.add_child(npc)
