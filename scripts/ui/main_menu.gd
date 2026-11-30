extends Control
## The main menu, opened from the "..." button (or shown on first launch).
##
## Host world:  choose or create a world (it gets a name), then choose or create
##              a character, then the game starts in that world.
## Join world:  choose or create a character, then connect to a hosted world
##              (the connection itself is not built yet).
##
## Characters are not tied to a world, so the same character can be taken into
## different worlds.

signal host_chosen(world: Dictionary, character: Dictionary)
signal closed
## The player picked a world found on the Wi-Fi (or typed its code).
signal join_chosen(character: Dictionary, ip: String)

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const CreationScript = preload("res://scripts/ui/character_creation.gd")
const CharacterStore = preload("res://scripts/character/character_store.gd")
const WorldStore = preload("res://scripts/world/world_store.gd")
const CharacterSprites = preload("res://scripts/character/character_sprites.gd")
const TitleArtScript = preload("res://scripts/ui/title_art.gd")
const DiscoveryScript = preload("res://scripts/net/lan_discovery.gd")
## The title picture fills this fraction of the screen's height on the main page.
const HERO_RATIO := 0.42

## True when opened from inside a game: the menu then starts with "Change
## character", "Return to menu" and "Back to game".
var in_game := false
## The world being played when opened from inside a game.
var current_world: Dictionary = {}
## The character being played when opened from inside a game (cannot be deleted).
var current_character_id := ""
## True when playing as a guest in somebody else's world (no character change).
var in_client := false
## A line about joining, shown on the in-game start page (the host's code).
var coop_hint := ""

var _page := ""
var _delete_return: Callable
var _mode := ""
var _world: Dictionary = {}
var _content: VBoxContainer
var _hero: Control
var _scroll: ScrollContainer
var _creation: Control = null
var _name_edit: LineEdit
var _message: Label
var _discovery: Node
var _join_character: Dictionary = {}
var _hosts_box: VBoxContainer
var _status_label: Label
var _code_edit: LineEdit
var _hosts_signature := ""
var _refresh_timer := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var background := TextureRect.new()
	background.texture = load(UiTheme.LEATHER)
	background.stretch_mode = TextureRect.STRETCH_TILE
	background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# The title picture (top of the main page only).
	_hero = TitleArtScript.new()
	_hero.visible = false
	add_child(_hero)
	_hero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hero.anchor_bottom = HERO_RATIO

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll = scroll

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 20)
	scroll.add_child(margin)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 12)
	margin.add_child(_content)

	_discovery = DiscoveryScript.new()
	add_child(_discovery)

	if in_game:
		_show_root()
	else:
		_show_main()


# --- Helpers ---------------------------------------------------------------


func _set_hero(visible_now: bool) -> void:
	_hero.visible = visible_now
	_scroll.anchor_top = HERO_RATIO if visible_now else 0.0


func _clear() -> void:
	_set_hero(false)
	if _discovery != null:
		_discovery.stop()
	_hosts_box = null
	_status_label = null
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	_message = null


func _title(text: String) -> void:
	var banner := UiTheme.parchment_panel()
	var label := UiTheme.ink_label(text, 24)
	label.add_theme_font_override("font", UiTheme.title_font())
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(label)
	_content.add_child(banner)


func _text(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", UiTheme.CREAM_DIM)
	label.add_theme_font_size_override("font_size", UiTheme.fs(14))
	_content.add_child(label)
	return label


func _button(text: String, handler: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 56)
	if primary:
		UiTheme.make_primary(button)
	if handler.is_valid():
		button.pressed.connect(handler)
	_content.add_child(button)
	return button


## A list entry: a wide button to choose it and a small one to delete it.
## Returns the wide button (so an icon can be added).
func _list_row(text: String, choose: Callable, delete: Callable) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_content.add_child(row)
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 56)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(choose)
	row.add_child(button)
	var trash := Button.new()
	trash.text = "Delete"
	trash.custom_minimum_size = Vector2(76, 56)
	trash.pressed.connect(delete)
	row.add_child(trash)
	return button


func _error(text: String) -> void:
	if _message == null:
		_message = Label.new()
		_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_message.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
		_content.add_child(_message)
	_message.text = text


# --- Pages -----------------------------------------------------------------


## The in-game menu.
func _show_root() -> void:
	_clear()
	_page = "root"
	_mode = ""
	_title("Menu")
	_text("World: %s" % str(current_world.get("name", "?")))
	_text("The game is paused while this menu is open.")
	if in_client:
		_text("You are a guest in this world.")
	elif coop_hint != "":
		_text(coop_hint)
	if not in_client:
		_button("Change character", _start_flow.bind("change"))
	_button("Return to menu", _show_main)
	_button("Back to game", closed.emit)


## The main menu: host or join a world.
func _show_main() -> void:
	_clear()
	_page = "main"
	_mode = ""
	_set_hero(true)
	_button("Host world", _start_flow.bind("host"))
	_button("Join world", _start_flow.bind("join"))
	var later := _button("Reputation", Callable())
	later.disabled = true
	_text("More things (reputation, settings) will appear here later.")
	if in_game:
		_button("Back", _show_root)


func _start_flow(mode: String) -> void:
	_mode = mode
	if mode == "host":
		_show_worlds()
	else:
		_show_characters()


func _show_worlds() -> void:
	_clear()
	_page = "worlds"
	_title("Host a world")
	var worlds := WorldStore.list_worlds()
	if worlds.is_empty():
		_text("You have no worlds yet. Create one to begin.")
	else:
		_text("Choose a world to host.")
	for world in worlds:
		_list_row(str(world.get("name", "Unnamed world")), _choose_world.bind(world), _ask_delete.bind("world", world))
	_button("New world", _show_new_world, true)
	_button("Back", _show_main)


func _show_new_world() -> void:
	_clear()
	_page = "new_world"
	_title("New world")
	_text("Give your world a name.")
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "World name"
	_name_edit.text = "World %d" % (WorldStore.list_worlds().size() + 1)
	_name_edit.max_length = 24
	_name_edit.custom_minimum_size = Vector2(0, 52)
	_content.add_child(_name_edit)
	_button("Create world", _create_world, true)
	_button("Back", _show_worlds)


func _create_world() -> void:
	var world_name := _name_edit.text.strip_edges()
	if world_name == "":
		_error("Please enter a name.")
		return
	_choose_world(WorldStore.create_world(world_name))


func _choose_world(world: Dictionary) -> void:
	_world = world
	_show_characters()


func _show_characters() -> void:
	_clear()
	_page = "characters"
	_title("Choose your character")
	if _mode == "host":
		_text("World: %s" % str(_world.get("name", "?")))
	elif _mode == "change":
		_text("Switch to another character in %s." % str(current_world.get("name", "this world")))
	else:
		_text("Pick the character you will join with.")
	var characters := CharacterStore.list_characters()
	if characters.is_empty():
		_text("You have no characters yet. Create one to begin.")
	for character in characters:
		var feats: Array = character.get("feats", [])
		var flaws: Array = character.get("flaws", [])
		var button := _list_row(
			"%s    (%d feats, %d flaws)" % [str(character.get("name", "?")), feats.size(), flaws.size()],
			_choose_character.bind(character),
			_ask_delete.bind("character", character)
		)
		button.icon = CharacterSprites.for_character(character)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_button("New character", _start_creation, true)
	var back_page := _show_main
	if _mode == "host":
		back_page = _show_worlds
	elif _mode == "change":
		back_page = _show_root
	_button("Back", back_page)


func _choose_character(character: Dictionary) -> void:
	if _mode == "host":
		host_chosen.emit(_world, character)
	elif _mode == "change":
		host_chosen.emit(current_world, character)
	else:
		_show_join_list(character)


## Looks for worlds hosted on the same Wi-Fi, and lets the player type the host's
## code if none shows up.
func _show_join_list(character: Dictionary) -> void:
	_clear()
	_page = "join_list"
	_join_character = character
	_hosts_signature = ""
	_title("Join a world")
	_text("Both phones need the same Wi-Fi, and the other player must have chosen \"Host world\". Playing as %s." % str(character.get("name", "?")))
	_hosts_box = VBoxContainer.new()
	_hosts_box.add_theme_constant_override("separation", 8)
	_content.add_child(_hosts_box)
	_status_label = _text("Looking for worlds...")
	if not _discovery.start():
		_status_label.text = "Searching is not available here. Type the host's code below."
	_text("Nothing showing up? Type the code that the host sees in their menu:")
	_code_edit = LineEdit.new()
	_code_edit.placeholder_text = "for example 192.168.0.12"
	_code_edit.custom_minimum_size = Vector2(0, 52)
	_code_edit.text = DiscoveryScript.last_host()
	_content.add_child(_code_edit)
	_button("Connect with code", _join_with_code, true)
	_button("Back", _show_characters)


func _process(delta: float) -> void:
	if _page != "join_list" or _hosts_box == null:
		return
	_refresh_timer -= delta
	if _refresh_timer > 0.0:
		return
	_refresh_timer = 0.6
	var hosts: Array = _discovery.hosts()
	var signature := ""
	for info in hosts:
		signature += "%s|%s|%s;" % [str(info["ip"]), str(info["world"]), str(info["host"])]
	if signature == _hosts_signature:
		return
	_hosts_signature = signature
	for child in _hosts_box.get_children():
		_hosts_box.remove_child(child)
		child.queue_free()
	for info in hosts:
		var button := Button.new()
		button.text = "%s\nhosted by %s" % [str(info["world"]), str(info["host"])]
		button.custom_minimum_size = Vector2(0, 62)
		button.pressed.connect(_join_host.bind(str(info["ip"])))
		_hosts_box.add_child(button)
	if _status_label != null:
		_status_label.text = "Tap a world to join it." if not hosts.is_empty() else "Looking for worlds..."


func _join_host(ip: String) -> void:
	join_chosen.emit(_join_character, ip)


func _join_with_code() -> void:
	var code := _code_edit.text.strip_edges()
	if code == "":
		_error("Type the host's code first.")
		return
	join_chosen.emit(_join_character, code)


## Shows a message on the main page (used when joining did not work).
func show_message(text: String) -> void:
	_show_main()
	_error(text)


## Asks before deleting a world or a character (kind is "world" or "character").
func _ask_delete(kind: String, record: Dictionary) -> void:
	_delete_return = _show_worlds if kind == "world" else _show_characters
	_clear()
	_page = "confirm_delete"
	var record_name := str(record.get("name", "?"))
	var in_use := (
		(kind == "world" and in_game and str(record.get("id", "")) == str(current_world.get("id", "")))
		or (kind == "character" and in_game and str(record.get("id", "")) == current_character_id)
	)
	_title("Delete %s?" % kind)
	if in_use:
		_text("\"%s\" is being played right now, so it cannot be deleted. Leave it first." % record_name)
		_button("Back", _delete_return)
		return
	_text("Delete the %s \"%s\"? This cannot be undone." % [kind, record_name])
	_button("Yes, delete it", _do_delete.bind(kind, record))
	_button("Cancel", _delete_return)


func _do_delete(kind: String, record: Dictionary) -> void:
	if kind == "world":
		WorldStore.delete_world(str(record.get("id", "")))
	else:
		CharacterStore.delete_character(str(record.get("id", "")))
	_delete_return.call()


func _start_creation() -> void:
	_creation = CreationScript.new()
	_creation.allow_cancel = true
	_creation.finished.connect(_on_creation_finished)
	_creation.cancelled.connect(_on_creation_cancelled)
	add_child(_creation)


func _on_creation_finished(character: Dictionary) -> void:
	CharacterStore.save_character(character)
	_remove_creation()
	_choose_character(character)


func _on_creation_cancelled() -> void:
	_remove_creation()


func _remove_creation() -> void:
	if _creation != null:
		_creation.queue_free()
		_creation = null


## The system "back" gesture: goes back one step, and closes the menu from the
## in-game start page. On the very first page of a fresh start it does nothing.
func handle_back() -> void:
	if _creation != null:
		_creation.handle_back()
		return
	match _page:
		"root":
			closed.emit()
		"main":
			if in_game:
				_show_root()
		"worlds":
			_show_main()
		"new_world":
			_show_worlds()
		"characters":
			if _mode == "host":
				_show_worlds()
			elif _mode == "change":
				_show_root()
			else:
				_show_main()
		"join_list":
			_show_characters()
		"confirm_delete":
			_delete_return.call()
