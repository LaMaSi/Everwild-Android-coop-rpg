extends Node2D
## A building on the overworld that can be entered. From outside you see a roof and
## the front wall with a door; when a player steps inside the roof fades away and the
## room underneath shows (floor, furniture, the person who lives or works there).
##
## The node's position is the middle of the front wall's base. Its parts are added
## to the island's layers so they sort correctly with the characters:
##   floor layer    floor, back wall, side walls (always below the characters)
##   entities       front wall, furniture, people (sorted by their own y)
##   roof layer     the roof (above everything, fades out when someone is inside)

const FurnitureScript = preload("res://scripts/world/furniture.gd")
const WALL := 6.0
const FACE := 16.0
const DOOR := 28.0
const OVERHANG := 6.0
const ROOF_RISE := 12.0
const INSIDE_FRONT := 6.0

## "house", "shop" or "inn".
var kind := "house"
var biome_id := "grass"
var colors: Dictionary = {}

var _floor: Node2D
var _front: Node2D
var _roof: Node2D
var _front_height := FACE
var _inside := false
var _roof_tween: Tween


## The floor area of a kind of building (width, depth), in world units.
static func interior_size(building_kind: String) -> Vector2:
	match building_kind:
		"shop":
			return Vector2(128, 72)
		"inn":
			return Vector2(160, 88)
	return Vector2(112, 72)


## How wide the whole building is (walls and roof edge included).
static func footprint_width(building_kind: String) -> float:
	return interior_size(building_kind).x + 2.0 * (WALL + OVERHANG)


## How far up from the base the building reaches (roof included).
static func footprint_height(building_kind: String) -> float:
	return interior_size(building_kind).y + WALL + FACE + ROOF_RISE


func _size() -> Vector2:
	return interior_size(kind)


## y of the top edge of the floor (negative: it is above the base).
func _top() -> float:
	return -(_size().y + WALL)


## The area where a player counts as "inside" (global coordinates), a little
## larger at the bottom so the roof fades as soon as they reach the door.
func inside_rect() -> Rect2:
	var size := _size()
	return Rect2(global_position + Vector2(-size.x * 0.5, _top() - 8.0), Vector2(size.x, size.y + WALL + 14.0))


## Where the person of the building stands (global).
func resident_spot() -> Vector2:
	var size := _size()
	match kind:
		"shop":
			return global_position + Vector2(0, _top() + 16.0)
		"inn":
			return global_position + Vector2(-size.x * 0.5 + 40.0, _top() + 16.0)
	return global_position + Vector2(10.0, _top() + 30.0)


## Builds all parts. Call after setting position, kind and the biome colours.
func build(floor_layer: Node2D, entities: Node2D, roof_layer: Node2D) -> void:
	var size := _size()
	var top := _top()

	_floor = Node2D.new()
	_floor.position = position
	_floor.draw.connect(_draw_floor.bind(_floor))
	floor_layer.add_child(_floor)

	_front = Node2D.new()
	_front.position = position
	_front.draw.connect(_draw_front.bind(_front))
	entities.add_child(_front)

	_roof = Node2D.new()
	_roof.position = position
	_roof.draw.connect(_draw_roof.bind(_roof))
	roof_layer.add_child(_roof)

	# Solid walls (not drawn: the pictures above are).
	var body := StaticBody2D.new()
	body.position = position
	var half := size.x * 0.5
	for rect in [
		Rect2(-half - WALL, top - 8.0, size.x + 2.0 * WALL, 8.0),
		Rect2(-half - WALL, top - 8.0, WALL, -top + 8.0),
		Rect2(half, top - 8.0, WALL, -top + 8.0),
		Rect2(-half - WALL, -8.0, half + WALL - DOOR * 0.5, 8.0),
		Rect2(DOOR * 0.5, -8.0, half + WALL - DOOR * 0.5, 8.0),
	]:
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = (rect as Rect2).size
		shape.shape = box
		shape.position = (rect as Rect2).position + (rect as Rect2).size * 0.5
		body.add_child(shape)
	entities.add_child(body)

	for piece in _furniture_list():
		var furniture := FurnitureScript.new()
		furniture.kind = str(piece[0])
		furniture.biome_id = biome_id
		furniture.position = position + (piece[1] as Vector2)
		entities.add_child(furniture)


## What stands in the room: [kind, position relative to the building's base].
func _furniture_list() -> Array:
	var size := _size()
	var top := _top()
	var half := size.x * 0.5
	match kind:
		"shop":
			return [["counter", Vector2(0, top + 30.0)], ["barrel", Vector2(-half + 16.0, top + 26.0)], ["barrel", Vector2(half - 16.0, top + 26.0)], ["crate", Vector2(half - 18.0, top + 56.0)]]
		"inn":
			return [
				["counter", Vector2(-half + 40.0, top + 30.0)],
				["barrel", Vector2(-half + 12.0, top + 62.0)],
				["table", Vector2(24.0, top + 40.0)],
				["table", Vector2(half - 34.0, top + 66.0)],
				["table", Vector2(half - 34.0, top + 30.0)],
			]
	return [["bed", Vector2(-half + 18.0, top + 38.0)], ["table", Vector2(half - 28.0, top + 48.0)]]


func _process(_delta: float) -> void:
	var someone := false
	for node in get_tree().get_nodes_in_group("players"):
		# Only the player on this phone (the other player's stand-in has no attack()).
		if node.has_method("attack") and inside_rect().has_point((node as Node2D).global_position):
			someone = true
			break
	if someone != _inside:
		_inside = someone
		_front_height = INSIDE_FRONT if _inside else FACE
		_front.queue_redraw()
		if _roof_tween != null:
			_roof_tween.kill()
		_roof_tween = create_tween()
		_roof_tween.tween_property(_roof, "modulate:a", 0.0 if _inside else 1.0, 0.25)


# --- Drawing ----------------------------------------------------------------


func _wall_color() -> Color:
	return colors.get("wall", Color(0.45, 0.30, 0.18))


func _edge_color() -> Color:
	return _wall_color().darkened(0.6)


## A filled rectangle with a one-unit dark edge (two for a bolder look).
func _boxed(canvas: Node2D, rect: Rect2, fill: Color) -> void:
	canvas.draw_rect(rect.grow(2.0), _edge_color())
	canvas.draw_rect(rect, fill)


func _draw_floor(canvas: Node2D) -> void:
	var size := _size()
	var top := _top()
	var half := size.x * 0.5
	var wall := _wall_color()
	# the walls as seen from above: one block, the floor is laid on top
	_boxed(canvas, Rect2(-half - WALL, top - FACE, size.x + 2.0 * WALL, FACE - top), wall)
	canvas.draw_rect(Rect2(-half - WALL, top - FACE, size.x + 2.0 * WALL, 4.0), wall.lightened(0.18))
	for x in range(int(-half - WALL) + 8, int(half + WALL), 8):
		canvas.draw_rect(Rect2(x, top - FACE + 4.0, 2.0, FACE - 4.0), wall.darkened(0.2))
	var floor_color: Color = colors.get("floor", Color(0.62, 0.45, 0.28))
	canvas.draw_rect(Rect2(-half, top, size.x, size.y), floor_color)
	for y in range(int(top) + 8, int(top + size.y), 8):
		canvas.draw_rect(Rect2(-half, y, size.x, 2.0), floor_color.darkened(0.14))
	for y in range(int(top), int(top + size.y), 8):
		for x in range(int(-half) + ((y / 8) % 3) * 14, int(half), 38):
			canvas.draw_rect(Rect2(x, y, 2.0, 8.0), floor_color.darkened(0.14))
	# shadow along the back wall
	canvas.draw_rect(Rect2(-half, top, size.x, 4.0), Color(0, 0, 0, 0.22))
	# the worn doorstep
	canvas.draw_rect(Rect2(-DOOR * 0.5, -WALL - 2.0, DOOR, WALL + 2.0), floor_color.darkened(0.3))
	# a rug in the middle of the room
	var rug: Color = colors.get("rug", Color(0.62, 0.22, 0.22))
	var rug_rect := Rect2(-18.0, top + size.y * 0.5 - 4.0, 36.0, 24.0)
	canvas.draw_rect(rug_rect.grow(2.0), rug.darkened(0.45))
	canvas.draw_rect(rug_rect, rug)
	canvas.draw_rect(rug_rect.grow(-4.0), rug.lightened(0.15))
	if kind != "house":
		# shelves on the back wall
		for i in 4:
			var shelf_x := -half + 12.0 + i * (size.x - 24.0) / 3.0 - 10.0
			canvas.draw_rect(Rect2(shelf_x, top - 12.0, 20.0, 8.0), wall.darkened(0.45))
			for j in 3:
				canvas.draw_rect(Rect2(shelf_x + 2.0 + j * 6.0, top - 12.0, 4.0, 6.0), [Color(0.80, 0.30, 0.25), Color(0.85, 0.75, 0.30), Color(0.35, 0.60, 0.80)][(i + j) % 3])


func _draw_front(canvas: Node2D) -> void:
	var size := _size()
	var half := size.x * 0.5
	var wall := _wall_color()
	var height := _front_height
	for side in [-1, 1]:
		var x0 := -half - WALL if side < 0 else DOOR * 0.5
		var x1 := -DOOR * 0.5 if side < 0 else half + WALL
		var rect := Rect2(x0, -height, x1 - x0, height)
		_boxed(canvas, rect, wall)
		canvas.draw_rect(Rect2(x0, -height, x1 - x0, 4.0), wall.lightened(0.18))
		canvas.draw_rect(Rect2(x0, -4.0, x1 - x0, 4.0), wall.darkened(0.25))
		for x in range(int(x0) + 8, int(x1) - 2, 8):
			canvas.draw_rect(Rect2(x, -height + 4.0, 2.0, height - 8.0), wall.darkened(0.2))
	# the door frame
	var frame := wall.darkened(0.45)
	canvas.draw_rect(Rect2(-DOOR * 0.5 - 2.0, -height, 2.0, height), frame)
	canvas.draw_rect(Rect2(DOOR * 0.5, -height, 2.0, height), frame)
	if _front_height >= FACE:
		canvas.draw_rect(Rect2(-DOOR * 0.5, -height, DOOR, 2.0), frame)
		var sign_color := Color(0.85, 0.75, 0.30) if kind == "shop" else (Color(0.80, 0.30, 0.25) if kind == "inn" else wall.lightened(0.3))
		if kind != "house":
			canvas.draw_rect(Rect2(DOOR * 0.5 + 8.0, -height + 4.0, 10.0, 8.0), _edge_color())
			canvas.draw_rect(Rect2(DOOR * 0.5 + 9.0, -height + 5.0, 8.0, 6.0), sign_color)


func _draw_roof(canvas: Node2D) -> void:
	var size := _size()
	var top := _top()
	var half := size.x * 0.5 + WALL + OVERHANG
	var roof: Color = colors.get("roof", Color(0.60, 0.25, 0.20))
	var roof_light: Color = colors.get("roof_light", Color(0.74, 0.36, 0.28))
	var y0 := top - FACE - ROOF_RISE
	var y1 := -FACE
	var rect := Rect2(-half, y0, half * 2.0, y1 - y0)
	canvas.draw_rect(rect.grow(2.0), roof.darkened(0.6))
	canvas.draw_rect(rect, roof)
	if biome_id == "desert":
		# a flat adobe roof with a raised edge
		canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6.0)), roof_light)
		canvas.draw_rect(Rect2(rect.position.x, rect.end.y - 6.0, rect.size.x, 6.0), roof.darkened(0.2))
		canvas.draw_rect(Rect2(rect.position.x + 6.0, rect.position.y + 6.0, rect.size.x - 12.0, rect.size.y - 18.0), roof.lightened(0.06))
		return
	# shingle rows
	var row := 0
	for y in range(int(y0) + 6, int(y1), 6):
		canvas.draw_rect(Rect2(-half, y, half * 2.0, 2.0), roof.darkened(0.25))
		for x in range(int(-half) + (row % 2) * 8, int(half), 16):
			canvas.draw_rect(Rect2(x, y - 6, 2.0, 6.0), roof.darkened(0.18))
		row += 1
	# the lit upper half of the slope and the ridge
	canvas.draw_rect(Rect2(-half, y0, half * 2.0, 4.0), roof_light)
	canvas.draw_rect(Rect2(-half, y0 + 4.0, half * 2.0, 2.0), roof.lightened(0.1))
	if biome_id == "snow":
		canvas.draw_rect(Rect2(-half, y0, half * 2.0, 10.0), Color(0.96, 0.98, 1.0))
		canvas.draw_rect(Rect2(-half, y0 + 10.0, half * 2.0, 2.0), Color(0.78, 0.86, 0.94))
