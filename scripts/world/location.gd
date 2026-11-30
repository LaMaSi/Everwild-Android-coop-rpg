extends StaticBody2D
## A point of interest on an island: "town", "bandit" (camp) or "dungeon"
## (entrance). Placeholder buildings in pixel art. Origin is at the base.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const WORLD_DIR := "res://assets/world/"

var kind := "town"
var display_name := ""
var biome_id := "grass"
## Where the name hangs (villages are taller than the other places).
var label_y := -64.0


func kind_label() -> String:
	match kind:
		"town":
			return "Town"
		"village":
			return "Village"
		"bandit":
			return "Bandit camp"
		"dungeon":
			return "Dungeon entrance"
	return "Place"


## Adds a picture whose bottom centre is at (x, y).
func _add_picture(file_name: String, x: float, y: float) -> void:
	var path := WORLD_DIR + file_name + ".png"
	if not ResourceLoader.exists(path):
		return
	var texture: Texture2D = load(path)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(x, y)
	sprite.offset = Vector2(0, -texture.get_height() / 2.0)
	add_child(sprite)


func _ready() -> void:
	add_to_group("locations")
	var size := Vector2(36, 24)
	if kind == "village":
		# The houses are enterable buildings (added by the island); only the name is here.
		add_child(UiTheme.world_label(display_name, label_y, 240.0))
		return
	match kind:
		"town":
			size = Vector2(116, 24)
			for x in [-40.0, 0.0, 40.0]:
				_add_picture("house_" + biome_id, x, 0.0)
		"bandit":
			size = Vector2(76, 22)
			_add_picture("tent", -22.0, 0.0)
			_add_picture("tent", 22.0, 0.0)
			_add_picture("campfire", 0.0, 2.0)
		"dungeon":
			_add_picture("dungeon", 0.0, 0.0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = Vector2(0, -size.y * 0.5)
	add_child(shape)

	add_child(UiTheme.world_label(display_name, -64, 200.0))
