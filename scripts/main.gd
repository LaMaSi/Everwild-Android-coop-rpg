extends Control
## Root screen layout.
##
## Portrait layout: the game world fills the top part of the screen and a
## persistent toolbar (d-pad + menu buttons) sits below it. The toolbar never
## overlays the world; menu panels open over the world area only.

const ChunkScript = preload("res://scripts/world/chunk.gd")
const PlayerScript = preload("res://scripts/world/player.gd")
const DPadScript = preload("res://scripts/ui/dpad.gd")

const TOOLBAR_HEIGHT := 170.0
const WORLD_ZOOM := 1.0

const PANELS := {
	"inventory": ["Inventory", "Your items will appear here.\n\n(Not implemented yet.)"],
	"map": ["World map", "The map of the world will appear here.\n\n(Not implemented yet.)"],
	"quests": ["Quest log", "Your quests will appear here.\n\n(Not implemented yet.)"],
}

var _player: CharacterBody2D
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: Label
var _active_panel: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_child(_build_world_area())
	column.add_child(_build_toolbar())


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
	_player.setup("adventurer")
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

	_build_panel(area)
	return area


func _build_panel(parent: Control) -> void:
	_panel = PanelContainer.new()
	_panel.visible = false
	parent.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_panel.add_child(box)

	_panel_title = Label.new()
	_panel_title.add_theme_font_size_override("font_size", 24)
	box.add_child(_panel_title)

	_panel_body = Label.new()
	_panel_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_panel_body)

	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(0, 44)
	close.pressed.connect(_close_panel)
	box.add_child(close)


func _build_toolbar() -> Control:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, TOOLBAR_HEIGHT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.12, 0.16)
	style.border_width_top = 3
	style.border_color = Color(0.45, 0.38, 0.22)
	bar.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 10)
	bar.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	margin.add_child(row)

	var dpad = DPadScript.new()
	dpad.custom_minimum_size = Vector2(150, 150)
	dpad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dpad.direction_changed.connect(_on_dpad_direction)
	row.add_child(dpad)

	var buttons := VBoxContainer.new()
	buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	row.add_child(buttons)

	for entry in [["inventory", "Inventory"], ["map", "World map"], ["quests", "Quest log"]]:
		var button := Button.new()
		button.text = entry[1]
		button.custom_minimum_size = Vector2(0, 44)
		button.pressed.connect(_toggle_panel.bind(entry[0]))
		buttons.add_child(button)

	return bar


func _on_dpad_direction(direction: Vector2) -> void:
	# The player only receives a "move command". It never reads touch input
	# directly, so a remote player could later send the same command.
	_player.move_input = direction


func _toggle_panel(panel_id: String) -> void:
	if _active_panel == panel_id:
		_close_panel()
		return
	_active_panel = panel_id
	_panel_title.text = PANELS[panel_id][0]
	_panel_body.text = PANELS[panel_id][1]
	_panel.visible = true


func _close_panel() -> void:
	_active_panel = ""
	_panel.visible = false
