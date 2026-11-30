extends RefCounted
## Short-lived numbers that float up from a hit ("-3").

const UiTheme = preload("res://scripts/ui/ui_theme.gd")


static func spawn(parent: Node, world_position: Vector2, text: String, color: Color, font_size: int = 13, rise: float = 26.0, duration: float = 0.7) -> void:
	if parent == null or not parent is Node2D:
		return
	var label := Label.new()
	label.text = text
	label.z_index = 100
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_font_override("font", UiTheme.body_font())
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", maxi(4, int(float(font_size) / 5.0)))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = (parent as Node2D).to_local(world_position) - Vector2(8, 0)
	parent.add_child(label)
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - rise, duration)
	tween.tween_property(label, "modulate:a", 0.0, duration).set_delay(duration * 0.4)
	tween.chain().tween_callback(label.queue_free)
