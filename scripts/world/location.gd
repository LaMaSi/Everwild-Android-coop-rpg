extends StaticBody2D
## A point of interest on an island: "town", "bandit" (camp) or "dungeon"
## (entrance). Placeholder drawing only; origin is at the base of the location.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

var kind := "town"
var display_name := ""


func kind_label() -> String:
	match kind:
		"town":
			return "Town"
		"bandit":
			return "Bandit camp"
		"dungeon":
			return "Dungeon entrance"
	return "Place"


func _ready() -> void:
	add_to_group("locations")
	var size := Vector2(40, 24)
	match kind:
		"town":
			size = Vector2(100, 24)
		"bandit":
			size = Vector2(70, 22)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = Vector2(0, -size.y * 0.5)
	add_child(shape)

	var label := Label.new()
	label.text = display_name
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_font_override("font", UiTheme.body_font())
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(120, 14)
	label.position = Vector2(-60, -54)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)


func _draw() -> void:
	match kind:
		"town":
			for i in 3:
				var x := -34.0 + 34.0 * i
				draw_rect(Rect2(x - 13, -20, 26, 18), Color(0.78, 0.66, 0.48))
				draw_colored_polygon(
					PackedVector2Array([Vector2(x - 16, -20), Vector2(x, -34), Vector2(x + 16, -20)]),
					Color(0.60, 0.25, 0.20)
				)
				draw_rect(Rect2(x - 3, -10, 6, 8), Color(0.35, 0.22, 0.12))
		"bandit":
			for i in 2:
				var x := -18.0 + 36.0 * i
				draw_colored_polygon(
					PackedVector2Array([Vector2(x - 15, 0), Vector2(x, -26), Vector2(x + 15, 0)]),
					Color(0.40, 0.18, 0.15)
				)
			draw_circle(Vector2(0, -4), 4.0, Color(1.0, 0.6, 0.15))
			draw_line(Vector2(30, 0), Vector2(30, -30), Color(0.3, 0.2, 0.1), 2.0)
			draw_rect(Rect2(30, -30, 10, 7), Color(0.75, 0.15, 0.15))
		"dungeon":
			draw_rect(Rect2(-20, -26, 40, 26), Color(0.45, 0.45, 0.48))
			draw_rect(Rect2(-9, -20, 18, 20), Color(0.05, 0.04, 0.06))
			draw_circle(Vector2(0, -20), 9.0, Color(0.05, 0.04, 0.06))
