extends RefCounted
## Short-lived numbers that float up from a hit ("-3").

const UiTheme = preload("res://scripts/ui/ui_theme.gd")


static func spawn(parent: Node, world_position: Vector2, text: String, color: Color, font_size: int = 13, rise: float = 26.0, duration: float = 0.7) -> void:
	if parent == null or not parent is Node2D:
		return
	var label := Label.new()
	label.text = text
	label.z_index = 100
	# World text uses whole multiples of the 16-pixel font so its pixels stay crisp.
	var crisp_size := maxi(16, roundi(float(font_size) / 16.0) * 16)
	label.add_theme_font_size_override("font_size", crisp_size)
	label.add_theme_font_override("font", UiTheme.title_font())
	label.add_theme_font_override("font", UiTheme.body_font())
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04))
	label.add_theme_constant_override("outline_size", 1 if crisp_size <= 16 else 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = (parent as Node2D).to_local(world_position) - Vector2(8, 0)
	parent.add_child(label)
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - rise, duration)
	tween.tween_property(label, "modulate:a", 0.0, duration).set_delay(duration * 0.4)
	tween.chain().tween_callback(label.queue_free)
