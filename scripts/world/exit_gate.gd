extends Area2D
## A place to leave an island. Walking onto it asks to travel to the paired
## exit on another island. Origin is at the gate's base.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

signal entered(info: Dictionary)

var info: Dictionary = {}


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, 40)
	shape.shape = rect
	shape.position = Vector2(0, -14)
	add_child(shape)
	body_entered.connect(_on_body_entered)

	var label := Label.new()
	label.text = "> " + str(info.get("to_name", "?"))
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_font_override("font", UiTheme.body_font())
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(96, 14)
	label.position = Vector2(-48, -54)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("players"):
		entered.emit(info)


func _draw() -> void:
	# A small wooden dock with two posts.
	draw_rect(Rect2(-18, -10, 36, 18), Color(0.45, 0.31, 0.18))
	for i in 3:
		draw_line(Vector2(-18 + 12 * i, -10), Vector2(-18 + 12 * i, 8), Color(0.30, 0.20, 0.11), 2.0)
	draw_rect(Rect2(-20, -22, 4, 14), Color(0.30, 0.20, 0.11))
	draw_rect(Rect2(16, -22, 4, 14), Color(0.30, 0.20, 0.11))
