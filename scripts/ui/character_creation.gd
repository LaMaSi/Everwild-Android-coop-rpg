extends Control
## Character creation: name, icon, four attributes, and feats and flaws bought
## with a shared point budget, followed by a review step. Emits `finished` with
## the character as a Dictionary.
##
## Everything that can be balanced (budget, limits, costs per category,
## attribute names and limits) comes from data/rules.json and data/feats.json.
## Feat and flaw effects are shown as text only; they are not applied yet.
## The saved character stores only the choices (attribute values and trait ids);
## points are always recalculated from them.

signal finished(character: Dictionary)

const GameData = preload("res://scripts/character/game_data.gd")
const SPRITE_IDS := ["adventurer", "long_hair", "wizard", "demon", "werewolf"]
const SPRITE_DIR := "res://assets/sprites/"
const CATEGORY_ORDER := {
	"feat": ["minor", "strong", "very_strong"],
	"flaw": ["minor", "moderate", "major"],
}

var _rules: Dictionary = {}
var _entries: Array = []
var _stats: Dictionary = {}
var _selected: Array = []
var _sprite_id := "adventurer"

var _scroll: ScrollContainer
var _review: Control
var _review_icon: TextureRect
var _review_text: Label
var _name_edit: LineEdit
var _points_label: Label
var _feat_count_label: Label
var _flaw_count_label: Label
var _message: Label
var _review_button: Button
var _stat_labels: Dictionary = {}
var _entry_buttons: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rules = GameData.rules()
	_entries = GameData.feats_and_flaws()

	var background := ColorRect.new()
	background.color = Color(0.09, 0.1, 0.13)
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := _margin_container()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	if _rules.is_empty():
		box.add_child(_label("Could not load data/rules.json.", 16))
		return

	var stat_base: int = int(_rules.get("stat_base", 1))
	for stat in _rules.get("stats", []):
		_stats[stat] = stat_base

	box.add_child(_label("Create your character", 26))

	box.add_child(_label("Name", 16))
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Enter a name"
	_name_edit.max_length = 20
	_name_edit.custom_minimum_size = Vector2(0, 48)
	_name_edit.text_changed.connect(_on_name_changed)
	box.add_child(_name_edit)

	box.add_child(_label("Icon", 16))
	box.add_child(_build_icon_row())

	_points_label = _label("", 14)
	box.add_child(_points_label)

	box.add_child(_label("Attributes", 18))
	for stat in _stats:
		box.add_child(_build_stat_row(stat))

	_feat_count_label = _label("", 14)
	box.add_child(_label("Feats", 20))
	box.add_child(_feat_count_label)
	_build_entry_groups(box, "feat")

	_flaw_count_label = _label("", 14)
	box.add_child(_label("Flaws", 20))
	box.add_child(_flaw_count_label)
	_build_entry_groups(box, "flaw")

	_message = _label("", 14)
	_message.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
	box.add_child(_message)

	_review_button = Button.new()
	_review_button.text = "Review character"
	_review_button.custom_minimum_size = Vector2(0, 52)
	_review_button.pressed.connect(_show_review)
	box.add_child(_review_button)

	_build_review()
	_refresh()


# --- Building the screen -------------------------------------------------


func _margin_container() -> MarginContainer:
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 14)
	return margin


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _build_icon_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var group := ButtonGroup.new()
	for id in SPRITE_IDS:
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = id == _sprite_id
		button.custom_minimum_size = Vector2(58, 58)
		button.pressed.connect(_on_icon_pressed.bind(id))
		row.add_child(button)
		var texture := TextureRect.new()
		texture.texture = load(SPRITE_DIR + id + ".png")
		texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		button.add_child(texture)
		texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	return row


func _build_stat_row(stat: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name_label := _label(stat.capitalize(), 16)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var minus := Button.new()
	minus.text = "-"
	minus.custom_minimum_size = Vector2(48, 48)
	minus.pressed.connect(_change_stat.bind(stat, -1))
	row.add_child(minus)
	var value := _label("", 18)
	value.custom_minimum_size = Vector2(32, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(value)
	_stat_labels[stat] = value
	var plus := Button.new()
	plus.text = "+"
	plus.custom_minimum_size = Vector2(48, 48)
	plus.pressed.connect(_change_stat.bind(stat, 1))
	row.add_child(plus)
	return row


func _build_entry_groups(box: VBoxContainer, kind: String) -> void:
	for category in CATEGORY_ORDER[kind]:
		var group_entries: Array = _entries.filter(
			func(e): return e.get("kind", "") == kind and e.get("category", "") == category
		)
		if group_entries.is_empty():
			continue
		var points: int = absi(GameData.entry_cost(group_entries[0], _rules))
		var verb := "costs" if kind == "feat" else "gives"
		var heading := _label(
			"%s: %s %d point%s" % [str(category).capitalize(), verb, points, "" if points == 1 else "s"], 16
		)
		heading.add_theme_color_override("font_color", Color(0.95, 0.85, 0.5))
		box.add_child(heading)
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
	var description := _label(str(entry.get("description", "")), 13)
	description.modulate = Color(0.7, 0.7, 0.75) if planned else Color(0.85, 0.85, 0.9)
	wrap.add_child(description)
	return wrap


func _build_review() -> void:
	_review = Control.new()
	_review.visible = false
	add_child(_review)
	_review.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var background := ColorRect.new()
	background.color = Color(0.09, 0.1, 0.13)
	_review.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := _margin_container()
	_review.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	box.add_child(_label("Review your character", 24))

	_review_icon = TextureRect.new()
	_review_icon.custom_minimum_size = Vector2(96, 96)
	_review_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_review_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_review_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(_review_icon)

	_review_text = _label("", 15)
	_review_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_review_text)

	var back := Button.new()
	back.text = "Back to editing"
	back.custom_minimum_size = Vector2(0, 52)
	back.pressed.connect(_hide_review)
	box.add_child(back)

	var confirm := Button.new()
	confirm.text = "Confirm and begin"
	confirm.custom_minimum_size = Vector2(0, 52)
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
	_refresh()


func _on_icon_pressed(id: String) -> void:
	_sprite_id = id


func _on_name_changed(_text: String) -> void:
	_refresh()


func _refresh() -> void:
	var b := _budget()
	_points_label.text = (
		"Points: %d to spend\nAttributes: -%d   Feats: -%d   Flaws: +%d\nRemaining: %d"
		% [b["total"], b["attributes"], b["feats"], b["flaws"], b["remaining"]]
	)
	_feat_count_label.text = "Selected: %d / %d" % [_count("feat"), int(_rules.get("max_feats", 2))]
	_flaw_count_label.text = "Selected: %d / %d" % [_count("flaw"), int(_rules.get("max_flaws", 3))]
	for stat in _stats:
		(_stat_labels[stat] as Label).text = str(int(_stats[stat]))
	_review_button.disabled = _name_edit.text.strip_edges() == ""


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
	var lines: PackedStringArray = []
	lines.append("Name: %s" % _name_edit.text.strip_edges())
	lines.append("")
	for stat in _stats:
		lines.append("%s: %d" % [str(stat).capitalize(), int(_stats[stat])])
	lines.append("")
	lines.append("Feats: " + _trait_names("feat"))
	lines.append("Flaws: " + _trait_names("flaw"))
	lines.append("")
	lines.append(
		(
			"Points: %d to spend, attributes -%d, feats -%d, flaws +%d, remaining %d"
			% [b["total"], b["attributes"], b["feats"], b["flaws"], b["remaining"]]
		)
	)
	_review_text.text = "\n".join(lines)
	_review_icon.texture = load(SPRITE_DIR + _sprite_id + ".png")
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
		"stats": _stats.duplicate(),
		"feats": _selected.filter(func(id): return _entry(id).get("kind", "") == "feat"),
		"flaws": _selected.filter(func(id): return _entry(id).get("kind", "") == "flaw"),
	}
	finished.emit(character)
