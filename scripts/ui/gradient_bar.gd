extends Control
## A slim gradient bar (life, mana, experience). It fills with a gradient from
## `color_left` to `color_right`, and can flare up briefly with `play_flash`.

var ratio := 0.0
var flash := 0.0
var color_left := Color(0.27, 0.32, 0.55)
var color_right := Color(0.56, 0.64, 0.92)
var bar_height := 5.0


func configure(left: Color, right: Color, height: float) -> void:
	color_left = left
	color_right = right
	bar_height = height
	custom_minimum_size = Vector2(0, height)
	queue_redraw()


func _ready() -> void:
	custom_minimum_size = Vector2(0, bar_height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_progress(current: float, maximum: float) -> void:
	ratio = clampf(current / maxf(maximum, 1.0), 0.0, 1.0)
	queue_redraw()


func play_flash() -> void:
	var tween := create_tween()
	tween.tween_method(_set_flash, 1.0, 0.0, 0.7)


func _set_flash(value: float) -> void:
	flash = value
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, 0, w, h), Color(0.07, 0.06, 0.09))
	var fill_w := (w - 2.0) * ratio
	if fill_w > 0.5:
		# A gradient that is a little lighter toward the leading edge.
		var left := color_left.lerp(Color.WHITE, flash * 0.75)
		var tip := color_left.lerp(color_right, maxf(ratio, 0.35)).lerp(Color.WHITE, flash * 0.75)
		var bottom_y := h - 1.0
		draw_polygon(
			PackedVector2Array([Vector2(1, 1), Vector2(1.0 + fill_w, 1), Vector2(1.0 + fill_w, bottom_y), Vector2(1, bottom_y)]),
			PackedColorArray([left, tip, tip, left])
		)
		draw_rect(Rect2(1, 1, fill_w, 1), Color(1, 1, 1, 0.18))
	draw_rect(Rect2(0, 0, w, h), Color(0.50, 0.40, 0.22, 0.5), false, 1.0)
