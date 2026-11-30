extends Control
## The title screen picture: an abstract dusk scene of islands in a calm sea, with
## "Everwild" over it. Drawn entirely in code (no image files), so it fits any
## screen size. The same seed always gives the same picture.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const SEED := 7
const MENU_COLOR := Color(0.13, 0.10, 0.08)


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.anchor_bottom = 0.78

	var title := Label.new()
	title.text = "Everwild"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_override("font", UiTheme.hero_font())
	title.add_theme_font_size_override("font_size", 76)
	title.add_theme_color_override("font_color", Color(0.99, 0.86, 0.55))
	title.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.08))
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	title.add_theme_constant_override("shadow_offset_y", 4)
	box.add_child(title)
	box.add_child(UiTheme.ornament(UiTheme.FLOURISH, 26))


func _gradient(rect: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(
		PackedVector2Array(
			[rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
		),
		PackedColorArray([top, top, bottom, bottom])
	)


## A hill-shaped island silhouette sitting on the sea at `base_y`. With `trees`
## it gets a row of little pines along its top.
func _island(rng: RandomNumberGenerator, center_x: float, base_y: float, width: float, height: float, color: Color, trees: bool) -> void:
	var points := PackedVector2Array()
	var steps := 28
	var tops: Array = []
	for i in steps + 1:
		var t := float(i) / float(steps)
		var dome := 1.0 - pow(absf(t * 2.0 - 1.0), 2.0)
		var top_y := base_y - height * pow(maxf(dome, 0.0), 0.65) * (1.0 + rng.randf_range(-0.1, 0.1))
		var x := center_x - width * 0.5 + width * t
		points.append(Vector2(x, top_y))
		tops.append(Vector2(x, top_y))
	points.append(Vector2(center_x + width * 0.5, base_y + 3.0))
	points.append(Vector2(center_x - width * 0.5, base_y + 3.0))
	draw_colored_polygon(points, color)
	if trees:
		var tree_color := color.darkened(0.25)
		for i in range(3, steps - 2, 2):
			var spot: Vector2 = tops[i]
			var pine := rng.randf_range(10.0, 17.0)
			draw_colored_polygon(
				PackedVector2Array([spot + Vector2(-4, 2), spot + Vector2(0, -pine), spot + Vector2(4, 2)]), tree_color
			)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 10.0 or h < 10.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var horizon := h * 0.66

	# Sky: deep indigo overhead, warm glow at the horizon.
	_gradient(Rect2(0, 0, w, horizon * 0.55), Color(0.06, 0.07, 0.19), Color(0.28, 0.17, 0.36))
	_gradient(Rect2(0, horizon * 0.55, w, horizon * 0.45), Color(0.28, 0.17, 0.36), Color(0.90, 0.56, 0.42))

	# Stars.
	for i in 50:
		var star := Vector2(rng.randf_range(0.0, w), rng.randf_range(0.0, horizon * 0.55))
		draw_rect(Rect2(star, Vector2(2, 2) if rng.randf() < 0.25 else Vector2(1, 1)), Color(1, 1, 0.95, rng.randf_range(0.3, 0.9)))

	# The moon, with a soft halo.
	var moon := Vector2(w * 0.76, h * 0.24)
	var moon_radius := h * 0.085
	for ring in [2.6, 1.9, 1.4]:
		draw_circle(moon, moon_radius * ring, Color(1.0, 0.92, 0.7, 0.06))
	draw_circle(moon, moon_radius, Color(0.99, 0.94, 0.78))
	draw_circle(moon + Vector2(-moon_radius * 0.3, -moon_radius * 0.1), moon_radius * 0.25, Color(0.93, 0.86, 0.68))

	# Far islands, pale and hazy.
	_island(rng, w * 0.18, horizon, w * 0.34, h * 0.10, Color(0.42, 0.30, 0.46), false)
	_island(rng, w * 0.60, horizon, w * 0.28, h * 0.07, Color(0.46, 0.33, 0.48), false)
	_island(rng, w * 0.92, horizon, w * 0.30, h * 0.12, Color(0.40, 0.28, 0.44), false)

	# The sea.
	_gradient(Rect2(0, horizon, w, h - horizon), Color(0.20, 0.22, 0.42), Color(0.06, 0.08, 0.16))

	# Moonlight on the water: short golden dashes under the moon.
	for i in 14:
		var y := horizon + 6.0 + i * (h - horizon) * 0.055
		var spread := 8.0 + i * 3.0
		var dash_w := rng.randf_range(10.0, 28.0)
		var x := moon.x + rng.randf_range(-spread, spread) - dash_w * 0.5
		draw_rect(Rect2(x, y, dash_w, 2), Color(1.0, 0.88, 0.55, 0.38 - i * 0.02))

	# Near islands, dark, with pines.
	_island(rng, w * 0.30, horizon + h * 0.06, w * 0.46, h * 0.20, Color(0.12, 0.13, 0.22), true)
	_island(rng, w * 0.80, horizon + h * 0.10, w * 0.50, h * 0.17, Color(0.09, 0.10, 0.18), true)

	# Fade into the menu below, so the picture has no hard bottom edge.
	_gradient(Rect2(0, h * 0.72, w, h * 0.28 + 1.0), Color(MENU_COLOR, 0.0), MENU_COLOR)
