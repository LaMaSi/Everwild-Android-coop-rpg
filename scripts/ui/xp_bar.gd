extends Control
## The experience bar: a slim, muted gradient that fits the dark-and-gold look.
## `set_progress` sets how full it is; `play_flash` makes it flare up briefly.

var ratio := 0.0
var flash := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(0, 5)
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
		# A slate-indigo gradient, a little lighter toward the leading edge.
		var left := Color(0.20, 0.23, 0.42).lerp(Color.WHITE, flash * 0.75)
		var tip := Color(0.20, 0.23, 0.42).lerp(Color(0.45, 0.50, 0.78), ratio).lerp(Color.WHITE, flash * 0.75)
		var top_left := Vector2(1, 1)
		var bottom_right := Vector2(1.0 + fill_w, h - 1.0)
		draw_polygon(
			PackedVector2Array([top_left, Vector2(bottom_right.x, 1), bottom_right, Vector2(1, bottom_right.y)]),
			PackedColorArray([left, tip, tip, left])
		)
		draw_rect(Rect2(1, 1, fill_w, 1), Color(1, 1, 1, 0.16))
	draw_rect(Rect2(0, 0, w, h), Color(0.50, 0.40, 0.22, 0.5), false, 1.0)
