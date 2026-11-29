extends Control
## Base class for on-screen controls that need real multi-touch (d-pad, action
## buttons), so a thumb on the d-pad and a thumb on an action button work at the
## same time.
##
## On a touchscreen it follows raw touch events by finger index. On a computer
## it falls back to the mouse. Subclasses override the three hooks below.

var _touch_index := -1
var _mouse_down := false


func _contains(local_pos: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(local_pos)


func _on_touch_pressed(_local_pos: Vector2) -> void:
	pass


func _on_touch_moved(_local_pos: Vector2) -> void:
	pass


func _on_touch_released() -> void:
	pass


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var touch_pos: Vector2 = event.position - global_position
		if event.pressed:
			if _touch_index == -1 and _contains(touch_pos):
				_touch_index = event.index
				_on_touch_pressed(touch_pos)
		elif event.index == _touch_index:
			_touch_index = -1
			_on_touch_released()
	elif event is InputEventScreenDrag:
		if event.index == _touch_index:
			var drag_pos: Vector2 = event.position - global_position
			_on_touch_moved(drag_pos)


func _gui_input(event: InputEvent) -> void:
	# Mouse fallback for testing on a computer. On a phone, the touch events
	# above are used instead (the phone also sends an emulated mouse event for
	# the first finger, which must be ignored here).
	if DisplayServer.is_touchscreen_available():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		if event.pressed:
			if _contains(pos):
				_mouse_down = true
				_on_touch_pressed(pos)
		elif _mouse_down:
			_mouse_down = false
			_on_touch_released()
	elif event is InputEventMouseMotion and _mouse_down:
		var move_pos: Vector2 = event.position
		_on_touch_moved(move_pos)
