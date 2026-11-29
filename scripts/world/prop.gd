extends StaticBody2D
## A solid object placed in a chunk: "tree", "rock", or "npc" (a standing
## character sprite). Origin is at the object's base so y-sorting works.

const SPRITE_DIR := "res://assets/sprites/"

var kind := "tree"
var sprite_id := ""
## Biome colours (see biomes.gd). Empty means the default grassland colours.
var palette: Dictionary = {}


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	match kind:
		"tree":
			rect.size = Vector2(12, 8)
		"rock":
			rect.size = Vector2(20, 12)
		_:
			rect.size = Vector2(14, 8)
	shape.shape = rect
	shape.position = Vector2(0, -4)
	add_child(shape)

	if kind == "npc":
		var sprite := Sprite2D.new()
		sprite.texture = load(SPRITE_DIR + sprite_id + ".png")
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.offset = Vector2(0, -14)
		add_child(sprite)


func _draw() -> void:
	if kind == "tree":
		var canopy: Array = palette.get(
			"canopy", [Color(0.15, 0.38, 0.18), Color(0.18, 0.43, 0.2), Color(0.13, 0.34, 0.16)]
		)
		draw_rect(Rect2(-3, -14, 6, 14), palette.get("trunk", Color(0.35, 0.24, 0.14)))
		draw_circle(Vector2(0, -26), 14.0, canopy[0])
		draw_circle(Vector2(-8, -19), 9.0, canopy[1])
		draw_circle(Vector2(8, -19), 9.0, canopy[2])
	elif kind == "rock":
		var rock: Array = palette.get("rock", [Color(0.5, 0.5, 0.52), Color(0.62, 0.62, 0.64)])
		draw_circle(Vector2(0, -7), 10.0, rock[0])
		draw_circle(Vector2(-4, -9), 6.0, rock[1])
