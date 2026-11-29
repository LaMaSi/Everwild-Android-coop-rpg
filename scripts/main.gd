extends Control
## Root screen. Shows character creation on first launch, then the game.
##
## Game layout (portrait), top to bottom:
##   1. the game world (fills all remaining space; nothing overlays the controls)
##   2. a strip with life (LP) and mana (MP) bars
##   3. a strip of menu buttons (inventory, map, quests, character sheet, skills)
##   4. the control panel: d-pad on the left, action buttons on the right
## Menu panels open over the world area only.

const ChunkScript = preload("res://scripts/world/chunk.gd")
const PlayerScript = preload("res://scripts/world/player.gd")
const DPadScript = preload("res://scripts/ui/dpad.gd")
const ActionButtonScript = preload("res://scripts/ui/action_button.gd")
const CreationScript = preload("res://scripts/ui/character_creation.gd")
const GameData = preload("res://scripts/character/game_data.gd")
const Store = preload("res://scripts/character/character_store.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")

const WORLD_ZOOM := 1.0
const CONTROLS_HEIGHT := 190.0

const MENU_BUTTONS := [
	["inventory", "Items"],
	["map", "Map"],
	["quests", "Quests"],
	["character", "Sheet"],
	["skills", "Skills"],
]

const PANELS := {
	"inventory": ["Inventory", "Your items will appear here.\n\n(Not implemented yet.)"],
	"map": ["World map", "The map of the world will appear here.\n\n(Not implemented yet.)"],
	"quests": ["Quest log", "Your quests will appear here.\n\n(Not implemented yet.)"],
	"skills": ["Skills", "Your skills will appear here.\n\n(Not implemented yet.)"],
}

const ACTION_NAMES := {
	"attack": "Attack",
	"spell": "Spell",
	"interact": "Interact",
	"dodge": "Dodge",
}

var _character: Dictionary = {}
var _player: CharacterBody2D
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: Label
var _panel_extra: Button
var _active_panel := ""
var _toast_label: Label
var _toast_token := 0


func _ready() -> void:
	theme = UiTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_character = Store.load_character()
	if _character.is_empty():
		_show_creation()
	else:
		_start_game()


func _show_creation() -> void:
	var creation = CreationScript.new()
	creation.finished.connect(_on_creation_finished.bind(creation))
	add_child(creation)


func _on_creation_finished(character: Dictionary, creation: Control) -> void:
	Store.save_character(character)
	_character = character
	creation.queue_free()
	_start_game()


func _start_game() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_child(_build_world_area())
	column.add_child(_build_vitals_strip())
	column.add_child(_build_menu_strip())
	column.add_child(_build_controls_panel())


# --- World ---------------------------------------------------------------


func _build_world_area() -> Control:
	var area := Control.new()
	area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.clip_contents = true

	var container := SubViewportContainer.new()
	container.stretch = true
	area.add_child(container)
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)

	var chunk = ChunkScript.new()
	viewport.add_child(chunk)

	_player = PlayerScript.new()
	_player.setup(str(_character.get("sprite_id", "adventurer")))
	_player.position = chunk.spawn_point()
	chunk.add_entity(_player)

	var camera := Camera2D.new()
	camera.zoom = Vector2(WORLD_ZOOM, WORLD_ZOOM)
	camera.offset = Vector2(0, -14)
	var bounds: Rect2 = chunk.bounds()
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)
	_player.add_child(camera)

	_toast_label = Label.new()
	_toast_label.visible = false
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 18)
	_toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_toast_label.add_theme_constant_override("outline_size", 5)
	area.add_child(_toast_label)
	_toast_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 10)

	_build_panel(area)
	return area


func _build_panel(parent: Control) -> void:
	_panel = UiTheme.parchment_panel()
	_panel.visible = false
	parent.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_panel.add_child(box)

	_panel_title = UiTheme.ink_label("", 24)
	_panel_title.add_theme_font_override("font", UiTheme.title_font())
	box.add_child(_panel_title)
	box.add_child(UiTheme.ornament(UiTheme.DIVIDER, 12))

	_panel_body = UiTheme.ink_label("", 16)
	_panel_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_panel_body)

	_panel_extra = Button.new()
	_panel_extra.text = "New character (erases this one)"
	_panel_extra.custom_minimum_size = Vector2(0, 44)
	_panel_extra.visible = false
	_panel_extra.pressed.connect(_on_new_character_pressed)
	box.add_child(_panel_extra)

	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(0, 44)
	close.pressed.connect(_close_panel)
	box.add_child(close)


# --- HUD strips ----------------------------------------------------------


func _panel_style(top_border: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.10, 0.08)
	style.border_width_top = top_border
	style.border_color = UiTheme.GOLD_DIM
	return style


func _margin(horizontal: int, vertical: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", horizontal)
	margin.add_theme_constant_override("margin_right", horizontal)
	margin.add_theme_constant_override("margin_top", vertical)
	margin.add_theme_constant_override("margin_bottom", vertical)
	return margin


func _build_vitals_strip() -> Control:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", _panel_style(3))
	var margin := _margin(8, 5)
	strip.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	margin.add_child(row)

	# Placeholder formulas until the stat rules are designed.
	var stats: Dictionary = _character.get("stats", {})
	var max_life: int = 20 + 5 * int(stats.get("constitution", 1))
	var max_mana: int = 10 + 5 * int(stats.get("intelligence", 1))
	row.add_child(_make_bar("LP", Color(0.8, 0.2, 0.25), max_life, max_life))
	row.add_child(_make_bar("MP", Color(0.25, 0.4, 0.9), max_mana, max_mana))
	return strip


func _make_bar(label_text: String, color: Color, current: int, maximum: int) -> Control:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)

	var name_label := Label.new()
	name_label.text = label_text
	row.add_child(name_label)

	var bar := ProgressBar.new()
	bar.max_value = maximum
	bar.value = current
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.2, 0.2, 0.24)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	row.add_child(bar)

	var value_label := Label.new()
	value_label.text = "%d/%d" % [current, maximum]
	value_label.add_theme_font_size_override("font_size", 12)
	row.add_child(value_label)
	return row


func _build_menu_strip() -> Control:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", _panel_style(2))
	var margin := _margin(6, 4)
	strip.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	margin.add_child(row)
	for entry in MENU_BUTTONS:
		var button := Button.new()
		button.text = entry[1]
		button.custom_minimum_size = Vector2(0, 40)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_toggle_panel.bind(entry[0]))
		row.add_child(button)
	return strip


func _build_controls_panel() -> Control:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, CONTROLS_HEIGHT)
	bar.add_theme_stylebox_override("panel", _panel_style(2))
	var margin := _margin(10, 10)
	bar.add_child(margin)
	var row := HBoxContainer.new()
	margin.add_child(row)

	var dpad = DPadScript.new()
	dpad.custom_minimum_size = Vector2(150, 150)
	dpad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dpad.direction_changed.connect(_on_dpad_direction)
	row.add_child(dpad)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var cluster := Control.new()
	cluster.custom_minimum_size = Vector2(190, 170)
	cluster.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cluster)
	for spec in [
		["attack", Vector2(135, 105), 36.0],
		["spell", Vector2(88, 55), 26.0],
		["interact", Vector2(150, 30), 26.0],
		["dodge", Vector2(50, 125), 26.0],
	]:
		var button = ActionButtonScript.new()
		button.kind = spec[0]
		button.radius = spec[2]
		button.position = spec[1] - Vector2(spec[2], spec[2])
		button.action_pressed.connect(_on_action_pressed)
		cluster.add_child(button)
	return bar


# --- Actions and panels --------------------------------------------------


func _on_dpad_direction(direction: Vector2) -> void:
	# The player only receives a "move command". It never reads touch input
	# directly, so a remote player could later send the same command.
	_player.move_input = direction


func _on_action_pressed(kind: String) -> void:
	_toast("%s (not implemented yet)" % ACTION_NAMES.get(kind, kind))


func _toast(text: String) -> void:
	_toast_label.text = text
	_toast_label.visible = true
	_toast_token += 1
	var token := _toast_token
	await get_tree().create_timer(1.0).timeout
	if token == _toast_token:
		_toast_label.visible = false


func _toggle_panel(panel_id: String) -> void:
	if _active_panel == panel_id:
		_close_panel()
		return
	_active_panel = panel_id
	if panel_id == "character":
		_panel_title.text = "Character sheet"
		_panel_body.text = _character_text()
		_panel_extra.visible = true
	else:
		_panel_title.text = PANELS[panel_id][0]
		_panel_body.text = PANELS[panel_id][1]
		_panel_extra.visible = false
	_panel.visible = true


func _close_panel() -> void:
	_active_panel = ""
	_panel.visible = false


func _character_text() -> String:
	var lines: PackedStringArray = []
	lines.append("Name: %s" % str(_character.get("name", "?")))
	lines.append("")
	lines.append("Stats")
	var stats: Dictionary = _character.get("stats", {})
	for stat in stats:
		lines.append("  %s: %d" % [str(stat).capitalize(), int(stats[stat])])
	lines.append("")
	var chosen: Array = []
	chosen.append_array(_character.get("feats", []))
	chosen.append_array(_character.get("flaws", []))
	lines.append("Feats and flaws")
	var shown := 0
	for id in chosen:
		# Saved characters store ids only; names come from the data table.
		for entry in GameData.feats_and_flaws():
			if str(entry.get("id", "")) == str(id):
				lines.append("  %s: %s" % [entry.get("name", id), entry.get("description", "")])
				shown += 1
	if shown == 0:
		lines.append("  (none)")
	lines.append("")
	lines.append(GameData.build_label())
	return "\n".join(lines)


func _on_new_character_pressed() -> void:
	Store.delete()
	get_tree().reload_current_scene()
