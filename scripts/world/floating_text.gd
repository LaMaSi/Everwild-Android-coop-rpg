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


## An item picked up or dropped: its small picture and a short text rise from
## the spot and fade out ("coin +3", "herb").
static func spawn_pickup(parent: Node, world_position: Vector2, icon_path: String, text: String, color: Color = Color(1.0, 0.9, 0.5)) -> void:
	if parent == null or not parent is Node2D:
		return
	var holder := Node2D.new()
	holder.z_index = 100
	holder.position = (parent as Node2D).to_local(world_position)
	parent.add_child(holder)
	var width := 0.0
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_font_override("font", UiTheme.body_font())
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04))
	label.add_theme_constant_override("outline_size", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(label)
	var text_width := label.get_minimum_size().x
	var icon_width := 0.0
	var sprite: Sprite2D = null
	if ResourceLoader.exists(icon_path):
		var texture: Texture2D = load(icon_path)
		sprite = Sprite2D.new()
		sprite.texture = texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		holder.add_child(sprite)
		icon_width = float(texture.get_width()) + 2.0
	width = icon_width + text_width
	var left := -width * 0.5
	label.position = Vector2(left + icon_width, -1)
	if sprite != null:
		sprite.position = Vector2(left + (icon_width - 2.0) * 0.5, 8)
	var tween := holder.create_tween()
	tween.set_parallel(true)
	tween.tween_property(holder, "position:y", holder.position.y - 30.0, 1.1)
	tween.tween_property(holder, "modulate:a", 0.0, 0.5).set_delay(0.6)
	tween.chain().tween_callback(holder.queue_free)
