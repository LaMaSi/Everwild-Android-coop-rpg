extends Control
## Character creation screen: name, icon, four stats, and feats and flaws bought
## with a shared point pool. Emits `finished` with the character as a Dictionary.
##
## All numbers come from data/rules.json and data/feats.json. Feat and flaw
## effects are shown as text only; they are not applied to gameplay yet.

signal finished(character: Dictionary)

const GameData = preload("res://scripts/character/game_data.gd")
const SPRITE_IDS := ["adventurer", "long_hair", "wizard", "demon", "werewolf"]
const SPRITE_DIR := "res://assets/sprites/"

var _rules: Dictionary = {}
var _entries: Array = []
var _stats: Dictionary = {}
var _selected: Array = []
var _sprite_id := "adventurer"

var _name_edit: LineEdit
var _points_label: Label
var _flaw_label: Label
var _message: Label
var _begin_button: Button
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

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 14)
	scroll.add_child(margin)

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
	_name_edit.custom_minimum_size = Vector2(0, 44)
	_name_edit.text_changed.connect(_on_name_changed)
	box.add_child(_name_edit)

	box.add_child(_label("Icon", 16))
	box.add_child(_build_icon_row())

	_points_label = _label("", 20)
	box.add_child(_points_label)

	box.add_child(_label("Stats", 18))
	for stat in _stats:
		box.add_child(_build_stat_row(stat))

	_flaw_label = _label("", 14)
	var feats := _entries.filter(func(e): return e.get("kind", "") == "feat")
	var flaws := _entries.filter(func(e): return e.get("kind", "") == "flaw")
	box.add_child(_label("Feats", 18))
	for entry in feats:
		box.add_child(_build_entry(entry))
	box.add_child(_label("Flaws", 18))
	box.add_child(_flaw_label)
	for entry in flaws:
		box.add_child(_build_entry(entry))

	_message = _label("", 14)
	_message.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
	box.add_child(_message)

	_begin_button = Button.new()
	_begin_button.text = "Begin adventure"
	_begin_button.custom_minimum_size = Vector2(0, 52)
	_begin_button.pressed.connect(_on_begin_pressed)
	box.add_child(_begin_button)

	_refresh()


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
	minus.custom_minimum_size = Vector2(44, 44)
	minus.pressed.connect(_change_stat.bind(stat, -1))
	row.add_child(minus)
	var value := _label("", 18)
	value.custom_minimum_size = Vector2(32, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(value)
	_stat_labels[stat] = value
	var plus := Button.new()
	plus.text = "+"
	plus.custom_minimum_size = Vector2(44, 44)
	plus.pressed.connect(_change_stat.bind(stat, 1))
	row.add_child(plus)
	return row


func _build_entry(entry: Dictionary) -> Control:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 2)
	var cost: int = int(entry.get("cost", 0))
	var cost_text := "costs %d" % cost if cost >= 0 else "gives back %d" % -cost
	var button := Button.new()
	button.toggle_mode = true
	button.text = "%s  (%s)" % [entry.get("name", "?"), cost_text]
	button.custom_minimum_size = Vector2(0, 44)
	button.toggled.connect(_on_entry_toggled.bind(str(entry.get("id", ""))))
	wrap.add_child(button)
	_entry_buttons[str(entry.get("id", ""))] = button
	var description := _label(str(entry.get("description", "")), 13)
	description.modulate = Color(0.8, 0.8, 0.85)
	wrap.add_child(description)
	return wrap


func _entry(id: String) -> Dictionary:
	for entry in _entries:
		if str(entry.get("id", "")) == id:
			return entry
	return {}


func _points_left() -> int:
	var spent := 0
	var stat_base: int = int(_rules.get("stat_base", 1))
	var stat_cost: int = int(_rules.get("stat_cost", 1))
	for stat in _stats:
		spent += (int(_stats[stat]) - stat_base) * stat_cost
	for id in _selected:
		spent += int(_entry(id).get("cost", 0))
	return int(_rules.get("start_points", 15)) - spent


func _flaw_count() -> int:
	var count := 0
	for id in _selected:
		if _entry(id).get("kind", "") == "flaw":
			count += 1
	return count


func _validate() -> String:
	if _flaw_count() > int(_rules.get("max_flaws", 3)):
		return "You can take at most %d flaws." % int(_rules.get("max_flaws", 3))
	if _points_left() < 0:
		return "Not enough points."
	return ""


func _change_stat(stat: String, delta: int) -> void:
	var new_value: int = int(_stats[stat]) + delta
	if new_value < int(_rules.get("stat_base", 1)) or new_value > int(_rules.get("stat_max", 8)):
		return
	_stats[stat] = new_value
	if _points_left() < 0:
		_stats[stat] = new_value - delta
		_message.text = "Not enough points."
	else:
		_message.text = ""
	_refresh()


func _on_entry_toggled(pressed: bool, id: String) -> void:
	if pressed:
		_selected.append(id)
	else:
		_selected.erase(id)
	var problem := _validate()
	if problem != "":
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
	_points_label.text = "Points left: %d / %d" % [_points_left(), int(_rules.get("start_points", 15))]
	_flaw_label.text = "Flaws: %d / %d" % [_flaw_count(), int(_rules.get("max_flaws", 3))]
	for stat in _stats:
		(_stat_labels[stat] as Label).text = str(int(_stats[stat]))
	_begin_button.disabled = _name_edit.text.strip_edges() == ""


func _on_begin_pressed() -> void:
	var character := {
		"version": 1,
		"name": _name_edit.text.strip_edges(),
		"sprite_id": _sprite_id,
		"stats": _stats.duplicate(),
		"feats": _selected.duplicate(),
	}
	finished.emit(character)
