extends Control
## Character creation: name, icon, six attributes, and feats and flaws bought
## with a shared point budget, followed by a review step. Emits `finished` with
## the character as a Dictionary.
##
## Everything that can be balanced (budget, limits, costs per category,
## attribute names, descriptions and limits) comes from data/rules.json and
## data/feats.json. Feat and flaw effects are shown as text only; they are not
## applied yet. The saved character stores only the choices (attribute values
## and trait ids); points are always recalculated from them.

signal finished(character: Dictionary)
signal cancelled

const GameData = preload("res://scripts/character/game_data.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const CharacterSprites = preload("res://scripts/character/character_sprites.gd")
const ICON_DIR := "res://assets/ui/icons/"
const CATEGORY_ORDER := {
	"feat": ["minor", "strong", "very_strong"],
	"flaw": ["minor", "moderate", "major"],
}

## Set before adding to the scene: shows a "Back" button that emits `cancelled`.
var allow_cancel := false

var _rules: Dictionary = {}
var _entries: Array = []
var _stats: Dictionary = {}
var _selected: Array = []
var _sprite_id := "adventurer"
var _color_a := ""
var _color_b := ""
var _palette: Array = []
var _swatch_groups: Dictionary = {}
var _sprites: Array = []
var _icon_rects: Dictionary = {}
var _color_a_label: Label
var _color_b_label: Label

var _scroll: ScrollContainer
var _review: Control
var _review_icon: TextureRect
var _review_text: Label
var _name_edit: LineEdit
var _points_label: Label
var _breakdown_label: Label
var _message: Label
var _start_button: Button
var _stat_labels: Dictionary = {}
var _entry_buttons: Dictionary = {}
var _pickers: Dictionary = {}
var _picker_status: Dictionary = {}
var _count_labels: Dictionary = {}
var _summary_labels: Dictionary = {}
var _ambition_id := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rules = GameData.rules()
	_entries = GameData.feats_and_flaws()
	_sprites = GameData.sprites()
	_palette = GameData.palette()
	if _sprites.is_empty():
		_sprites = [{"id": "adventurer", "name": "Adventurer", "color_a": "Clothes", "color_b": "Hair"}]

	_add_background(self)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := _margin_container(20)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	if _rules.is_empty():
		box.add_child(_label("Could not load data/rules.json.", 16))
		return

	var stat_base: int = int(_rules.get("stat_base", 1))
	for stat in _rules.get("stats", []):
		_stats[stat] = stat_base

	box.add_child(_build_title())
	box.add_child(_build_name_row())
	box.add_child(_label("Icon", 18, UiTheme.GOLD))
	box.add_child(_build_icon_row())
	box.add_child(_build_points())
	box.add_child(_build_attributes())

	var trait_row := HBoxContainer.new()
	trait_row.add_theme_constant_override("separation", 10)
	trait_row.add_child(_build_trait_panel("feat", "Feats"))
	trait_row.add_child(_build_trait_panel("flaw", "Flaws"))
	box.add_child(trait_row)
	box.add_child(_build_ambitions())

	_message = _label("", 14, Color(1.0, 0.6, 0.5))
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_message)

	_start_button = Button.new()
	_start_button.text = "Start Adventure"
	_start_button.custom_minimum_size = Vector2(0, 58)
	UiTheme.make_primary(_start_button)
	_start_button.pressed.connect(_show_review)
	box.add_child(_start_button)

	if allow_cancel:
		var back_button := Button.new()
		back_button.text = "Back"
		back_button.custom_minimum_size = Vector2(0, 48)
		back_button.pressed.connect(func(): cancelled.emit())
		box.add_child(back_button)

	var build_label := _label(GameData.build_label(), 11, UiTheme.CREAM_DIM)
	build_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(build_label)

	_add_corners()
	_pickers["feat"] = _build_picker("feat", "Choose Feats")
	_pickers["flaw"] = _build_picker("flaw", "Choose Flaws")
	_build_review()
	_refresh()


# --- Building the screen -------------------------------------------------


func _add_background(parent: Control) -> void:
	var background := TextureRect.new()
	background.texture = load(UiTheme.LEATHER)
	background.stretch_mode = TextureRect.STRETCH_TILE
	background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _add_corners() -> void:
	var specs := [
		[Control.PRESET_TOP_LEFT, false, false],
		[Control.PRESET_TOP_RIGHT, true, false],
		[Control.PRESET_BOTTOM_LEFT, false, true],
		[Control.PRESET_BOTTOM_RIGHT, true, true],
	]
	for spec in specs:
		var corner := TextureRect.new()
		corner.texture = load(UiTheme.CORNER)
		corner.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		corner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		corner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		corner.custom_minimum_size = Vector2(64, 56)
		corner.flip_h = spec[1]
		corner.flip_v = spec[2]
		corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(corner)
		corner.set_anchors_and_offsets_preset(spec[0], Control.PRESET_MODE_MINSIZE, 4)


func _margin_container(amount: int) -> MarginContainer:
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, amount)
	return margin


## A word-wrapping label. A fully transparent colour (the default) means "use
## the theme's normal text colour".
func _label(text: String, font_size: int, color: Color = Color(0, 0, 0, 0), wrap: bool = true) -> Label:
	var label := Label.new()
	label.text = text
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", UiTheme.fs(font_size))
	if color.a > 0.0:
		label.add_theme_color_override("font_color", color)
	return label


func _build_title() -> Control:
	var banner := UiTheme.parchment_panel()
	var title := UiTheme.ink_label("Create your character", 24)
	title.add_theme_font_override("font", UiTheme.title_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(title)
	return banner


func _build_name_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var name_label := _label("Name", 20, UiTheme.GOLD, false)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_label)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Enter a name..."
	_name_edit.max_length = 20
	_name_edit.custom_minimum_size = Vector2(0, 48)
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_name_edit.text_changed.connect(_on_name_changed)
	row.add_child(_name_edit)
	return row


func _build_icon_row() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)

	# The icons wrap onto several rows, so any number of characters fits.
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	box.add_child(flow)
	var group := ButtonGroup.new()
	for sprite in _sprites:
		var id := str(sprite["id"])
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = id == _sprite_id
		button.custom_minimum_size = Vector2(56, 64)
		button.pressed.connect(_on_icon_pressed.bind(id))
		flow.add_child(button)
		var texture := TextureRect.new()
		texture.texture = CharacterSprites.texture(id, 0.0, 0.0)
		texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		button.add_child(texture)
		texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
		_icon_rects[id] = texture

	# Two colour choices for the chosen icon. What they colour depends on the icon.
	_color_a_label = _label("", 14)
	box.add_child(_color_a_label)
	box.add_child(_build_swatches("a"))
	_color_b_label = _label("", 14)
	box.add_child(_color_b_label)
	box.add_child(_build_swatches("b"))
	_update_color_labels()
	return box


## A grid of colour swatches (plus a "Default" button) for colour region a or b.
func _build_swatches(which: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	# Rows are shades (light, medium, dark); each column is one hue, so the shades
	# of a colour sit under each other.
	var flow := GridContainer.new()
	flow.columns = 8
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	box.add_child(flow)
	var group := ButtonGroup.new()
	_swatch_groups[which] = group
	for entry in _palette:
		var swatch := Button.new()
		swatch.toggle_mode = true
		swatch.button_group = group
		swatch.custom_minimum_size = Vector2(34, 34)
		swatch.tooltip_text = str(entry.get("name", ""))
		var color := Color(str(entry.get("hex", "#ffffff")))
		for style_name in ["normal", "hover"]:
			swatch.add_theme_stylebox_override(style_name, UiTheme.flat(color, UiTheme.GOLD_DIM, 2, 4))
		for style_name in ["pressed", "hover_pressed"]:
			swatch.add_theme_stylebox_override(style_name, UiTheme.flat(color, Color(1.0, 0.92, 0.6), 4, 4))
		swatch.pressed.connect(_on_swatch_pressed.bind(which, str(entry.get("hex", ""))))
		flow.add_child(swatch)
	var reset := Button.new()
	reset.text = "Original colour"
	reset.custom_minimum_size = Vector2(0, 36)
	reset.pressed.connect(_on_swatch_pressed.bind(which, ""))
	box.add_child(reset)
	return box


func _sprite_info(id: String) -> Dictionary:
	for sprite in _sprites:
		if str(sprite["id"]) == id:
			return sprite
	return {}


func _update_color_labels() -> void:
	var info := _sprite_info(_sprite_id)
	_color_a_label.text = "Colour: %s" % str(info.get("color_a", "Clothes"))
	_color_b_label.text = "Colour: %s" % str(info.get("color_b", "Hair"))


func _on_swatch_pressed(which: String, hex: String) -> void:
	if which == "a":
		_color_a = hex
	else:
		_color_b = hex
	if hex == "":
		# "Original colour": show no swatch as chosen.
		var group: ButtonGroup = _swatch_groups[which]
		var chosen := group.get_pressed_button()
		if chosen != null:
			chosen.set_pressed_no_signal(false)
	(_icon_rects[_sprite_id] as TextureRect).texture = CharacterSprites.texture(_sprite_id, _color_a, _color_b)


func _build_points() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var pill := UiTheme.parchment_panel()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.custom_minimum_size = Vector2(240, 0)
	_points_label = UiTheme.ink_label("", 20, false)
	_points_label.add_theme_font_override("font", UiTheme.title_font())
	_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(_points_label)
	box.add_child(pill)
	_breakdown_label = _label("", 12, UiTheme.CREAM_DIM)
	_breakdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_breakdown_label)
	return box


func _build_attributes() -> Control:
	var panel := UiTheme.parchment_panel()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var heading := UiTheme.ink_label("Attributes", 22)
	heading.add_theme_font_override("font", UiTheme.title_font())
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	box.add_child(UiTheme.ornament(UiTheme.DIVIDER, 12))

	var info: Dictionary = _rules.get("stat_info", {})
	for stat in _stats:
		var stat_info: Dictionary = info.get(stat, {})
		box.add_child(_build_stat_row(stat, stat_info))
	return panel


## The personal ambition: one is chosen now, and it decides which personal tasks
## people offer later.
func _build_ambitions() -> Control:
	var panel := UiTheme.parchment_panel()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var heading := UiTheme.ink_label("Ambition", 22)
	heading.add_theme_font_override("font", UiTheme.title_font())
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	box.add_child(UiTheme.ornament(UiTheme.DIVIDER, 12))
	box.add_child(UiTheme.ink_label("What does your character hope to achieve? Finish it, and you may choose another.", 13))
	var group := ButtonGroup.new()
	for entry in GameData.ambitions():
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = group
		button.text = "%s\n%s" % [str(entry.get("name", "?")), str(entry.get("description", ""))]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 84)
		button.add_theme_font_size_override("font_size", UiTheme.fs(13))
		button.pressed.connect(_on_ambition_pressed.bind(str(entry.get("id", ""))))
		box.add_child(button)
		if _ambition_id == "":
			_ambition_id = str(entry.get("id", ""))
			button.button_pressed = true
	return panel


func _on_ambition_pressed(id: String) -> void:
	_ambition_id = id


func _build_stat_row(stat: String, info: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var icon := TextureRect.new()
	var icon_path := ICON_DIR + stat + ".png"
	if ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(32, 32)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)

	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override("separation", 0)
	text_box.add_child(UiTheme.ink_label(str(info.get("name", stat.capitalize())), 17))
	var description := UiTheme.ink_label(str(info.get("description", "")), 11)
	description.modulate = Color(1, 1, 1, 0.8)
	text_box.add_child(description)
	row.add_child(text_box)

	var minus := Button.new()
	minus.text = "-"
	minus.custom_minimum_size = Vector2(44, 44)
	minus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	minus.pressed.connect(_change_stat.bind(stat, -1))
	row.add_child(minus)

	var value := UiTheme.ink_label("", 20)
	value.custom_minimum_size = Vector2(26, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(value)
	_stat_labels[stat] = value

	var plus := Button.new()
	plus.text = "+"
	plus.custom_minimum_size = Vector2(44, 44)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.pressed.connect(_change_stat.bind(stat, 1))
	row.add_child(plus)
	return row


func _build_trait_panel(kind: String, heading_text: String) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var heading := _label(heading_text, 22, UiTheme.GOLD)
	heading.add_theme_font_override("font", UiTheme.title_font())
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)

	var count := _label("", 16)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(count)
	_count_labels[kind] = count

	var summary := _label("", 12, UiTheme.CREAM_DIM)
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(summary)
	_summary_labels[kind] = summary

	var button := Button.new()
	button.text = "Choose " + heading_text
	button.custom_minimum_size = Vector2(0, 44)
	button.pressed.connect(_open_picker.bind(kind))
	box.add_child(button)
	return panel


func _build_picker(kind: String, title_text: String) -> Control:
	var overlay := Control.new()
	overlay.visible = false
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_add_background(overlay)

	var margin := _margin_container(18)
	overlay.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	var title := _label(title_text, 26, UiTheme.GOLD)
	title.add_theme_font_override("font", UiTheme.title_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(UiTheme.ornament(UiTheme.DIVIDER, 12))

	var status := _label("", 14)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(status)
	_picker_status[kind] = status

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	_build_entry_groups(list, kind)

	var done := Button.new()
	done.text = "Done"
	done.custom_minimum_size = Vector2(0, 52)
	UiTheme.make_primary(done)
	done.pressed.connect(_close_picker.bind(kind))
	box.add_child(done)
	return overlay


func _build_entry_groups(box: VBoxContainer, kind: String) -> void:
	for category in CATEGORY_ORDER[kind]:
		var group_entries: Array = _entries.filter(
			func(e): return e.get("kind", "") == kind and e.get("category", "") == category
		)
		if group_entries.is_empty():
			continue
		var points: int = absi(GameData.entry_cost(group_entries[0], _rules))
		var verb := "costs" if kind == "feat" else "gives"
		box.add_child(
			_label(
				"%s: %s %d point%s" % [str(category).capitalize().replace("_", " "), verb, points, "" if points == 1 else "s"],
				17,
				UiTheme.GOLD
			)
		)
		for entry in group_entries:
			box.add_child(_build_entry(entry))


func _build_entry(entry: Dictionary) -> Control:
	var id := str(entry.get("id", ""))
	var planned: bool = str(entry.get("status", "available")) != "available"
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 2)
	var button := Button.new()
	button.toggle_mode = true
	button.text = str(entry.get("name", "?")) + ("  (planned)" if planned else "")
	button.disabled = planned
	button.custom_minimum_size = Vector2(0, 48)
	button.toggled.connect(_on_entry_toggled.bind(id))
	wrap.add_child(button)
	_entry_buttons[id] = button
	var description := _label(str(entry.get("description", "")), 13, UiTheme.CREAM_DIM if planned else UiTheme.CREAM)
	wrap.add_child(description)
	return wrap


func _build_review() -> void:
	_review = Control.new()
	_review.visible = false
	add_child(_review)
	_review.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_add_background(_review)

	var margin := _margin_container(20)
	_review.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := _label("Review your character", 24, UiTheme.GOLD)
	title.add_theme_font_override("font", UiTheme.title_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var panel := UiTheme.parchment_panel()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(panel)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 10)
	panel.add_child(inner)

	_review_icon = TextureRect.new()
	_review_icon.custom_minimum_size = Vector2(96, 96)
	_review_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_review_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_review_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	inner.add_child(_review_icon)

	_review_text = UiTheme.ink_label("", 15)
	_review_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(_review_text)

	var back := Button.new()
	back.text = "Back to editing"
	back.custom_minimum_size = Vector2(0, 52)
	back.pressed.connect(_hide_review)
	box.add_child(back)

	var confirm := Button.new()
	confirm.text = "Confirm and begin"
	confirm.custom_minimum_size = Vector2(0, 56)
	UiTheme.make_primary(confirm)
	confirm.pressed.connect(_on_confirm_pressed)
	box.add_child(confirm)


# --- Rules ---------------------------------------------------------------


func _entry(id: String) -> Dictionary:
	for entry in _entries:
		if str(entry.get("id", "")) == id:
			return entry
	return {}


## Returns how the point budget is currently used.
func _budget() -> Dictionary:
	var stat_base: int = int(_rules.get("stat_base", 1))
	var stat_cost: int = int(_rules.get("stat_cost", 1))
	var attributes := 0
	for stat in _stats:
		attributes += (int(_stats[stat]) - stat_base) * stat_cost
	var feats := 0
	var flaws := 0
	for id in _selected:
		var cost: int = GameData.entry_cost(_entry(id), _rules)
		if cost >= 0:
			feats += cost
		else:
			flaws += -cost
	var total: int = int(_rules.get("start_points", 15))
	return {
		"total": total,
		"attributes": attributes,
		"feats": feats,
		"flaws": flaws,
		"remaining": total - attributes - feats + flaws,
	}


func _count(kind: String) -> int:
	var count := 0
	for id in _selected:
		if _entry(id).get("kind", "") == kind:
			count += 1
	return count


func _validate() -> String:
	if _count("feat") > int(_rules.get("max_feats", 2)):
		return "You can take at most %d feats." % int(_rules.get("max_feats", 2))
	if _count("flaw") > int(_rules.get("max_flaws", 3)):
		return "You can take at most %d flaws." % int(_rules.get("max_flaws", 3))
	if int(_budget()["remaining"]) < 0:
		return "Not enough points."
	return ""


func _change_stat(stat: String, delta: int) -> void:
	var new_value: int = int(_stats[stat]) + delta
	if new_value < int(_rules.get("stat_base", 1)) or new_value > int(_rules.get("stat_max", 8)):
		return
	_stats[stat] = new_value
	var problem := _validate()
	if problem != "":
		_stats[stat] = new_value - delta
	_message.text = problem
	_refresh()


func _on_entry_toggled(pressed: bool, id: String) -> void:
	if pressed:
		_selected.append(id)
	else:
		_selected.erase(id)
	var problem := _validate()
	if problem != "":
		# Undo the change. (Removing a flaw can fail if its points are in use.)
		if pressed:
			_selected.erase(id)
		else:
			_selected.append(id)
		(_entry_buttons[id] as Button).set_pressed_no_signal(not pressed)
	_message.text = problem
	_refresh(problem)


func _on_icon_pressed(id: String) -> void:
	# Restore the icon we are leaving, and start the new one with its own colours.
	(_icon_rects[_sprite_id] as TextureRect).texture = CharacterSprites.texture(_sprite_id, 0.0, 0.0)
	_sprite_id = id
	_color_a = ""
	_color_b = ""
	for which in _swatch_groups:
		var chosen: BaseButton = (_swatch_groups[which] as ButtonGroup).get_pressed_button()
		if chosen != null:
			chosen.set_pressed_no_signal(false)
	_update_color_labels()


func _on_name_changed(_text: String) -> void:
	_refresh()


func _open_picker(kind: String) -> void:
	_message.text = ""
	_pickers[kind].visible = true
	_refresh()


func _close_picker(kind: String) -> void:
	_pickers[kind].visible = false
	_refresh()


func _refresh(picker_problem: String = "") -> void:
	var b := _budget()
	_points_label.text = "Points left: %d / %d" % [b["remaining"], b["total"]]
	_breakdown_label.text = (
		"Attributes -%d    Feats -%d    Flaws +%d" % [b["attributes"], b["feats"], b["flaws"]]
	)
	for stat in _stats:
		(_stat_labels[stat] as Label).text = str(int(_stats[stat]))
	for kind in ["feat", "flaw"]:
		var limit: int = int(_rules.get("max_" + kind + "s", 2))
		(_count_labels[kind] as Label).text = "%d / %d" % [_count(kind), limit]
		(_summary_labels[kind] as Label).text = _trait_names(kind)
		var status_text := "Selected %d / %d    Points left: %d" % [_count(kind), limit, b["remaining"]]
		if picker_problem != "":
			status_text += "\n" + picker_problem
		(_picker_status[kind] as Label).text = status_text
	_start_button.disabled = _name_edit.text.strip_edges() == ""


# --- Review and confirm --------------------------------------------------


func _trait_names(kind: String) -> String:
	var names: PackedStringArray = []
	for id in _selected:
		var entry := _entry(id)
		if entry.get("kind", "") == kind:
			names.append(str(entry.get("name", id)))
	return ", ".join(names) if not names.is_empty() else "(none)"


func _show_review() -> void:
	var b := _budget()
	var info: Dictionary = _rules.get("stat_info", {})
	var lines: PackedStringArray = []
	lines.append("Name: %s" % _name_edit.text.strip_edges())
	lines.append("")
	for stat in _stats:
		var stat_info: Dictionary = info.get(stat, {})
		lines.append("%s: %d" % [str(stat_info.get("name", str(stat).capitalize())), int(_stats[stat])])
	lines.append("")
	lines.append("Feats: " + _trait_names("feat"))
	lines.append("Flaws: " + _trait_names("flaw"))
	lines.append("Ambition: " + str(GameData.ambition(_ambition_id).get("name", "(none)")))
	lines.append("")
	lines.append(
		(
			"Points: %d to spend, attributes -%d, feats -%d, flaws +%d, remaining %d"
			% [b["total"], b["attributes"], b["feats"], b["flaws"], b["remaining"]]
		)
	)
	_review_text.text = "\n".join(lines)
	_review_icon.texture = CharacterSprites.texture(_sprite_id, _color_a, _color_b)
	_scroll.visible = false
	_review.visible = true


func _hide_review() -> void:
	_review.visible = false
	_scroll.visible = true


func _on_confirm_pressed() -> void:
	if _validate() != "":
		_hide_review()
		return
	var character := {
		"version": 1,
		"id": "%d-%d" % [int(Time.get_unix_time_from_system()), randi()],
		"name": _name_edit.text.strip_edges(),
		"sprite_id": _sprite_id,
		"colors": {"a": _color_a, "b": _color_b},
		"stats": _stats.duplicate(),
		"feats": _selected.filter(func(id): return _entry(id).get("kind", "") == "feat"),
		"flaws": _selected.filter(func(id): return _entry(id).get("kind", "") == "flaw"),
		"ambition": _ambition_id,
		"ambition_step": 0,
	}
	finished.emit(character)


## The system "back" gesture: closes the topmost thing inside this screen, and
## finally leaves the screen (emitting `cancelled`) if it was allowed to.
func handle_back() -> void:
	if _review != null and _review.visible:
		_hide_review()
		return
	for kind in _pickers:
		if (_pickers[kind] as Control).visible:
			_close_picker(kind)
			return
	if allow_cancel:
		cancelled.emit()
