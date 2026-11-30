extends StaticBody2D
## The travelling merchant's camp: a tent, a campfire, crates, a wagon and the
## merchant. Press Interact next to the merchant to trade. Origin is at the
## centre of the camp's base.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const WORLD_DIR := "res://assets/world/"

var display_name := "Travelling merchant"


## Adds a picture whose bottom centre is at (x, y).
func _add_picture(path: String, x: float, y: float) -> void:
	if not ResourceLoader.exists(path):
		return
	var texture: Texture2D = load(path)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(x, y)
	sprite.offset = Vector2(0, -texture.get_height() / 2.0)
	add_child(sprite)


func _add_block(size: Vector2, center_x: float, bottom_y: float) -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = Vector2(center_x, bottom_y - size.y * 0.5)
	add_child(shape)


func _ready() -> void:
	add_to_group("merchants")
	_add_picture(WORLD_DIR + "tent_merchant.png", -44.0, 0.0)
	_add_picture(WORLD_DIR + "wagon.png", 62.0, -2.0)
	_add_picture(WORLD_DIR + "crates.png", 22.0, 4.0)
	_add_picture(WORLD_DIR + "crate.png", 36.0, 8.0)
	_add_picture(WORLD_DIR + "campfire.png", -12.0, 12.0)
	_add_picture("res://assets/sprites/merchant.png", 4.0, 12.0)
	_add_block(Vector2(40, 12), -44.0, -2.0)
	_add_block(Vector2(58, 14), 62.0, -2.0)
	_add_block(Vector2(24, 10), 22.0, 0.0)
	_add_block(Vector2(14, 8), 4.0, 12.0)

	var label := Label.new()
	label.text = display_name
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_font_override("font", UiTheme.body_font())
	label.add_theme_color_override("font_color", Color(0.98, 0.93, 0.78))
	label.add_theme_color_override("font_outline_color", Color(0.10, 0.06, 0.04))
	label.add_theme_constant_override("outline_size", 1)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(180, 18)
	label.position = Vector2(-90, -52)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
