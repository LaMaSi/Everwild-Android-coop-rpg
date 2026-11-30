extends StaticBody2D
## A solid object placed in an island: "tree", "rock", or "npc" (a standing
## character sprite). Origin is at the object's base so y-sorting works.
## Trees and rocks are pixel art at the same pixel size as the characters.

const SPRITE_DIR := "res://assets/sprites/"
const WORLD_DIR := "res://assets/world/"

var kind := "tree"
var sprite_id := ""
## The biome decides which picture is used ("grass" or "snow").
var biome_id := "grass"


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

	var sprite := Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind == "npc":
		sprite.texture = load(SPRITE_DIR + sprite_id + ".png")
		sprite.offset = Vector2(0, -14)
	else:
		var path := WORLD_DIR + "%s_%s.png" % [kind, biome_id]
		if not ResourceLoader.exists(path):
			path = WORLD_DIR + "%s_grass.png" % kind
		var texture: Texture2D = load(path)
		sprite.texture = texture
		sprite.offset = Vector2(0, -texture.get_height() / 2.0)
	add_child(sprite)
