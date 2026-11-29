extends Control
## Root screen. Shows character creation on first launch, then the game.
##
## Game layout (portrait), top to bottom:
##   1. the game world (fills all remaining space; nothing overlays the controls)
##   2. a strip with life (LP) and mana (MP) bars
##   3. a strip of menu buttons (inventory, map, quests, character sheet, skills)
##   4. the control panel: d-pad on the left, action buttons on the right
## Menu panels open over the world area only.

const IslandScript = preload("res://scripts/world/island.gd")
const WorldGen = preload("res://scripts/world/world_gen.gd")
const Biomes = preload("res://scripts/world/biomes.gd")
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

# The world: a graph of islands. Only the current island is loaded.
var _world: Dictionary = {}
var _island: Node2D
var _island_id := 0
var _viewport: SubViewport
var _camera: Camera2D
var _loading: ColorRect
var _loading_label: Label
var _debug_label: Label
var _debug_timer := 0.0
var _traveling := false
var _arrived_at_msec := 0
var _move_dir := Vector2.ZERO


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
	_build_loading_screen()
	_enter_island(0, -1)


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

	_viewport = SubViewport.new()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(_viewport)

	_world = WorldGen.generate_world(WorldGen.load_or_create_seed())

	_player = PlayerScript.new()
	_player.setup(str(_character.get("sprite_id", "adventurer")))

	_camera = Camera2D.new()
	_camera.zoom = Vector2(WORLD_ZOOM, WORLD_ZOOM)
	_camera.offset = Vector2(0, -14)
	_player.add_child(_camera)

	_toast_label = Label.new()
	_toast_label.visible = false
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 18)
	_toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_toast_label.add_theme_constant_override("outline_size", 5)
	area.add_child(_toast_label)
	_toast_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 10)

	_debug_label = Label.new()
	_debug_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_debug_label.add_theme_font_size_override("font_size", 10)
	_debug_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_debug_label.add_theme_constant_override("outline_size", 3)
	_debug_label.position = Vector2(6, 4)
	area.add_child(_debug_label)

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
	_move_dir = direction
	if not _traveling:
		_player.move_input = direction


func _on_action_pressed(kind: String) -> void:
	if kind == "interact" and _island != null and not _traveling:
		var place: Node2D = _island.nearest_location(_player.global_position, 90.0)
		if place != null:
			_toast("%s: %s (not implemented yet)" % [place.kind_label(), place.display_name])
		else:
			_toast("Nothing to interact with here")
		return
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
	elif panel_id == "map":
		_panel_title.text = "World map"
		_panel_body.text = _map_text()
		_panel_extra.visible = false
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


# --- Islands and travel ----------------------------------------------------


func _island_spec(island_id: int) -> Dictionary:
	return (_world["islands"] as Array)[island_id]


## Loads an island (generating it from its seed) and puts the player on it,
## at the given exit's arrival spot, or at the island centre if exit_id is -1.
func _enter_island(island_id: int, exit_id: int) -> void:
	if _island != null:
		_island.remove_entity(_player)
		_viewport.remove_child(_island)
		_island.queue_free()
	_island_id = island_id
	_island = IslandScript.new()
	_island.spec = _island_spec(island_id)
	_viewport.add_child(_island)
	_island.generate()
	_island.exit_entered.connect(_on_exit_entered)
	_island.add_entity(_player)
	_player.position = _island.spawn_for_exit(exit_id)
	_player.velocity = Vector2.ZERO
	var bounds: Rect2 = _island.bounds()
	_camera.limit_left = int(bounds.position.x)
	_camera.limit_top = int(bounds.position.y)
	_camera.limit_right = int(bounds.end.x)
	_camera.limit_bottom = int(bounds.end.y)
	_camera.make_current()
	_camera.force_update_scroll()
	_arrived_at_msec = Time.get_ticks_msec()


func _on_exit_entered(info: Dictionary) -> void:
	if _traveling or Time.get_ticks_msec() - _arrived_at_msec < 1500:
		return
	_travel(info)


func _travel(info: Dictionary) -> void:
	_traveling = true
	_player.move_input = Vector2.ZERO
	_player.set_physics_process(false)
	var target: Dictionary = _island_spec(int(info["to_island"]))
	_loading_label.text = "Travelling to %s...\n%s" % [target["name"], Biomes.get_biome(str(target["biome"]))["name"]]
	_loading.visible = true
	var fade_in := create_tween()
	fade_in.tween_property(_loading, "modulate:a", 1.0, 0.25)
	await fade_in.finished
	# Let the loading screen draw before the (blocking) generation starts.
	await get_tree().process_frame
	await get_tree().process_frame
	_enter_island(int(info["to_island"]), int(info["to_exit"]))
	var fade_out := create_tween()
	fade_out.tween_property(_loading, "modulate:a", 0.0, 0.25)
	await fade_out.finished
	_loading.visible = false
	_player.set_physics_process(true)
	_player.move_input = _move_dir
	_traveling = false


func _build_loading_screen() -> void:
	_loading = ColorRect.new()
	_loading.color = Color(0.05, 0.04, 0.05)
	_loading.visible = false
	_loading.modulate.a = 0.0
	_loading.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_loading)
	_loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_label = UiTheme.ink_label("", 24)
	_loading_label.add_theme_color_override("font_color", UiTheme.CREAM)
	_loading_label.add_theme_font_override("font", UiTheme.title_font())
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading.add_child(_loading_label)
	_loading_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)


func _map_text() -> String:
	var lines: PackedStringArray = []
	for island in _world["islands"]:
		var marker := "  <- you are here" if int(island["id"]) == _island_id else ""
		lines.append(
			(
				"%s (%s, %s, %dx%d)%s"
				% [
					island["name"],
					Biomes.get_biome(str(island["biome"]))["name"],
					island["size"],
					int(island["cols"]),
					int(island["rows"]),
					marker
				]
			)
		)
		for exit_info in island["exits"]:
			lines.append("    exit to %s" % exit_info["to_name"])
	lines.append("")
	lines.append("(Prototype map: a list for now.)")
	return "\n".join(lines)


func _process(delta: float) -> void:
	_debug_timer += delta
	if _debug_timer < 0.5 or _debug_label == null or _island == null:
		return
	_debug_timer = 0.0
	_debug_label.text = (
		"FPS %d | island %s %dx%d | gen %d ms | props %d | nodes %d"
		% [
			int(Performance.get_monitor(Performance.TIME_FPS)),
			str(_island.spec["name"]),
			_island.cols,
			_island.rows,
			_island.gen_ms,
			_island.prop_count,
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		]
	)
