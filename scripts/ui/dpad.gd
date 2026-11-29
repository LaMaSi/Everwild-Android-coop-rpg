extends "res://scripts/ui/touch_area.gd"
## On-screen d-pad. Emits an 8-way direction vector (or ZERO when released).

signal direction_changed(direction: Vector2)

const DEAD_ZONE := 0.25

var _direction := Vector2.ZERO


func _on_touch_pressed(local_pos: Vector2) -> void:
	_update_from_position(local_pos)


func _on_touch_moved(local_pos: Vector2) -> void:
	_update_from_position(local_pos)


func _on_touch_released() -> void:
	_set_direction(Vector2.ZERO)


func _update_from_position(pos: Vector2) -> void:
	var half := minf(size.x, size.y) * 0.5
	var offset := (pos - size * 0.5) / half
	if offset.length() < DEAD_ZONE:
		_set_direction(Vector2.ZERO)
		return
	var step := PI / 4.0
	var angle := roundf(offset.angle() / step) * step
	_set_direction(Vector2.from_angle(angle))


func _set_direction(new_direction: Vector2) -> void:
	if new_direction.is_equal_approx(_direction):
		return
	_direction = new_direction
	queue_redraw()
	direction_changed.emit(_direction)


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 2.0
	draw_circle(center, radius, Color(0.2, 0.22, 0.28))
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.5, 0.45, 0.35), 3.0)
	for i in 4:
		var dir := Vector2.from_angle(i * PI / 2.0)
		var perp := dir.rotated(PI / 2.0)
		var tip := center + dir * radius * 0.78
		var base := center + dir * radius * 0.45
		var active := _direction != Vector2.ZERO and _direction.dot(dir) > 0.5
		var color := Color(0.95, 0.85, 0.5) if active else Color(0.62, 0.6, 0.58)
		draw_colored_polygon(
			PackedVector2Array([tip, base + perp * radius * 0.2, base - perp * radius * 0.2]), color
		)
