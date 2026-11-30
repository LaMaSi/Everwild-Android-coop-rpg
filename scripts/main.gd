extends Control
## Root screen. Continues the last world and character, or opens the main menu
## (first launch). The menu is also reachable from the "..." button in the game.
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
const MainMenuScript = preload("res://scripts/ui/main_menu.gd")
const GameData = preload("res://scripts/character/game_data.gd")
const Store = preload("res://scripts/character/character_store.gd")
const WorldStore = preload("res://scripts/world/world_store.gd")
const SessionStore = preload("res://scripts/character/session_store.gd")
const Stats = preload("res://scripts/character/character_stats.gd")
const FloatingText = preload("res://scripts/world/floating_text.gd")
const BadgeArrowScript = preload("res://scripts/ui/badge_arrow.gd")
const GradientBarScript = preload("res://scripts/ui/gradient_bar.gd")
const CharacterSprites = preload("res://scripts/character/character_sprites.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const Quests = preload("res://scripts/character/quests.gd")
const CoopScript = preload("res://scripts/net/coop.gd")
const DiscoveryScript = preload("res://scripts/net/lan_discovery.gd")
const IslandMapScript = preload("res://scripts/ui/island_map.gd")
const COIN_TEXTURE := "res://assets/ui/coin.png"
const SAVE_INTERVAL := 12.0

const WORLD_ZOOM := 1.0
const CONTROLS_HEIGHT := 190.0
## Menu panels cover the lower part of the world; the top part stays visible and
## the camera shifts so the player is always in it.
const PANEL_TOP := 0.42
const PANEL_SLIDE_TIME := 0.22

const MENU_BUTTONS := [
	["inventory", "Items"],
	["map", "Map"],
	["quests", "Quests"],
	["character", "Status"],
	["skills", "Skills"],
	["menu", "•••"],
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
var _world_record: Dictionary = {}
var _game_root: Control
var _menu: Control
var _player: CharacterBody2D
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: Label
var _panel_actions: VBoxContainer
var _life_row: Control
var _level_label: Label
var _death_screen: ColorRect
var _xp_bar: Control
var _world_area: Control
var _status_glow: Panel
var _status_tween: Tween
var _panel_tween: Tween
var _panel_open := false
## Attribute points the player has placed but not yet confirmed: stat -> count.
var _pending: Dictionary = {}
var _prompt: PanelContainer
var _status_button: Button
var _status_arrow: Control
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
var _mana_row: Control
var _gold_label: Label
var _state_dirty := false
var _save_timer := 0.0
var _reveal_timer := 0.0
var _shop_open := false
var _shop_id := "travelling_merchant"
var _selected_slot := ""
var _choosing := false
var _choice_overlay: Control
var _action_buttons: Dictionary = {}
var _insets := Vector4.ZERO
var _coop: Node
var _client_mode := false
var _net_info: Dictionary = {}
var _net_state: Dictionary = {}
var _join_character: Dictionary = {}
var _connect_overlay: Control
var _join_ip := ""
var _objective_label: Label
var _dialogue_npc: Node2D
var _waiting_for_guest := false


func _ready() -> void:
	# How big one interface unit is on this phone: pixel-font sizes are chosen from it.
	var window_size := get_window().size
	UiTheme.ui_scale = maxf(1.0, minf(float(window_size.x) / 360.0, float(window_size.y) / 720.0))
	theme = UiTheme.build()
	_insets = _safe_insets()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Store.migrate_legacy()
	WorldStore.migrate_legacy()
	_coop = CoopScript.new()
	_coop.name = "Coop"
	add_child(_coop)
	_coop.joined.connect(_on_coop_joined)
	_coop.join_failed.connect(_on_coop_join_failed)
	_coop.connection_lost.connect(_on_coop_connection_lost)
	_coop.peer_joined.connect(func(guest_name: String) -> void: _toast("%s joined your world!" % guest_name))
	_coop.peer_left.connect(_on_coop_peer_left)
	_coop.travel_answered.connect(_on_coop_travel_answered)
	_coop.offer_cancelled.connect(_on_coop_offer_cancelled)
	_coop.damage_received.connect(
		func(amount: int, direction: Vector2) -> void:
			if _player != null:
				_player.take_damage(amount, direction)
	)
	_coop.kill_reward.connect(
		func(xp: int, gold: int, variant: String) -> void:
			if _player != null:
				_grant_rewards(xp, gold, _player.global_position + Vector2(0, -6))
				_quest_event(Quests.on_kill(_character, variant))
	)
	_coop.travel_offered.connect(_on_coop_travel_offered)
	_coop.travel_go.connect(_on_coop_travel_go)
	_coop.travel_requested.connect(_on_coop_travel_requested)
	_coop.travel_refused.connect(func() -> void: _toast("%s would rather stay. Trip cancelled." % _coop.host_name))

	var last := SessionStore.load_last()
	var record := WorldStore.load_world(str(last.get("world_id", "")))
	var character := Store.load_character(str(last.get("character_id", "")))
	if record.is_empty() or character.is_empty():
		# Nothing remembered: carry on automatically only if there is no choice to make.
		var worlds := WorldStore.list_worlds()
		var characters := Store.list_characters()
		if worlds.size() == 1 and characters.size() == 1:
			record = worlds[0]
			character = characters[0]
	if record.is_empty() or character.is_empty():
		_open_menu(false)
	else:
		_start_game(record, character)


## Starts (or restarts) the game in the given world with the given character.
## Space (in interface units) the phone's notch, rounded corners and gesture bar
## take: x = left, y = top, z = right, w = bottom.
func _safe_insets() -> Vector4:
	var screen := DisplayServer.screen_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0 or screen.x <= 0:
		return Vector4.ZERO
	var unit := maxf(0.01, minf(float(screen.x) / 360.0, float(screen.y) / 720.0))
	return Vector4(
		maxf(0.0, float(safe.position.x)) / unit,
		maxf(0.0, float(safe.position.y)) / unit,
		maxf(0.0, float(screen.x - safe.end.x)) / unit,
		maxf(0.0, float(screen.y - safe.end.y)) / unit
	)


## Side margin that keeps HUD parts away from notches and rounded corners.
func _edge(minimum: float) -> int:
	return int(maxf(minimum, maxf(_insets.x, _insets.z) + 6.0))


func _start_game(record: Dictionary, character: Dictionary, as_guest: bool = false) -> void:
	# Where to continue: the place the previous character stood (same world), or
	# the one this character last saved in this world.
	var start := {}
	if as_guest:
		start = {}
	elif _player != null and _island != null and str(_world_record.get("id", "")) == str(record.get("id", "")):
		start = _current_location()
	else:
		var saved: Dictionary = character.get("locations", {})
		start = saved.get(str(record.get("id", "")), {})
	_teardown_game()
	_client_mode = as_guest
	if not as_guest:
		_coop.stop()
	_world_record = record
	_character = character
	SessionStore.save_last(str(record.get("id", "")), str(character.get("id", "")))

	_game_root = Control.new()
	add_child(_game_root)
	_game_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	_game_root.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_child(_build_world_area())
	column.add_child(_build_vitals_strip())
	column.add_child(_build_xp_bar())
	column.add_child(_build_menu_strip())
	column.add_child(_build_controls_panel())
	_build_loading_screen()
	_build_death_screen()
	var start_island := int(start.get("island", 0))
	if as_guest:
		start_island = int(_net_info.get("island_id", 0))
		_net_state = _net_info.get("state", {})
	else:
		_coop.start_host(str(record.get("name", "World")), int(record.get("seed", 1)), character)
	if start_island < 0 or start_island >= _world["islands"].size():
		start_island = 0
	_enter_island(start_island, -1)
	if start.has("x"):
		var spot := Vector2(float(start["x"]), float(start["y"]))
		if _island.bounds().has_point(spot):
			_player.position = spot
			_camera.force_update_scroll()
			_reveal_now()


func _teardown_game() -> void:
	if _game_root != null and _island != null:
		_save_world_now()
	_mana_row = null
	_gold_label = null
	_choosing = false
	_choice_overlay = null
	_waiting_for_guest = false
	_objective_label = null
	_dialogue_npc = null
	_action_buttons.clear()
	Engine.time_scale = 1.0
	_shop_open = false
	_state_dirty = false
	if _game_root != null:
		_game_root.queue_free()
	_game_root = null
	_island = null
	_player = null
	_viewport = null
	_camera = null
	_debug_label = null
	if _status_tween != null:
		_status_tween.kill()
	_xp_bar = null
	_world_area = null
	_status_button = null
	_status_arrow = null
	_status_glow = null
	_status_tween = null
	_panel_tween = null
	_panel_open = false
	_pending.clear()
	_prompt = null
	_panel = null
	_active_panel = ""
	_traveling = false
	_move_dir = Vector2.ZERO


func _open_menu(in_game: bool) -> void:
	if _menu != null:
		return
	if _pending_total() > 0:
		_after_pending_decision(_open_menu.bind(in_game))
		return
	if _game_root != null and _island != null:
		_save_world_now()
	if _game_root != null:
		_game_root.visible = false
		# The full-screen menu is for leaving or switching the game, so the world
		# behind it stands still (nothing attacks you while you pick a character).
		_game_root.process_mode = Node.PROCESS_MODE_DISABLED
		if _player != null:
			_player.move_input = Vector2.ZERO
	_menu = MainMenuScript.new()
	_menu.in_game = in_game
	_menu.current_world = _world_record
	_menu.current_character_id = str(_character.get("id", ""))
	_menu.in_client = _client_mode
	_menu.coop_hint = _coop_hint()
	_menu.join_chosen.connect(_on_join_chosen)
	_menu.closed.connect(_close_menu)
	_menu.host_chosen.connect(_on_host_chosen)
	add_child(_menu)


func _close_menu() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null
	if _game_root != null:
		_game_root.visible = true
		_game_root.process_mode = Node.PROCESS_MODE_INHERIT


func _on_host_chosen(record: Dictionary, character: Dictionary) -> void:
	_close_menu()
	_start_game(record, character)


# --- World ---------------------------------------------------------------


func _build_world_area() -> Control:
	var area := Control.new()
	area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.clip_contents = true
	_world_area = area

	var container := SubViewportContainer.new()
	container.stretch = true
	area.add_child(container)
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_viewport = SubViewport.new()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(_viewport)

	_world = WorldGen.generate_world(int(_world_record.get("seed", 1)))

	_player = PlayerScript.new()
	_player.setup(str(_character.get("sprite_id", "adventurer")), CharacterSprites.for_character(_character))
	var weapon := Stats.equipped_weapon(_character)
	_player.set_weapon(weapon, Stats.weapon_damage(_character, weapon))
	_player.set_health_values(Stats.max_life(_character))
	_player.mana_regen = float(GameData.rules().get("mana_regen_per_second", 0.7))
	_player.mana_changed.connect(_on_mana_changed)
	_player.set_mana_values(Stats.max_mana(_character))
	var spark: Dictionary = Stats.spell("spark")
	_player.set_spell(spark, Stats.spell_damage(_character, spark))
	_player.health_changed.connect(_on_health_changed)
	_player.died.connect(_on_player_died)
	_player.hit_landed.connect(_on_hit_landed)
	_player.swung.connect(func() -> void: _coop.send_swing(Stats.equipped_weapon_id(_character), _player.facing))

	_camera = Camera2D.new()
	_camera.zoom = Vector2(WORLD_ZOOM, WORLD_ZOOM)
	_camera.offset = Vector2(0, -14)
	_player.add_child(_camera)

	_toast_label = Label.new()
	_toast_label.visible = false
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", UiTheme.fs(18))
	_toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_toast_label.add_theme_constant_override("outline_size", 5)
	area.add_child(_toast_label)
	_toast_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 10)

	_debug_label = Label.new()
	_debug_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_debug_label.add_theme_font_size_override("font_size", 10)
	# The benchmark line is long, so it keeps a small plain font.
	_debug_label.add_theme_font_override("font", ThemeDB.fallback_font)
	_debug_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_debug_label.add_theme_constant_override("outline_size", 3)
	_debug_label.position = Vector2(maxf(6.0, _insets.x + 8.0), maxf(4.0, _insets.y + 4.0))
	area.add_child(_debug_label)

	_build_gold_hud(area)
	_build_panel(area)
	return area


## The coin counter in the top right corner of the world view.
func _build_gold_hud(area: Control) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	area.add_child(row)
	# Phones with a notch and round corners hide the very corner, so it sits lower and inwards.
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 0)
	row.position = Vector2(maxf(22.0, _insets.x + 14.0), maxf(44.0, _insets.y + 10.0))
	var coin := TextureRect.new()
	coin.texture = load(COIN_TEXTURE)
	coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin.custom_minimum_size = Vector2(22, 22)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(coin)
	_gold_label = Label.new()
	_gold_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gold_label.add_theme_font_size_override("font_size", UiTheme.fs(16))
	_gold_label.add_theme_color_override("font_color", UiTheme.GOLD)
	_gold_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_gold_label.add_theme_constant_override("outline_size", 4)
	_gold_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_gold_label)
	_update_gold()
	_objective_label = Label.new()
	_objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_label.add_theme_font_size_override("font_size", UiTheme.fs(13))
	_objective_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
	_objective_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_objective_label.add_theme_constant_override("outline_size", 4)
	area.add_child(_objective_label)
	_objective_label.position = row.position + Vector2(0, 28)
	_update_objective()


## The first task being worked on, shown under the coin counter.
func _update_objective() -> void:
	if _objective_label == null:
		return
	var open := Quests.active(_character)
	if open.is_empty():
		_objective_label.visible = false
		return
	var quest_id := str(open[0])
	var title := str(Quests.definition(quest_id).get("title", "Task"))
	_objective_label.visible = true
	if Quests.status(_character, quest_id) == "ready":
		_objective_label.text = "%s: hand it in!" % title
	else:
		_objective_label.text = "%s: %s" % [title, Quests.progress_text(_character, quest_id)]


## Call after something that may move a task along (a kill, a visit, a talk).
func _quest_event(newly_ready: Array) -> void:
	for quest_id in newly_ready:
		_toast("%s: ready to hand in!" % str(Quests.definition(str(quest_id)).get("title", "Task")))
	_update_objective()
	Store.save_character(_character)
	if _active_panel == "quests":
		_show_quests()


func _update_gold() -> void:
	if _gold_label != null:
		_gold_label.text = str(Stats.gold(_character))


func _build_panel(parent: Control) -> void:
	_panel = UiTheme.parchment_panel()
	_panel.visible = false
	parent.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	_panel.anchor_top = 1.0  # closed: just below the world; it slides up to PANEL_TOP
	_panel.offset_top = 0.0
	# Only the parchment background is see-through, not the text on it.
	_panel.self_modulate = Color(1, 1, 1, 0.9)
	# Tighter than the default so more fits (the panel is short).
	var style := UiTheme.parchment_style()
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	_panel.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)

	# One slim header row: the title and a close button, instead of a big
	# heading, a divider and a bottom button.
	var header := HBoxContainer.new()
	box.add_child(header)
	_panel_title = UiTheme.ink_label("", 18, false)
	_panel_title.add_theme_font_override("font", UiTheme.title_font())
	_panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_panel_title)
	var close := Button.new()
	close.text = "X"
	close.custom_minimum_size = Vector2(44, 32)
	close.pressed.connect(_close_panel)
	header.add_child(close)

	# Everything else scrolls, so long panels (the status) never get cut off.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	# A little space on the right, so the scrollbar does not touch the content.
	var padding := MarginContainer.new()
	padding.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	padding.add_theme_constant_override("margin_right", 12)
	scroll.add_child(padding)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 6)
	padding.add_child(content)

	# Extra controls for a panel (the status panel's attribute rows) come first.
	_panel_actions = VBoxContainer.new()
	_panel_actions.add_theme_constant_override("separation", 2)
	content.add_child(_panel_actions)

	_panel_body = UiTheme.ink_label("", 15)
	content.add_child(_panel_body)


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
	var margin := _margin(_edge(10.0), 5)
	strip.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	margin.add_child(row)

	_level_label = Label.new()
	_level_label.add_theme_font_size_override("font_size", UiTheme.fs(13))
	_level_label.add_theme_color_override("font_color", UiTheme.GOLD)
	row.add_child(_level_label)

	var max_life: int = Stats.max_life(_character)
	var max_mana: int = Stats.max_mana(_character)
	_life_row = _make_bar("LP", Color(0.50, 0.09, 0.14), Color(0.90, 0.28, 0.32), max_life, max_life)
	row.add_child(_life_row)
	_mana_row = _make_bar("MP", Color(0.14, 0.24, 0.55), Color(0.40, 0.62, 0.97), max_mana, max_mana)
	row.add_child(_mana_row)
	_update_level_label()
	_update_life_bar()
	return strip


func _make_bar(label_text: String, color_left: Color, color_right: Color, current: int, maximum: int) -> Control:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)

	var name_label := Label.new()
	name_label.text = label_text
	row.add_child(name_label)

	var bar := GradientBarScript.new()
	bar.configure(color_left, color_right, 14.0)
	bar.set_progress(current, maximum)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)

	var value_label := Label.new()
	value_label.text = "%d/%d" % [current, maximum]
	value_label.add_theme_font_size_override("font_size", UiTheme.fs(12))
	row.add_child(value_label)
	row.set_meta("bar", bar)
	row.set_meta("value_label", value_label)
	return row


func _build_xp_bar() -> Control:
	_xp_bar = GradientBarScript.new()
	_xp_bar.configure(Color(0.30, 0.35, 0.60), Color(0.62, 0.70, 0.96), 5.0)
	_update_xp_bar()
	return _xp_bar


func _update_xp_bar() -> void:
	if not is_instance_valid(_xp_bar):
		return
	# The same green as the Status button while there are points to spend.
	if Stats.unspent_points(_character) > 0:
		_xp_bar.configure(Color(0.16, 0.50, 0.32), Color(0.45, 0.95, 0.60), 5.0)
	else:
		_xp_bar.configure(Color(0.30, 0.35, 0.60), Color(0.62, 0.70, 0.96), 5.0)
	if Stats.is_max_level(_character):
		_xp_bar.set_progress(1.0, 1.0)
	else:
		_xp_bar.set_progress(Stats.xp(_character), Stats.xp_needed(Stats.level(_character)))


## A green pulsing glow and arrow on the Status button while there are points to
## spend (green, so it is not confused with the gold of a selected item).
func _update_status_badge() -> void:
	if not is_instance_valid(_status_button):
		return
	var has_points := Stats.unspent_points(_character) > 0
	_update_xp_bar()
	_status_arrow.visible = has_points
	_status_glow.visible = has_points
	if has_points:
		if _status_tween == null or not _status_tween.is_valid():
			_status_tween = create_tween().set_loops()
			_status_tween.tween_property(_status_glow, "modulate:a", 0.3, 0.7)
			_status_tween.tween_property(_status_glow, "modulate:a", 1.0, 0.7)
	elif _status_tween != null:
		_status_tween.kill()
		_status_tween = null


## Level-up celebration: the bar fills and flares, and confetti flies in from the
## edges of the game area.
func _play_level_up_effect() -> void:
	if not is_instance_valid(_xp_bar):
		return
	_xp_bar.set_progress(1.0, 1.0)
	_xp_bar.play_flash()
	_play_confetti()
	await get_tree().create_timer(0.7).timeout
	_update_xp_bar()


func _play_confetti() -> void:
	if not is_instance_valid(_world_area):
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var area_size := _world_area.size
	var colors := [
		Color(1.0, 0.82, 0.25),
		Color(0.95, 0.3, 0.35),
		Color(0.35, 0.75, 1.0),
		Color(0.5, 0.9, 0.5),
		Color(0.95, 0.5, 0.85),
		Color(1.0, 1.0, 1.0),
	]
	for i in 60:
		var piece := ColorRect.new()
		piece.color = colors[rng.randi() % colors.size()]
		piece.size = Vector2(rng.randf_range(4.0, 8.0), rng.randf_range(3.0, 5.0))
		piece.pivot_offset = piece.size * 0.5
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var edge := rng.randi() % 3
		var start := Vector2.ZERO
		var inward := Vector2.ZERO
		if edge == 0:
			start = Vector2(-6.0, rng.randf_range(0.0, area_size.y * 0.8))
			inward = Vector2(1, 0)
		elif edge == 1:
			start = Vector2(area_size.x + 2.0, rng.randf_range(0.0, area_size.y * 0.8))
			inward = Vector2(-1, 0)
		else:
			start = Vector2(rng.randf_range(0.0, area_size.x), -6.0)
			inward = Vector2(0, 1)
		piece.position = start
		_world_area.add_child(piece)
		var target := start + inward * rng.randf_range(70.0, 190.0) + Vector2(rng.randf_range(-30.0, 30.0), rng.randf_range(60.0, 170.0))
		var duration := rng.randf_range(0.9, 1.6)
		var tween := piece.create_tween()
		tween.set_parallel(true)
		tween.tween_property(piece, "position:x", target.x, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(piece, "position:y", target.y, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(piece, "rotation", rng.randf_range(-7.0, 7.0), duration)
		tween.tween_property(piece, "modulate:a", 0.0, duration * 0.4).set_delay(duration * 0.6)
		tween.chain().tween_callback(piece.queue_free)


func _build_menu_strip() -> Control:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", _panel_style(2))
	var margin := _margin(_edge(8.0), 4)
	strip.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	margin.add_child(row)
	for entry in MENU_BUTTONS:
		var button := Button.new()
		button.text = entry[1]
		button.custom_minimum_size = Vector2(0, 40)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", UiTheme.fs(14))
		UiTheme.compact(button)
		if entry[0] == "menu":
			# The dots come from the headline font, which has them.
			button.add_theme_font_override("font", UiTheme.title_font())
		if entry[0] == "menu":
			button.pressed.connect(_open_menu.bind(true))
		else:
			button.pressed.connect(_toggle_panel.bind(entry[0]))
		row.add_child(button)
		if entry[0] == "character":
			_status_button = button
			button.text = ""
			# The text and the arrow sit side by side, centred in the button.
			var content := HBoxContainer.new()
			content.alignment = BoxContainer.ALIGNMENT_CENTER
			content.add_theme_constant_override("separation", 3)
			content.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(content)
			content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var status_text := Label.new()
			status_text.text = str(entry[1])
			status_text.add_theme_font_size_override("font_size", UiTheme.fs(14))
			status_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
			status_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			content.add_child(status_text)
			_status_arrow = BadgeArrowScript.new()
			_status_arrow.visible = false
			_status_arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			content.add_child(_status_arrow)
			# A soft pulsing green glow around the button.
			_status_glow = Panel.new()
			_status_glow.visible = false
			_status_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var glow := StyleBoxFlat.new()
			glow.bg_color = Color(0, 0, 0, 0)
			glow.border_color = Color(0.45, 0.95, 0.6)
			glow.set_border_width_all(2)
			glow.set_corner_radius_all(6)
			glow.shadow_color = Color(0.4, 1.0, 0.6, 0.55)
			glow.shadow_size = 7
			_status_glow.add_theme_stylebox_override("panel", glow)
			button.add_child(_status_glow)
			_status_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_update_status_badge()
	return strip


func _build_controls_panel() -> Control:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, CONTROLS_HEIGHT)
	bar.add_theme_stylebox_override("panel", _panel_style(2))
	var margin := _margin(_edge(16.0), 10)
	margin.add_theme_constant_override("margin_bottom", int(maxf(10.0, _insets.w + 6.0)))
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
		_action_buttons[str(spec[0])] = button
	return bar


# --- Actions and panels --------------------------------------------------


func _on_dpad_direction(direction: Vector2) -> void:
	# The player only receives a "move command". It never reads touch input
	# directly, so a remote player could later send the same command.
	_move_dir = direction
	if not _traveling:
		_player.move_input = direction


func _on_action_pressed(kind: String) -> void:
	if _player == null or _traveling:
		return
	match kind:
		"attack":
			_player.attack()
		"dodge":
			_player.dodge()
		"spell":
			_player.cast_spell()
		"interact":
			_interact()
		_:
			_toast("%s (not implemented yet)" % ACTION_NAMES.get(kind, kind))


func _interact() -> void:
	var plant: Node2D = _island.nearest_in_group("plants", _player.global_position, 38.0)
	if plant != null:
		var item_id: String = plant.harvest()
		if item_id != "":
			Stats.add_item(_character, item_id)
			Store.save_character(_character)
			var info: Dictionary = GameData.items().get(item_id, {})
			FloatingText.spawn_pickup(
				_player.get_parent(), plant.global_position + Vector2(0, -22), "res://assets/world/plant_%s.png" % item_id, "+1 %s" % str(info.get("name", item_id))
			)
			if _active_panel == "inventory":
				_show_inventory()
		return
	var npc: Node2D = _island.nearest_in_group("npcs", _player.global_position, 70.0)
	if npc != null:
		_talk_to(npc)
		return
	var merchant: Node2D = _island.nearest_in_group("merchants", _player.global_position, 110.0)
	if merchant != null:
		_open_shop()
		return
	var place: Node2D = _island.nearest_location(_player.global_position, 90.0)
	if place != null and place.kind == "village":
		_toast("Welcome to %s! Step through a door to look inside." % place.display_name)
	elif place != null:
		_toast("%s: %s (not implemented yet)" % [place.kind_label(), place.display_name])
	else:
		_toast("Nothing to interact with here")


func _toast(text: String) -> void:
	_toast_label.text = text
	_toast_label.visible = true
	_toast_token += 1
	var token := _toast_token
	await get_tree().create_timer(1.0).timeout
	if token == _toast_token:
		_toast_label.visible = false


func _toggle_panel(panel_id: String) -> void:
	# Leaving the status panel with unconfirmed points asks what to do with them.
	if _active_panel == "character" and _pending_total() > 0:
		_after_pending_decision(_toggle_panel.bind(panel_id))
		return
	if _active_panel == panel_id:
		_close_panel()
		return
	_active_panel = panel_id
	_clear_panel_actions()
	if panel_id == "character":
		_show_sheet()
	elif panel_id == "map":
		_show_map()
	elif panel_id == "inventory":
		_show_inventory()
	elif panel_id == "quests":
		_show_quests()
	else:
		_panel_title.text = PANELS[panel_id][0]
		_panel_body.text = PANELS[panel_id][1]
	if not _panel_open:
		_panel_open = true
		_slide_panel(true)


func _close_panel() -> void:
	_shop_open = false
	if _pending_total() > 0:
		_after_pending_decision(_close_panel)
		return
	_active_panel = ""
	if _panel_open:
		_panel_open = false
		_slide_panel(false)


## The panel and the camera move together, so the two feel like one motion.
func _slide_panel(opening: bool) -> void:
	if _panel_tween != null and _panel_tween.is_valid():
		_panel_tween.kill()
	_panel.visible = true
	_panel_tween = create_tween()
	_panel_tween.tween_property(_panel, "anchor_top", PANEL_TOP if opening else 1.0, PANEL_SLIDE_TIME).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_OUT)
	if not opening:
		_panel_tween.tween_callback(func(): _panel.visible = false)
	_shift_camera(opening)


## Moves the view so the player stays in the visible strip above an open panel.
func _shift_camera(panel_open: bool) -> void:
	if _camera == null or _viewport == null:
		return
	var shift := 0.0
	if panel_open:
		shift = (0.5 - PANEL_TOP * 0.5) * float(_viewport.size.y) / WORLD_ZOOM
	var tween := create_tween()
	tween.tween_property(_camera, "offset", Vector2(0, -14.0 + shift), PANEL_SLIDE_TIME).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_OUT)


func _clear_panel_actions() -> void:
	for child in _panel_actions.get_children():
		_panel_actions.remove_child(child)
		child.queue_free()


func _character_text() -> String:
	var lines: PackedStringArray = []
	lines.append("Name: %s" % str(_character.get("name", "?")))
	var current_level := Stats.level(_character)
	if Stats.is_max_level(_character):
		lines.append("Level %d (maximum)" % current_level)
	else:
		lines.append("Level %d    XP %d / %d" % [current_level, Stats.xp(_character), Stats.xp_needed(current_level)])
	lines.append("Life %d / %d" % [_player.health, _player.max_health])
	lines.append("Weapon: %s (damage %d)" % [str(Stats.equipped_weapon(_character).get("name", "none")), _player.attack_damage])
	var ambition_line := Quests.ambition_text(_character)
	if ambition_line != "":
		lines.append(ambition_line)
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


## The character sheet: details as text, then the attributes. With unspent
## points (earned by levelling up) each attribute gets a "+" button.
func _pending_total() -> int:
	var total := 0
	for stat in _pending:
		total += int(_pending[stat])
	return total


## The status panel. Points are placed with "+" and taken back with "-", and only
## count once confirmed (the Confirm button, or when leaving the panel).
func _show_sheet() -> void:
	_panel_title.text = "Status"
	_panel_body.text = _character_text()
	_clear_panel_actions()
	var unspent := Stats.unspent_points(_character)
	var points_left := unspent - _pending_total()
	var heading := "Attributes"
	if unspent > 0:
		heading += "   (%d point%s to place)" % [points_left, "" if points_left == 1 else "s"]
	_panel_actions.add_child(UiTheme.ink_label(heading, 16))
	var rules := GameData.rules()
	var info: Dictionary = rules.get("stat_info", {})
	var cap := int(rules.get("stat_cap", 10))
	for stat_variant in rules.get("stats", []):
		var stat := str(stat_variant)
		var stat_info: Dictionary = info.get(stat, {})
		var added := int(_pending.get(stat, 0))
		var current := Stats.attribute(_character, stat)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var name_label := UiTheme.ink_label(str(stat_info.get("name", stat.capitalize())), 16)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(name_label)
		if unspent > 0:
			var minus := Button.new()
			minus.text = "-"
			minus.custom_minimum_size = Vector2(40, 34)
			minus.disabled = added <= 0
			minus.pressed.connect(_change_pending.bind(stat, -1))
			row.add_child(minus)
		var value_text := str(current + added)
		var value_label := UiTheme.ink_label(value_text, 16, false)
		value_label.custom_minimum_size = Vector2(30, 0)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if added > 0:
			value_label.add_theme_color_override("font_color", Color(0.10, 0.45, 0.20))
		row.add_child(value_label)
		if unspent > 0:
			var plus := Button.new()
			plus.text = "+"
			plus.custom_minimum_size = Vector2(40, 34)
			plus.disabled = points_left <= 0 or current + added >= cap
			plus.pressed.connect(_change_pending.bind(stat, 1))
			row.add_child(plus)
		_panel_actions.add_child(row)
	if _pending_total() > 0:
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", 8)
		var confirm := Button.new()
		confirm.text = "Confirm"
		confirm.custom_minimum_size = Vector2(0, 40)
		confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		confirm.pressed.connect(_confirm_pending)
		buttons.add_child(confirm)
		var reset := Button.new()
		reset.text = "Reset"
		reset.custom_minimum_size = Vector2(0, 40)
		reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reset.pressed.connect(_discard_pending)
		buttons.add_child(reset)
		_panel_actions.add_child(buttons)


func _change_pending(stat: String, delta: int) -> void:
	var added := int(_pending.get(stat, 0)) + delta
	if added < 0:
		return
	if delta > 0 and Stats.unspent_points(_character) - _pending_total() <= 0:
		return
	if added == 0:
		_pending.erase(stat)
	else:
		_pending[stat] = added
	_show_sheet()


func _discard_pending() -> void:
	_pending.clear()
	if _active_panel == "character":
		_show_sheet()


## Makes the placed points permanent.
func _confirm_pending() -> void:
	var old_max_life: int = _player.max_health
	for stat in _pending:
		for i in int(_pending[stat]):
			Stats.spend_point(_character, str(stat))
	_pending.clear()
	Store.save_character(_character)
	var new_max_life := Stats.max_life(_character)
	_player.set_health_values(new_max_life, _player.health + (new_max_life - old_max_life))
	_player.set_mana_values(Stats.max_mana(_character), _player.mana)
	var spark: Dictionary = Stats.spell("spark")
	_player.set_spell(spark, Stats.spell_damage(_character, spark))
	var weapon := Stats.equipped_weapon(_character)
	_player.set_weapon(weapon, Stats.weapon_damage(_character, weapon))
	_update_status_badge()
	if _active_panel == "character":
		_show_sheet()


## Runs `proceed` straight away, or first asks what to do with unconfirmed points.
func _after_pending_decision(proceed: Callable) -> void:
	if _pending_total() == 0:
		proceed.call()
		return
	_show_pending_prompt(proceed)


func _show_pending_prompt(proceed: Callable) -> void:
	if is_instance_valid(_prompt):
		_prompt.queue_free()
	_prompt = UiTheme.parchment_panel()
	_prompt.mouse_filter = Control.MOUSE_FILTER_STOP
	_prompt.custom_minimum_size = Vector2(280, 0)
	_world_area.add_child(_prompt)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_prompt.add_child(box)
	var count := _pending_total()
	var question := UiTheme.ink_label(
		"You placed %d attribute point%s but did not confirm. Keep them?" % [count, "" if count == 1 else "s"], 16
	)
	box.add_child(question)
	var apply := Button.new()
	apply.text = "Confirm points"
	apply.custom_minimum_size = Vector2(0, 40)
	apply.pressed.connect(_resolve_prompt.bind("apply", proceed))
	box.add_child(apply)
	var discard := Button.new()
	discard.text = "Discard them"
	discard.custom_minimum_size = Vector2(0, 40)
	discard.pressed.connect(_resolve_prompt.bind("discard", proceed))
	box.add_child(discard)
	var stay := Button.new()
	stay.text = "Keep editing"
	stay.custom_minimum_size = Vector2(0, 40)
	stay.pressed.connect(_resolve_prompt.bind("stay", proceed))
	box.add_child(stay)


func _resolve_prompt(choice: String, proceed: Callable) -> void:
	if is_instance_valid(_prompt):
		_prompt.queue_free()
		_prompt = null
	if choice == "stay":
		return
	if choice == "apply":
		_confirm_pending()
	else:
		_pending.clear()
	proceed.call()


# --- Islands and travel ----------------------------------------------------


func _island_spec(island_id: int) -> Dictionary:
	return (_world["islands"] as Array)[island_id]


## Loads an island (generating it from its seed) and puts the player on it,
## at the given exit's arrival spot, or at the island centre if exit_id is -1.
func _enter_island(island_id: int, exit_id: int) -> void:
	if _island != null:
		_shop_open = false
		_coop.before_island_change()
		_island.save_seen()
		_island.remove_entity(_player)
		_viewport.remove_child(_island)
		_island.queue_free()
		_save_world_now()
	_island_id = island_id
	_island = IslandScript.new()
	_island.spec = _island_spec(island_id)
	_island.state = _net_state if _client_mode else _island_state(island_id)
	_island.client_mode = _client_mode
	_island.world_now = Time.get_unix_time_from_system()
	_island.character_id = str(_character.get("id", ""))
	_island.arrival_exit = exit_id
	_viewport.add_child(_island)
	_island.generate()
	_island.exit_entered.connect(_on_exit_entered)
	_island.enemy_died.connect(_on_enemy_died)
	_island.state_changed.connect(_on_island_state_changed)
	_island.object_changed.connect(_coop.send_object)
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
	_reveal_now()
	_coop.set_island(_island, island_id, _player)
	_quest_event(Quests.on_visit(_character, str(_island.spec.get("name", ""))))
	if not _client_mode:
		_coop.host_arrived()
	if _island.merchant_is_new:
		_toast("A travelling merchant has set up camp nearby!")
	_state_dirty = true


## The saved changes of one island (killed slimes, felled trees, the map...). It
## lives inside the world record, so it is saved with the world.
func _island_state(island_id: int) -> Dictionary:
	var world_state: Dictionary = _world_record.get("state", {})
	var islands: Dictionary = world_state.get("islands", {})
	var one: Dictionary = islands.get(str(island_id), {})
	islands[str(island_id)] = one
	world_state["islands"] = islands
	_world_record["state"] = world_state
	return one


func _on_island_state_changed() -> void:
	_state_dirty = true


func _current_location() -> Dictionary:
	return {"island": _island_id, "x": snappedf(_player.position.x, 0.1), "y": snappedf(_player.position.y, 0.1)}


func _save_world_now() -> void:
	if _client_mode:
		# A guest's world belongs to the host; only the character is kept here.
		if not _character.is_empty():
			Store.save_character(_character)
		_state_dirty = false
		_save_timer = 0.0
		return
	if _island != null and is_instance_valid(_island):
		_island.save_seen()
		if _player != null and not _player.is_dead and not _traveling:
			var locations: Dictionary = _character.get("locations", {})
			locations[str(_world_record.get("id", ""))] = _current_location()
			_character["locations"] = locations
			Store.save_character(_character)
	if not _world_record.is_empty():
		WorldStore.save_world(_world_record)
	_state_dirty = false
	_save_timer = 0.0


func _reveal_now() -> void:
	if _island == null or _player == null or _viewport == null:
		return
	var half := Vector2(_viewport.size) * 0.5 / WORLD_ZOOM + Vector2(32, 32)
	if _island.reveal_around(_player.global_position, half):
		_state_dirty = true


func _on_exit_entered(info: Dictionary) -> void:
	if _traveling or _choosing or Time.get_ticks_msec() - _arrived_at_msec < 1500:
		return
	_show_destinations(info)


## A bridge offers every island within reach; the player picks where to go.
func _show_destinations(info: Dictionary) -> void:
	var column := _open_overlay("Where to?", not (_coop.has_peers() or _client_mode))
	for option in info.get("options", []):
		var biome_name: String = Biomes.get_biome(str(option["biome"]))["name"]
		var button := Button.new()
		button.text = "%s\n%s, %s" % [str(option["to_name"]), biome_name, str(option["size"])]
		button.custom_minimum_size = Vector2(0, 56)
		button.pressed.connect(_choose_destination.bind(option))
		column.add_child(button)
	var stay := Button.new()
	stay.text = "Stay here"
	stay.custom_minimum_size = Vector2(0, 44)
	stay.pressed.connect(_close_destinations)
	column.add_child(stay)


## A dark overlay with a parchment box in the middle; returns the box's column
## for the caller to fill with buttons.
func _open_overlay(title_text: String, pause_world: bool) -> VBoxContainer:
	if _choice_overlay != null:
		_choice_overlay.queue_free()
		_choice_overlay = null
	_choosing = true
	_player.move_input = Vector2.ZERO
	if pause_world:
		_viewport.process_mode = Node.PROCESS_MODE_DISABLED
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.5)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_world_area.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_choice_overlay = overlay
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := UiTheme.parchment_panel()
	center.add_child(box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.custom_minimum_size = Vector2(250, 0)
	box.add_child(column)
	var title := UiTheme.ink_label(title_text, 20, false)
	title.add_theme_font_override("font", UiTheme.title_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	return column


func _close_destinations() -> void:
	if _choice_overlay != null:
		_choice_overlay.queue_free()
		_choice_overlay = null
	if _viewport != null:
		_viewport.process_mode = Node.PROCESS_MODE_INHERIT
	if _player != null:
		_player.move_input = _move_dir
	_choosing = false


func _choose_destination(option: Dictionary) -> void:
	_close_destinations()
	if _client_mode:
		# Only the host's phone runs the world, so the host decides.
		_coop.request_travel(option)
		_toast("Asked %s to travel to %s..." % [str(_coop.host_name), str(option["to_name"])])
		return
	if _coop.has_peers():
		# Both players always travel together: the guest must agree first.
		_coop.propose_travel(option)
		_waiting_for_guest = true
		var column := _open_overlay("Travel?", false)
		column.add_child(UiTheme.ink_label("Asking %s to come along to %s..." % [_coop_guest_name(), str(option["to_name"])], 15))
		var cancel := Button.new()
		cancel.text = "Cancel"
		cancel.custom_minimum_size = Vector2(0, 44)
		cancel.pressed.connect(
			func() -> void:
				_waiting_for_guest = false
				_coop.cancel_proposal()
				_close_destinations()
		)
		column.add_child(cancel)
		return
	_travel(option)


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
	if _client_mode:
		_net_state = info.get("net_state", {})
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
	_game_root.add_child(_loading)
	_loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_label = UiTheme.ink_label("", 24)
	_loading_label.add_theme_color_override("font_color", UiTheme.CREAM)
	_loading_label.add_theme_font_override("font", UiTheme.title_font())
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading.add_child(_loading_label)
	_loading_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)


# --- Inventory, map and shop panels ---------------------------------------------


func _show_quests() -> void:
	_active_panel = "quests"
	_panel_title.text = "Quests"
	_panel_body.text = ""
	_clear_panel_actions()
	var ambition_line := Quests.ambition_text(_character)
	if ambition_line != "":
		_panel_actions.add_child(UiTheme.ink_label(ambition_line, 14))
	var open := Quests.active(_character)
	_panel_actions.add_child(UiTheme.ink_label("Tasks", 16))
	if open.is_empty():
		_panel_actions.add_child(UiTheme.ink_label("Nothing yet. Talk to the person standing by the houses in a town.", 13))
	for quest_id in open:
		var quest := Quests.definition(str(quest_id))
		var ready := Quests.status(_character, str(quest_id)) == "ready"
		var giver: Dictionary = GameData.npcs().get(str(quest.get("giver", "")), {})
		var line := "%s\n%s" % [str(quest.get("title", quest_id)), "Ready to hand in!" if ready else Quests.progress_text(_character, str(quest_id))]
		line += "\nFrom %s, %s" % [str(giver.get("name", "someone")), str(quest.get("giver", "?"))]
		_panel_actions.add_child(UiTheme.ink_label(line, 13))
	var finished := Quests.done_count(_character)
	if finished > 0:
		_panel_actions.add_child(UiTheme.ink_label("Finished: %d" % finished, 13))


## Talking to someone who gives tasks.
func _open_dialogue(npc: Node2D) -> void:
	if _active_panel == "character" and _pending_total() > 0:
		_after_pending_decision(_open_dialogue.bind(npc))
		return
	_dialogue_npc = npc
	var newly := Quests.on_talk(_character, str(npc.town))
	_active_panel = "dialogue"
	if not _panel_open:
		_panel_open = true
		_slide_panel(true)
	_show_dialogue()
	_quest_event(newly)
	_active_panel = "dialogue"


func _show_dialogue() -> void:
	if _dialogue_npc == null:
		return
	var town := str(_dialogue_npc.town)
	var info: Dictionary = GameData.npcs().get(town, {})
	_active_panel = "dialogue"
	_panel_title.text = str(info.get("name", "Villager"))
	_panel_body.text = ""
	_clear_panel_actions()
	_panel_actions.add_child(UiTheme.ink_label("\"%s\"" % str(info.get("greeting", "Hello!")), 14))
	var any := false
	for quest_id in Quests.offers(_character, town):
		any = true
		var quest := Quests.definition(str(quest_id))
		var state := Quests.status(_character, str(quest_id))
		_panel_actions.add_child(UiTheme.ink_label(str(quest.get("title", quest_id)), 16))
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 40)
		if state == "available":
			_panel_actions.add_child(UiTheme.ink_label("\"%s\"" % str(quest.get("offer", "")), 13))
			_panel_actions.add_child(UiTheme.ink_label("Task: %s    Reward: %s" % [_task_line(quest), _reward_line(quest)], 12))
			button.text = "Accept"
			button.pressed.connect(_accept_quest.bind(str(quest_id)))
			_panel_actions.add_child(button)
		elif state == "ready":
			_panel_actions.add_child(UiTheme.ink_label("\"%s\"" % str(quest.get("ready", "")), 13))
			button.text = "Hand in"
			button.pressed.connect(_hand_in_quest.bind(str(quest_id)))
			_panel_actions.add_child(button)
		else:
			button.queue_free()
			_panel_actions.add_child(UiTheme.ink_label("In progress: %s" % Quests.progress_text(_character, str(quest_id)), 13))
	if not any:
		_panel_actions.add_child(UiTheme.ink_label("Nothing for you today, but come back soon.", 13))
	var bye := Button.new()
	bye.text = "Goodbye"
	bye.custom_minimum_size = Vector2(0, 40)
	bye.pressed.connect(_close_panel)
	_panel_actions.add_child(bye)


func _task_line(quest: Dictionary) -> String:
	var objective: Dictionary = quest.get("objective", {})
	var count := int(objective.get("count", 1))
	match str(objective.get("type", "")):
		"kill":
			var names := {"frost": "frost slimes", "scorpion": "scorpions"}
			return "defeat %d %s" % [count, str(names.get(str(objective.get("target", "")), "slimes"))]
		"collect":
			var item: Dictionary = GameData.items().get(str(objective.get("item", "")), {})
			return "bring %d x %s" % [count, str(item.get("name", "items"))]
		"visit":
			return "visit %s" % str(objective.get("island", "?"))
		"talk":
			return "talk to the person in %s" % str(objective.get("npc", "?"))
	return "?"


func _reward_line(quest: Dictionary) -> String:
	var reward: Dictionary = quest.get("reward", {})
	var parts: PackedStringArray = []
	if int(reward.get("gold", 0)) > 0:
		parts.append("%d coins" % int(reward["gold"]))
	if int(reward.get("xp", 0)) > 0:
		parts.append("%d XP" % int(reward["xp"]))
	return ", ".join(parts)


func _accept_quest(quest_id: String) -> void:
	Quests.accept(_character, quest_id)
	_toast("Task accepted: %s" % str(Quests.definition(quest_id).get("title", quest_id)))
	_quest_event(Quests.on_visit(_character, str(_island.spec.get("name", ""))))
	_show_dialogue()


func _hand_in_quest(quest_id: String) -> void:
	var quest := Quests.definition(quest_id)
	var step_before := int(_character.get("ambition_step", 0))
	var reward := Quests.turn_in(_character, quest_id)
	if reward.is_empty():
		return
	for item_id in reward.get("items", {}):
		Stats.add_item(_character, str(item_id), int(reward["items"][item_id]))
	_toast("Task finished: %s" % str(quest.get("title", quest_id)))
	_grant_rewards(int(reward.get("xp", 0)), int(reward.get("gold", 0)), _player.global_position + Vector2(0, -6))
	if int(_character.get("ambition_step", 0)) > step_before:
		var milestones: Array = GameData.ambition(str(_character.get("ambition", ""))).get("milestones", [])
		if step_before < milestones.size():
			_toast("Ambition: %s" % str(milestones[step_before]))
	_update_objective()
	_show_dialogue()


func _coin_row(amount: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var coin := TextureRect.new()
	coin.texture = load(COIN_TEXTURE)
	coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin.custom_minimum_size = Vector2(24, 24)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(coin)
	var label := UiTheme.ink_label("%d coins" % amount, 18, false)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return row


func _weapon_line(weapon: Dictionary) -> String:
	var damage := Stats.weapon_damage(_character, weapon)
	return "Damage %d, reach %d, swing %.2f s" % [damage, int(weapon.get("reach", 40)), float(weapon.get("cooldown", 0.5))]


const SLOT_SIZE := 46.0
const SLOT_COLUMNS := 6


## One square of the inventory grid: a picture, a count and a marker if equipped.
func _make_slot(icon_path: String, count: int, equipped: bool, selected: bool, handler: Callable) -> Button:
	var slot := Button.new()
	slot.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	slot.toggle_mode = true
	slot.button_pressed = selected
	if handler.is_valid():
		slot.pressed.connect(handler)
	if icon_path != "" and ResourceLoader.exists(icon_path):
		var picture := TextureRect.new()
		picture.texture = load(icon_path)
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(picture)
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	else:
		slot.disabled = true
	if count > 1:
		var number := Label.new()
		number.text = "x%d" % count
		number.add_theme_font_size_override("font_size", UiTheme.fs(12))
		number.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		number.add_theme_constant_override("outline_size", 3)
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(number)
		number.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 5)
	if equipped:
		var mark := Label.new()
		mark.text = "E"
		mark.add_theme_font_size_override("font_size", UiTheme.fs(12))
		mark.add_theme_color_override("font_color", UiTheme.GOLD)
		mark.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		mark.add_theme_constant_override("outline_size", 3)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(mark)
		mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 5)
	return slot


func _select_slot(key: String) -> void:
	_selected_slot = "" if _selected_slot == key else key
	_show_inventory()


func _show_inventory() -> void:
	_active_panel = "inventory"
	_panel_title.text = "Inventory"
	_panel_body.text = ""
	_clear_panel_actions()
	_panel_actions.add_child(_coin_row(Stats.gold(_character)))

	var weapons := GameData.weapons()
	var item_data := GameData.items()
	var equipped := Stats.equipped_weapon_id(_character)
	_add_inventory_details(weapons, item_data, equipped)
	var grid := GridContainer.new()
	grid.columns = SLOT_COLUMNS
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	var used := 0
	for weapon_id in Stats.owned_weapons(_character):
		var weapon: Dictionary = weapons.get(str(weapon_id), {})
		if weapon.is_empty():
			continue
		var key := "w:%s" % str(weapon_id)
		var icon := "res://assets/weapons/%s.png" % str(weapon.get("sprite", weapon_id))
		grid.add_child(_make_slot(icon, 1, str(weapon_id) == equipped, _selected_slot == key, _select_slot.bind(key)))
		used += 1
	var carried := Stats.items(_character)
	for item_id in carried:
		var key := "i:%s" % str(item_id)
		var icon := _item_icon(str(item_id))
		grid.add_child(_make_slot(icon, int(carried[item_id]), false, _selected_slot == key, _select_slot.bind(key)))
		used += 1
	# Empty slots, so it looks like a bag with room left.
	var total := maxi(SLOT_COLUMNS * 3, int(ceil(float(used) / SLOT_COLUMNS)) * SLOT_COLUMNS)
	for i in range(used, total):
		var empty := _make_slot("", 0, false, false, Callable())
		empty.modulate = Color(1, 1, 1, 0.55)
		grid.add_child(empty)
	_panel_actions.add_child(grid)


## The chosen slot: what it is and what can be done with it. It is shown above
## the grid, so its button never scrolls out of view.
func _add_inventory_details(weapons: Dictionary, item_data: Dictionary, equipped: String) -> void:
	var parts := _selected_slot.split(":")
	if parts.size() != 2:
		_panel_actions.add_child(UiTheme.ink_label("Tap something to see what it does.", 14))
		return
	var what := parts[0]
	var id := parts[1]
	var title := ""
	var text := ""
	var button := Button.new()
	button.custom_minimum_size = Vector2(88, 40)
	if what == "w" and weapons.has(id):
		var weapon: Dictionary = weapons[id]
		title = str(weapon.get("name", id))
		text = "%s\n%s" % [_weapon_line(weapon), str(weapon.get("description", ""))]
		button.text = "Equipped" if id == equipped else "Equip"
		button.disabled = id == equipped
		button.pressed.connect(_equip_weapon.bind(id))
	elif what == "i" and item_data.has(id) and Stats.item_count(_character, id) > 0:
		var info: Dictionary = item_data[id]
		title = str(info.get("name", id))
		text = str(info.get("description", ""))
		button.text = "Use"
		button.pressed.connect(_use_item.bind(id))
	else:
		button.queue_free()
		_panel_actions.add_child(UiTheme.ink_label("Tap something to see what it does.", 14))
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(UiTheme.ink_label(title, 15))
	column.add_child(UiTheme.ink_label(text, 12))
	row.add_child(column)
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(button)
	_panel_actions.add_child(row)


func _equip_weapon(weapon_id: String) -> void:
	if Stats.equip_weapon(_character, weapon_id):
		var weapon := Stats.equipped_weapon(_character)
		_player.set_weapon(weapon, Stats.weapon_damage(_character, weapon))
		Store.save_character(_character)
		_toast("Equipped %s" % str(weapon.get("name", weapon_id)))
	if _active_panel == "inventory":
		_show_inventory()


func _use_item(item_id: String) -> void:
	if Stats.item_count(_character, item_id) <= 0:
		return
	var info: Dictionary = GameData.items().get(item_id, {})
	_player.heal(int(info.get("heal_life", 0)))
	_player.restore_mana(int(info.get("heal_mana", 0)))
	Stats.add_item(_character, item_id, -1)
	Store.save_character(_character)
	if _active_panel == "inventory":
		_show_inventory()


func _show_map() -> void:
	_active_panel = "map"
	_panel_title.text = "Map: %s" % str(_island.spec.get("name", "Island"))
	_panel_body.text = ""
	_clear_panel_actions()
	var tile := Vector2i(int(_player.global_position.x / 32.0), int(_player.global_position.y / 32.0))
	var map := IslandMapScript.new()
	map.show_island(_island, tile)
	map.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_panel_actions.add_child(map)
	_panel_actions.add_child(UiTheme.ink_label("Only places you have seen are shown. The blinking dot is you.", 13))
	_panel_actions.add_child(UiTheme.ink_label(_map_text(), 13))


## Someone in a building or camp: what they do depends on their role.
func _talk_to(npc: Node2D) -> void:
	match str(npc.role):
		"shop":
			_open_shop(str(npc.data_id), npc)
		"inn":
			_open_inn(npc)
		_:
			_open_dialogue(npc)


func _open_inn(npc: Node2D) -> void:
	if _active_panel == "character" and _pending_total() > 0:
		_after_pending_decision(_open_inn.bind(npc))
		return
	_dialogue_npc = npc
	_shop_open = false
	_active_panel = "inn"
	if not _panel_open:
		_panel_open = true
		_slide_panel(true)
	_show_inn()


func _show_inn() -> void:
	_active_panel = "inn"
	var inn: Dictionary = GameData.shops().get("inn", {})
	_panel_title.text = str(inn.get("name", "Inn"))
	_panel_body.text = ""
	_clear_panel_actions()
	_panel_actions.add_child(UiTheme.ink_label("\"%s\"" % str(inn.get("greeting", "Welcome!")), 14))
	_panel_actions.add_child(_coin_row(Stats.gold(_character)))
	var price := int(inn.get("meal_price", 8))
	_panel_actions.add_child(UiTheme.ink_label("%s\n%s" % [str(inn.get("meal_name", "A meal")), str(inn.get("meal_text", ""))], 14))
	var order := Button.new()
	order.text = "Order (%d coins)" % price
	order.disabled = Stats.gold(_character) < price
	order.custom_minimum_size = Vector2(0, 44)
	order.pressed.connect(_order_meal.bind(price))
	_panel_actions.add_child(order)


func _order_meal(price: int) -> void:
	if Stats.gold(_character) < price:
		return
	Stats.add_gold(_character, -price)
	_update_gold()
	_player.heal(_player.max_health)
	_player.restore_mana(_player.max_mana)
	Store.save_character(_character)
	_toast("That hit the spot!")
	_show_inn()


func _open_shop(shop_id: String = "travelling_merchant", npc: Node2D = null) -> void:
	_shop_id = shop_id
	_shop_open = npc == null
	_dialogue_npc = npc
	if _active_panel != "shop":
		if _active_panel == "character" and _pending_total() > 0:
			_after_pending_decision(_open_shop.bind(shop_id, npc))
			return
		_active_panel = "shop"
		if not _panel_open:
			_panel_open = true
			_slide_panel(true)
	_show_shop()


func _show_shop() -> void:
	_active_panel = "shop"
	var shop: Dictionary = GameData.shops().get(_shop_id, {})
	_panel_title.text = str(shop.get("name", "Merchant"))
	_panel_body.text = ""
	_clear_panel_actions()
	_panel_actions.add_child(UiTheme.ink_label("\"%s\"" % str(shop.get("greeting", "Welcome!")), 14))
	_panel_actions.add_child(_coin_row(Stats.gold(_character)))
	var weapons := GameData.weapons()
	for weapon_id in shop.get("stock", []):
		var weapon: Dictionary = weapons.get(str(weapon_id), {})
		if weapon.is_empty():
			continue
		var price := int(weapon.get("price", 10))
		var owned := Stats.owned_weapons(_character).has(str(weapon_id))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var text := "%s\n%s\n%s" % [str(weapon.get("name", weapon_id)), _weapon_line(weapon), str(weapon.get("description", ""))]
		var label := UiTheme.ink_label(text, 14)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var button := Button.new()
		button.text = "Owned" if owned else "Buy %d" % price
		button.disabled = owned or Stats.gold(_character) < price
		button.custom_minimum_size = Vector2(92, 40)
		button.pressed.connect(_buy_weapon.bind(str(weapon_id), price))
		row.add_child(button)
		_panel_actions.add_child(row)
	var item_data := GameData.items()
	for item_id in shop.get("items", []):
		var info: Dictionary = item_data.get(str(item_id), {})
		if info.is_empty():
			continue
		var buy_price := int(info.get("buy_price", int(info.get("price", 2)) * 2))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var label := UiTheme.ink_label("%s\n%s" % [str(info.get("name", item_id)), str(info.get("description", ""))], 14)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var button := Button.new()
		button.text = "Buy %d" % buy_price
		button.disabled = Stats.gold(_character) < buy_price
		button.custom_minimum_size = Vector2(92, 40)
		button.pressed.connect(_buy_item.bind(str(item_id), buy_price))
		row.add_child(button)
		_panel_actions.add_child(row)
	_add_sell_section()


## What the merchant pays for things you carry.
func _add_sell_section() -> void:
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	var item_data := GameData.items()
	var carried := Stats.items(_character)
	for item_id in carried:
		var info: Dictionary = item_data.get(str(item_id), {})
		rows.add_child(
			_sell_row("%s x%d" % [str(info.get("name", item_id)), int(carried[item_id])], int(info.get("price", 1)), "", _sell_item.bind(str(item_id)))
		)
	var weapons := GameData.weapons()
	var equipped := Stats.equipped_weapon_id(_character)
	for weapon_id in Stats.owned_weapons(_character):
		if str(weapon_id) == Stats.DEFAULT_WEAPON:
			continue
		var weapon: Dictionary = weapons.get(str(weapon_id), {})
		var blocked := "Equipped" if str(weapon_id) == equipped else ""
		rows.add_child(_sell_row(str(weapon.get("name", weapon_id)), int(float(weapon.get("price", 10)) * 0.5), blocked, _sell_weapon.bind(str(weapon_id))))
	_panel_actions.add_child(UiTheme.ink_label("Sell", 16))
	if rows.get_child_count() == 0:
		_panel_actions.add_child(UiTheme.ink_label("You have nothing to sell. Pick plants and bring them here.", 13))
	else:
		_panel_actions.add_child(rows)


func _sell_row(text: String, price: int, blocked: String, handler: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var label := UiTheme.ink_label(text, 14)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	var button := Button.new()
	button.text = blocked if blocked != "" else "Sell %d" % price
	button.disabled = blocked != ""
	button.custom_minimum_size = Vector2(92, 36)
	button.pressed.connect(handler)
	row.add_child(button)
	return row


func _sell_item(item_id: String) -> void:
	if Stats.item_count(_character, item_id) <= 0:
		return
	var info: Dictionary = GameData.items().get(item_id, {})
	Stats.add_item(_character, item_id, -1)
	Stats.add_gold(_character, int(info.get("price", 1)))
	Store.save_character(_character)
	_update_gold()
	_show_shop()


func _sell_weapon(weapon_id: String) -> void:
	if not Stats.owned_weapons(_character).has(weapon_id) or Stats.equipped_weapon_id(_character) == weapon_id:
		return
	var weapon: Dictionary = GameData.weapons().get(weapon_id, {})
	Stats.add_gold(_character, int(float(weapon.get("price", 10)) * 0.5))
	Stats.remove_weapon(_character, weapon_id)
	Store.save_character(_character)
	_update_gold()
	_toast("Sold %s" % str(weapon.get("name", weapon_id)))
	_show_shop()


func _buy_item(item_id: String, price: int) -> void:
	if Stats.gold(_character) < price:
		return
	Stats.add_gold(_character, -price)
	Stats.add_item(_character, item_id)
	Store.save_character(_character)
	_update_gold()
	_show_shop()


## The picture of an item: its own icon, or the plant's picture.
func _item_icon(item_id: String) -> String:
	var info: Dictionary = GameData.items().get(item_id, {})
	return str(info.get("icon", "res://assets/world/plant_%s.png" % item_id))


func _buy_weapon(weapon_id: String, price: int) -> void:
	if Stats.gold(_character) < price or Stats.owned_weapons(_character).has(weapon_id):
		return
	Stats.add_gold(_character, -price)
	Stats.add_weapon(_character, weapon_id)
	Store.save_character(_character)
	_update_gold()
	_toast("Bought %s" % str(GameData.weapons().get(weapon_id, {}).get("name", weapon_id)))
	_show_shop()


func _map_text() -> String:
	var lines: PackedStringArray = []
	lines.append("World: %s" % str(_world_record.get("name", "?")))
	lines.append("")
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
		var reach: PackedStringArray = []
		for option in island["exits"][0]["options"]:
			reach.append(str(option["to_name"]))
		lines.append("    bridges to: %s" % ", ".join(reach))
	lines.append("")
	lines.append("(Prototype map: a list for now.)")
	return "\n".join(lines)


func _process(delta: float) -> void:
	if _player != null:
		for kind in _action_buttons:
			_action_buttons[kind].set_cooldown(_player.cooldown_ratio(str(kind)))
	if _island != null and _player != null and not _traveling:
		_island.world_now = Time.get_unix_time_from_system()
		_reveal_timer += delta
		if _reveal_timer >= 0.3:
			_reveal_timer = 0.0
			_reveal_now()
		_save_timer += delta
		if _save_timer >= SAVE_INTERVAL:
			_save_timer = 0.0
			if _state_dirty:
				_save_world_now()
		var talking := _active_panel == "dialogue" or _active_panel == "inn" or (_active_panel == "shop" and not _shop_open)
		if talking and (_dialogue_npc == null or not is_instance_valid(_dialogue_npc) or _dialogue_npc.global_position.distance_to(_player.global_position) > 130.0):
			_dialogue_npc = null
			_close_panel()
		if _shop_open and _island.nearest_in_group("merchants", _player.global_position, 150.0) == null:
			_shop_open = false
			if _active_panel == "shop":
				_close_panel()
	_debug_timer += delta
	if _debug_timer < 0.5 or _debug_label == null or _island == null:
		return
	_debug_timer = 0.0
	_debug_label.text = (
		"FPS %d | island %s %dx%d | gen %d ms | props %d | slimes %d | nodes %d"
		% [
			int(Performance.get_monitor(Performance.TIME_FPS)),
			str(_island.spec["name"]),
			_island.cols,
			_island.rows,
			_island.gen_ms,
			_island.prop_count,
			get_tree().get_nodes_in_group("enemies").size(),
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		]
	)


func _on_health_changed(_current: int, _maximum: int) -> void:
	_update_life_bar()


func _update_life_bar() -> void:
	if _life_row == null or _player == null:
		return
	var bar: Control = _life_row.get_meta("bar")
	var value_label: Label = _life_row.get_meta("value_label")
	bar.set_progress(_player.health, _player.max_health)
	value_label.text = "%d/%d" % [_player.health, _player.max_health]


func _on_mana_changed(current: float, maximum: int) -> void:
	if _mana_row == null:
		return
	var bar: Control = _mana_row.get_meta("bar")
	var value_label: Label = _mana_row.get_meta("value_label")
	bar.set_progress(int(current), maximum)
	value_label.text = "%d/%d" % [int(current), maximum]


func _update_level_label() -> void:
	if _level_label != null:
		_level_label.text = "Lv %d" % Stats.level(_character)


func _on_hit_landed(_enemy: Node2D) -> void:
	_shake_camera(3.0)
	_hit_stop()


func _shake_camera(strength: float) -> void:
	if _camera == null:
		return
	var tween := create_tween()
	for i in 3:
		tween.tween_property(_camera, "position", Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength, 0.03)
	tween.tween_property(_camera, "position", Vector2.ZERO, 0.04)


## A very short slow-down when a hit lands, so it feels heavier.
func _hit_stop() -> void:
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = 0.12
	await get_tree().create_timer(0.05, true, false, true).timeout
	Engine.time_scale = 1.0


func _on_enemy_died(enemy: Node2D) -> void:
	var rules := GameData.rules()
	var gold_reward := randi_range(int(rules.get("slime_gold_min", 1)), int(rules.get("slime_gold_max", 3))) + int(enemy.gold_bonus)
	var reward: int = enemy.xp_reward
	var variant := str(enemy.variant)
	_coop.broadcast_kill(reward, gold_reward, variant)
	_grant_rewards(reward, gold_reward, enemy.global_position)
	_quest_event(Quests.on_kill(_character, variant))


## Experience and coins for a slain enemy (also for the one who did not strike).
func _grant_rewards(reward: int, gold_reward: int, at: Vector2) -> void:
	if _player == null:
		return
	Stats.add_gold(_character, gold_reward)
	_update_gold()
	FloatingText.spawn_pickup(_player.get_parent(), at + Vector2(0, -28), COIN_TEXTURE, "+%d" % gold_reward)
	var levels := Stats.add_xp(_character, reward)
	if levels > 0:
		# Levelling up raises maximum life and mana and heals fully.
		_player.set_health_values(Stats.max_life(_character))
		_player.set_mana_values(Stats.max_mana(_character))
		var spark: Dictionary = Stats.spell("spark")
		_player.set_spell(spark, Stats.spell_damage(_character, spark))
		FloatingText.spawn(
			_player.get_parent(),
			_player.global_position + Vector2(-40, -60),
			"LVL +%d" % levels,
			Color(1.0, 0.85, 0.3),
			34,
			50.0,
			1.6
		)
		_update_level_label()
		_update_status_badge()
		if _active_panel == "character":
			_show_sheet()
		_play_level_up_effect()
	else:
		_toast("+%d XP" % reward)
		_update_xp_bar()
	Store.save_character(_character)


func _build_death_screen() -> void:
	_death_screen = ColorRect.new()
	_death_screen.color = Color(0.25, 0.02, 0.02, 0.8)
	_death_screen.visible = false
	_death_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	_game_root.add_child(_death_screen)
	_death_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 20)
	_death_screen.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	var title := Label.new()
	title.text = "You died"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", UiTheme.fs(36))
	title.add_theme_font_override("font", UiTheme.title_font())
	box.add_child(title)
	var button := Button.new()
	button.text = "Get up again"
	button.custom_minimum_size = Vector2(0, 60)
	UiTheme.make_primary(button)
	button.pressed.connect(_on_respawn_pressed)
	box.add_child(button)


func _on_player_died() -> void:
	_player.move_input = Vector2.ZERO
	_death_screen.visible = true


func _on_respawn_pressed() -> void:
	_death_screen.visible = false
	_player.respawn()
	_player.position = _island.spawn_for_exit(-1)
	_camera.force_update_scroll()


# --- Co-op: joining, guests and shared travel ----------------------------------


func _coop_hint() -> String:
	if _coop.is_host():
		var code := DiscoveryScript.local_address()
		if code != "":
			return "Friends on your Wi-Fi can join this world from \"Join world\". Code: %s" % code
		return "Friends on your Wi-Fi can join this world from \"Join world\"."
	return ""


func _on_join_chosen(character: Dictionary, ip: String) -> void:
	_join_character = character
	_join_ip = ip
	_close_menu()
	_show_connecting("Connecting...")
	_coop.join(ip, character)


func _show_connecting(text: String) -> void:
	_hide_connecting()
	var overlay := ColorRect.new()
	overlay.color = Color(0.07, 0.05, 0.06, 1.0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", UiTheme.fs(18))
	overlay.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_connect_overlay = overlay


func _hide_connecting() -> void:
	if _connect_overlay != null:
		_connect_overlay.queue_free()
		_connect_overlay = null


func _on_coop_joined(info: Dictionary) -> void:
	_hide_connecting()
	DiscoveryScript.remember_host(_join_ip)
	_net_info = info
	var record := {"id": "net", "name": str(info.get("world_name", "World")), "seed": int(info.get("seed", 1)), "state": {}}
	_start_game(record, _join_character, true)
	_toast("Joined %s's world!" % str(info.get("host_name", "the host")))


func _on_coop_join_failed(reason: String) -> void:
	_hide_connecting()
	# If a game of our own is still there, go back to it (and host it again).
	if _game_root != null and not _client_mode and _island != null:
		_coop.start_host(str(_world_record.get("name", "World")), int(_world_record.get("seed", 1)), _character)
		_coop.set_island(_island, _island_id, _player)
	_open_menu(_game_root != null)
	if _menu != null:
		_menu.show_message(reason)


func _on_coop_connection_lost() -> void:
	_teardown_game()
	_open_menu(false)
	if _menu != null:
		_menu.show_message("The connection to the host was lost.")


func _coop_guest_name() -> String:
	return "your friend"


func _on_coop_peer_left(guest_name: String) -> void:
	_toast("%s left." % guest_name)
	if _waiting_for_guest:
		_waiting_for_guest = false
		_close_destinations()


## The host proposes a trip. Both players always travel together, so a "no" cancels it.
func _on_coop_travel_offered(option: Dictionary, host_name: String) -> void:
	if _player == null:
		return
	var column := _open_overlay("Travel?", false)
	column.add_child(UiTheme.ink_label("%s wants to go to %s." % [host_name, str(option["to_name"])], 15))
	var go := Button.new()
	go.text = "Go together"
	go.custom_minimum_size = Vector2(0, 48)
	go.pressed.connect(
		func() -> void:
			_close_destinations()
			_coop.answer_offer(true)
	)
	column.add_child(go)
	var no := Button.new()
	no.text = "Not now"
	no.custom_minimum_size = Vector2(0, 44)
	no.pressed.connect(
		func() -> void:
			_close_destinations()
			_coop.answer_offer(false)
			_toast("Trip cancelled.")
	)
	column.add_child(no)


func _on_coop_offer_cancelled() -> void:
	_close_destinations()
	_toast("%s changed their mind." % str(_coop.host_name))


## Host side: the guest answered the proposal.
func _on_coop_travel_answered(accepted: bool, option: Dictionary) -> void:
	if not _waiting_for_guest:
		return
	_waiting_for_guest = false
	_close_destinations()
	if accepted:
		_coop.begin_travel(option)
		_travel(option)
	else:
		_toast("Your friend would rather stay. Trip cancelled.")


func _on_coop_travel_go(info: Dictionary) -> void:
	if _traveling or _player == null:
		return
	_close_destinations()
	_travel({"to_island": int(info["island_id"]), "to_exit": int(info["exit_id"]), "net_state": info.get("state", {})})


## A guest asks the host to travel.
func _on_coop_travel_requested(option: Dictionary, guest_name: String, peer: int) -> void:
	if _player == null or _traveling or _client_mode or _waiting_for_guest:
		_coop.refuse_request(peer)
		return
	var column := _open_overlay("Travel?", false)
	column.add_child(UiTheme.ink_label("%s wants to go to %s." % [guest_name, str(option["to_name"])], 15))
	var go := Button.new()
	go.text = "Go together"
	go.custom_minimum_size = Vector2(0, 48)
	go.pressed.connect(
		func() -> void:
			_close_destinations()
			_coop.begin_travel(option)
			_travel(option)
	)
	column.add_child(go)
	var no := Button.new()
	no.text = "Not now"
	no.custom_minimum_size = Vector2(0, 44)
	no.pressed.connect(
		func() -> void:
			_close_destinations()
			_coop.refuse_request(peer)
	)
	column.add_child(no)


# --- The system "back" gesture (Android) -------------------------------------


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _island != null and _player != null:
			_save_world_now()
			Store.save_character(_character)


## Closes the topmost overlay. With nothing open it does nothing (it does not
## quit the game).
func _handle_back() -> void:
	if _menu != null:
		_menu.handle_back()
	elif _choice_overlay != null:
		_close_destinations()
	elif _panel_open:
		_close_panel()
