extends Node2D
## A piece of furniture inside a building: a bed, a table, a counter, a barrel or a
## crate. Drawn from simple rectangles; solid. Origin is at the bottom centre.

var kind := "table"
var biome_id := "grass"

const SIZES := {
	"bed": Vector2(26, 30),
	"table": Vector2(30, 18),
	"counter": Vector2(64, 14),
	"barrel": Vector2(14, 16),
	"crate": Vector2(14, 14),
}
const WOOD := Color(0.52, 0.36, 0.20)


func _ready() -> void:
	var size: Vector2 = SIZES.get(kind, Vector2(16, 16))
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(size.x, minf(size.y, 12.0))
	shape.shape = box
	shape.position = Vector2(0, -box.size.y * 0.5)
	body.add_child(shape)
	add_child(body)


func _boxed(rect: Rect2, fill: Color) -> void:
	draw_rect(rect.grow(2.0), fill.darkened(0.6))
	draw_rect(rect, fill)


func _draw() -> void:
	var size: Vector2 = SIZES.get(kind, Vector2(16, 16))
	var half := size.x * 0.5
	match kind:
		"bed":
			_boxed(Rect2(-half, -size.y, size.x, size.y), WOOD)
			_boxed(Rect2(-half + 2, -size.y + 8, size.x - 4, size.y - 10), Color(0.80, 0.38, 0.34))
			_boxed(Rect2(-half + 2, -size.y + 2, size.x - 4, 8), Color(0.94, 0.92, 0.86))
		"table":
			_boxed(Rect2(-half, -size.y, size.x, size.y - 6), WOOD.lightened(0.12))
			draw_rect(Rect2(-half + 2, -6, 4, 6), WOOD.darkened(0.3))
			draw_rect(Rect2(half - 6, -6, 4, 6), WOOD.darkened(0.3))
			draw_rect(Rect2(-6, -size.y + 2, 6, 4), Color(0.90, 0.84, 0.64))
			draw_rect(Rect2(2, -size.y + 4, 4, 4), Color(0.70, 0.30, 0.25))
		"counter":
			_boxed(Rect2(-half, -size.y, size.x, size.y), WOOD)
			draw_rect(Rect2(-half, -size.y, size.x, 5), WOOD.lightened(0.25))
			draw_rect(Rect2(-half + 4, -size.y + 7, size.x - 8, 3), WOOD.darkened(0.25))
		"barrel":
			_boxed(Rect2(-half, -size.y, size.x, size.y), WOOD.darkened(0.05))
			draw_rect(Rect2(-half, -size.y + 4, size.x, 2), Color(0.35, 0.35, 0.38))
			draw_rect(Rect2(-half, -6, size.x, 2), Color(0.35, 0.35, 0.38))
			draw_rect(Rect2(-half + 2, -size.y, size.x - 4, 3), WOOD.lightened(0.25))
		"crate":
			_boxed(Rect2(-half, -size.y, size.x, size.y), WOOD.lightened(0.05))
			draw_rect(Rect2(-half, -size.y, size.x, 2), WOOD.lightened(0.3))
			draw_rect(Rect2(-1, -size.y, 2, size.y), WOOD.darkened(0.3))
			draw_rect(Rect2(-half, -size.y * 0.5 - 1, size.x, 2), WOOD.darkened(0.3))
