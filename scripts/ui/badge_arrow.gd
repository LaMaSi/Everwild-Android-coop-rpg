extends Control
## A small golden up-arrow, drawn in a corner of a button to say "something to
## spend here" (used on the Status button when attribute points are available).


func _ready() -> void:
	custom_minimum_size = Vector2(10, 9)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_colored_polygon(
		PackedVector2Array([Vector2(size.x * 0.5, 0), Vector2(size.x, size.y), Vector2(0, size.y)]),
		Color(1.0, 0.82, 0.25)
	)
