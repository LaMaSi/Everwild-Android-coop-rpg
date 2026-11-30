extends RefCounted

const WorldLabelScript = preload("res://scripts/ui/world_label.gd")
## Shared look of the game's interface: dark leather, gold trim, parchment panels.

const GOLD := Color(0.78, 0.62, 0.30)
const GOLD_DIM := Color(0.50, 0.40, 0.22)
const ORANGE := Color(1.0, 0.65, 0.20)
const CREAM := Color(0.96, 0.90, 0.74)
const CREAM_DIM := Color(0.72, 0.66, 0.54)
const INK := Color(0.20, 0.12, 0.06)
const DARK := Color(0.12, 0.09, 0.07)

const LEATHER := "res://assets/ui/leather.png"
const PARCHMENT := "res://assets/ui/parchment_tile.png"
const CORNER := "res://assets/ui/corner.png"
const DIVIDER := "res://assets/ui/divider_long.png"
const FLOURISH := "res://assets/ui/flourish.png"


static func flat(bg: Color, border: Color, border_width: int = 2, radius: int = 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


const FONT_HERO := "res://assets/fonts/ferrum.otf"
const FONT_HEADLINE := "res://assets/fonts/dpcomic.ttf"
const FONT_BODY := "res://assets/fonts/orange_kid.otf"

static var _hero_font: Font
static var _headline_font: Font
static var _body_font: Font


## Loads a font file; None-antialiased for the pixel fonts so their edges stay crisp.
static func _load_font(path: String, crisp: bool) -> Font:
	if not ResourceLoader.exists(path):
		return ThemeDB.fallback_font
	var font: FontFile = load(path)
	if crisp:
		font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	return font


## Ferrum: the "Everwild" title on the main menu.
static func hero_font() -> Font:
	if _hero_font == null:
		_hero_font = _load_font(FONT_HERO, false)
	return _hero_font


## DPComic: headlines (menu titles, panel titles, big buttons).
static func title_font() -> Font:
	if _headline_font == null:
		_headline_font = _load_font(FONT_HEADLINE, true)
	return _headline_font


## Orange Kid by Ray Larabie (CC0): the main text. A clean, sturdy pixel-style
## sans that has every glyph we need (+ / % & _ and the bullet).
static func body_font() -> Font:
	if _body_font == null:
		var variation := FontVariation.new()
		variation.base_font = _load_font(FONT_BODY, false)
		variation.variation_embolden = 0.12
		variation.fallbacks = [title_font()]
		_body_font = variation
	return _body_font


## A name shown in the world (islands, places, the merchant): bold pixel font on
## a dark plate, so it reads against grass, sand and snow alike. `y` is the
## top of the plate relative to the object; it is centred on the object.
static func world_label(text: String, y: float, radius: float = 0.0, z: int = 50) -> Label:
	var label: Label = WorldLabelScript.new() if radius > 0.0 else Label.new()
	if radius > 0.0:
		label.radius = radius
	label.text = text
	var font := title_font()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
	label.add_theme_constant_override("outline_size", 2)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.07, 0.05, 0.04, 0.72)
	plate.set_corner_radius_all(3)
	plate.content_margin_left = 5
	plate.content_margin_right = 5
	plate.content_margin_top = 1
	plate.content_margin_bottom = 1
	label.add_theme_stylebox_override("normal", plate)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 12.0
	label.size = Vector2(width, 20)
	label.position = Vector2(-width * 0.5, y)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = z
	return label


## How many screen pixels one base unit of the interface covers (set at start).
static var ui_scale := 3.0


## Orange Kid has small letters for its size, so body text is made a little larger.
const BODY_BOOST := 1.15


## The text size to use for a body-text size written in the code.
static func fs(base_size: int) -> int:
	return maxi(15, roundi(float(base_size) * BODY_BOOST))


## Snaps a text size for the pixel-art headline font (DPComic): every pixel of it
## should cover a whole number of screen pixels, otherwise thin strokes come out uneven.
static func snap_pixel(size: int) -> int:
	var per_font_pixel := float(size) * ui_scale / 16.0
	var whole := maxf(3.0, roundf(per_font_pixel))
	return roundi(whole * 16.0 / ui_scale)


## Gives a label or button the headline font at a size that stays crisp.
static func use_title_font(node: Control) -> void:
	node.add_theme_font_override("font", title_font())
	node.add_theme_font_size_override("font_size", snap_pixel(node.get_theme_font_size("font_size")))


## Tightens a button's side padding (for crowded rows such as the menu strip).
static func compact(button: Button, side: int = 3) -> void:
	var states := {
		"normal": flat(Color(0.13, 0.10, 0.08), GOLD_DIM),
		"hover": flat(Color(0.20, 0.15, 0.10), GOLD),
		"pressed": flat(Color(0.28, 0.19, 0.09), ORANGE),
		"hover_pressed": flat(Color(0.30, 0.21, 0.10), ORANGE),
		"disabled": flat(Color(0.10, 0.09, 0.09), Color(0.30, 0.27, 0.22)),
	}
	for style_name in states:
		var style: StyleBoxFlat = states[style_name]
		style.content_margin_left = side
		style.content_margin_right = side
		button.add_theme_stylebox_override(style_name, style)


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = body_font()
	theme.default_font_size = fs(16)

	theme.set_stylebox("normal", "Button", flat(Color(0.13, 0.10, 0.08), GOLD_DIM))
	theme.set_stylebox("hover", "Button", flat(Color(0.20, 0.15, 0.10), GOLD))
	theme.set_stylebox("pressed", "Button", flat(Color(0.28, 0.19, 0.09), ORANGE))
	theme.set_stylebox("hover_pressed", "Button", flat(Color(0.30, 0.21, 0.10), ORANGE))
	theme.set_stylebox("disabled", "Button", flat(Color(0.10, 0.09, 0.09), Color(0.30, 0.27, 0.22)))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", CREAM)
	theme.set_color("font_hover_color", "Button", Color(1, 0.96, 0.85))
	theme.set_color("font_pressed_color", "Button", Color(1, 0.9, 0.7))
	theme.set_color("font_hover_pressed_color", "Button", Color(1, 0.9, 0.7))
	theme.set_color("font_disabled_color", "Button", Color(0.5, 0.46, 0.4))

	theme.set_color("font_color", "Label", CREAM)

	theme.set_stylebox("normal", "LineEdit", flat(Color(0.07, 0.05, 0.04), GOLD_DIM))
	theme.set_stylebox("focus", "LineEdit", flat(Color(0.07, 0.05, 0.04), GOLD))
	theme.set_color("font_color", "LineEdit", CREAM)
	theme.set_color("font_placeholder_color", "LineEdit", Color(0.6, 0.55, 0.45))
	theme.set_color("caret_color", "LineEdit", CREAM)

	theme.set_stylebox("panel", "PanelContainer", flat(DARK, GOLD_DIM))

	# Scrollbars: a thin dark groove with a bronze handle that turns gold when held.
	for bar_type in ["VScrollBar", "HScrollBar"]:
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0.06, 0.05, 0.05, 0.75)
		track.set_corner_radius_all(4)
		track.set_border_width_all(1)
		track.border_color = Color(0.30, 0.24, 0.14)
		track.content_margin_left = 4
		track.content_margin_right = 4
		track.content_margin_top = 4
		track.content_margin_bottom = 4
		theme.set_stylebox("scroll", bar_type, track)
		theme.set_stylebox("scroll_focus", bar_type, track)
		theme.set_stylebox("grabber", bar_type, _grabber(Color(0.50, 0.39, 0.20)))
		theme.set_stylebox("grabber_highlight", bar_type, _grabber(Color(0.66, 0.52, 0.27)))
		theme.set_stylebox("grabber_pressed", bar_type, _grabber(Color(0.86, 0.70, 0.35)))
	return theme


static func _grabber(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	style.set_border_width_all(1)
	style.border_color = color.darkened(0.45)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style


static func parchment_style() -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load(PARCHMENT)
	# The texture is a small seamless tile with a 6px dark edge ring: the ring
	# is the border and the middle repeats to fill the panel.
	style.texture_margin_left = 6
	style.texture_margin_right = 6
	style.texture_margin_top = 6
	style.texture_margin_bottom = 6
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	return style


## A panel with a parchment background. Put labels on it in INK colour.
static func parchment_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", parchment_style())
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# Panels stop touches by default, which blocks drag-scrolling when a thumb
	# starts on one. PASS lets the scroll area underneath receive the drag.
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	return panel


## `wrap` must be false for labels in containers that shrink to their content
## (a wrapping label there collapses to one letter per line).
static func ink_label(text: String, font_size: int, wrap: bool = true) -> Label:
	var label := Label.new()
	label.text = text
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", fs(font_size))
	label.add_theme_color_override("font_color", INK)
	return label


static func ornament(path: String, height: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = load(path)
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(0, height)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Styles a button as the green, prominent "go" button.
static func make_primary(button: Button) -> void:
	button.add_theme_stylebox_override("normal", flat(Color(0.18, 0.36, 0.18), GOLD, 3, 8))
	button.add_theme_stylebox_override("hover", flat(Color(0.22, 0.42, 0.22), GOLD, 3, 8))
	button.add_theme_stylebox_override("pressed", flat(Color(0.13, 0.28, 0.13), ORANGE, 3, 8))
	button.add_theme_font_size_override("font_size", fs(22))
	use_title_font(button)
