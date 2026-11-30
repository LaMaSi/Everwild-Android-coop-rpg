extends "res://scripts/ui/touch_area.gd"
## A round action button ("attack", "spell", "interact", "dodge") with a simple
## drawn icon. Set `kind` and `radius` before adding it to the scene.

signal action_pressed(kind: String)

var kind := "attack"
var radius := 32.0

var _down := false
## Share of the cooldown that is left (1 = just used, 0 = ready).
var _cooldown := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(radius * 2.0, radius * 2.0)
	size = custom_minimum_size


func set_cooldown(ratio: float) -> void:
	if absf(ratio - _cooldown) > 0.015 or (ratio <= 0.0 and _cooldown > 0.0):
		_cooldown = ratio
		queue_redraw()


func _contains(local_pos: Vector2) -> bool:
	return local_pos.distance_to(size * 0.5) <= radius


func _on_touch_pressed(_local_pos: Vector2) -> void:
	_down = true
	queue_redraw()
	action_pressed.emit(kind)


func _on_touch_released() -> void:
	_down = false
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := radius
	draw_circle(c, r, Color(0.32, 0.34, 0.42) if _down else Color(0.2, 0.22, 0.28))
	draw_arc(c, r - 1.5, 0.0, TAU, 40, Color(0.75, 0.65, 0.4), 3.0)
	var ink := Color(0.95, 0.9, 0.75)
	if _cooldown > 0.0:
		ink = Color(0.6, 0.57, 0.5)
	match kind:
		"attack":  # a sword
			draw_line(c + Vector2(-r * 0.35, r * 0.35), c + Vector2(r * 0.4, -r * 0.4), ink, 4.0)
			draw_line(c + Vector2(-r * 0.45, r * 0.05), c + Vector2(-r * 0.05, r * 0.45), ink, 3.0)
		"spell":  # a sparkle
			for i in 4:
				var d := Vector2.from_angle(i * PI / 4.0) * r * 0.5
				draw_line(c - d, c + d, ink, 3.0)
		"interact":  # a speech bubble
			draw_arc(c + Vector2(0, -3), r * 0.42, 0.0, TAU, 24, ink, 3.0)
			draw_colored_polygon(
				PackedVector2Array(
					[c + Vector2(-r * 0.2, r * 0.3), c + Vector2(-r * 0.35, r * 0.55), c + Vector2(0, r * 0.38)]
				),
				ink
			)
		"dodge":  # a curved arrow
			draw_arc(c, r * 0.45, PI * 0.9, PI * 2.1, 20, ink, 3.0)
			var tip := c + Vector2.from_angle(PI * 2.1) * r * 0.45
			draw_colored_polygon(
				PackedVector2Array([tip + Vector2(-6, -4), tip + Vector2(6, -4), tip + Vector2(0, 7)]), ink
			)
	# The cooldown: a dark wedge that shrinks until the button is ready again.
	if _cooldown > 0.0:
		var start := -PI * 0.5 + (1.0 - _cooldown) * TAU
		var points := PackedVector2Array([c])
		var steps := maxi(3, int(30.0 * _cooldown))
		for i in steps + 1:
			points.append(c + Vector2.from_angle(start + (TAU - (start + PI * 0.5)) * float(i) / float(steps)) * (r - 3.0))
		draw_colored_polygon(points, Color(0.0, 0.0, 0.0, 0.55))
