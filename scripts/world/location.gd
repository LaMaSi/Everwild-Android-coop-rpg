extends StaticBody2D
## A point of interest on an island: "town", "bandit" (camp) or "dungeon"
## (entrance). Placeholder buildings in pixel art. Origin is at the base.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const WORLD_DIR := "res://assets/world/"

var kind := "town"
var display_name := ""
var biome_id := "grass"


func kind_label() -> String:
	match kind:
		"town":
			return "Town"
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

	var label := Label.new()
	label.text = display_name
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_font_override("font", UiTheme.body_font())
	label.add_theme_color_override("font_color", Color(0.98, 0.93, 0.78))
	label.add_theme_color_override("font_outline_color", Color(0.10, 0.06, 0.04))
	label.add_theme_constant_override("outline_size", 1)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(140, 18)
	label.position = Vector2(-70, -62)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
