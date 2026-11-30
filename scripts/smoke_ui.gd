extends Node
## Developer check (run by the cloud build): opens the character creation
## screen and every page of the main menu so that script errors show up, and
## leaves one saved world, one character and a remembered session behind so the
## next check can start the game directly.

const MainMenuScript = preload("res://scripts/ui/main_menu.gd")
const CreationScript = preload("res://scripts/ui/character_creation.gd")
const CharacterStore = preload("res://scripts/character/character_store.gd")
const WorldStore = preload("res://scripts/world/world_store.gd")
const SessionStore = preload("res://scripts/character/session_store.gd")


func _ready() -> void:
	var world := WorldStore.create_world("Smoke World")
	var character := {
		"version": 1,
		"id": "csmoke",
		"name": "Smoke",
		"sprite_id": "wizard",
		"colors": {"a": "#c04040", "b": "#e0d040"},
		"stats":
		{"constitution": 3, "strength": 3, "dexterity": 2, "intelligence": 4, "wisdom": 2, "charisma": 1},
		"feats": ["born_warrior"],
		"flaws": ["frailty"],
	}
	CharacterStore.save_character(character)
	SessionStore.save_last(str(world["id"]), "csmoke")

	var creation = CreationScript.new()
	creation.allow_cancel = true
	add_child(creation)
	await get_tree().process_frame
	creation.queue_free()

	var menu = MainMenuScript.new()
	menu.in_game = true
	menu.current_world = world
	add_child(menu)
	await get_tree().process_frame
	menu.call("_start_flow", "change")
	await get_tree().process_frame
	menu.call("_show_main")
	await get_tree().process_frame
	menu.call("_show_root")
	await get_tree().process_frame
	menu.call("_start_flow", "host")
	await get_tree().process_frame
	menu.call("_show_new_world")
	await get_tree().process_frame
	menu.call("_choose_world", world)
	await get_tree().process_frame
	menu.call("_ask_delete", "character", character)
	await get_tree().process_frame
	menu.call("_start_flow", "host")
	menu.call("_ask_delete", "world", world)
	await get_tree().process_frame
	menu.call("_choose_world", world)
	await get_tree().process_frame
	menu.call("_start_creation")
	await get_tree().process_frame
	menu.call("_on_creation_cancelled")
	menu.call("_start_flow", "join")
	await get_tree().process_frame
	menu.call("_choose_character", character)
	await get_tree().process_frame
	print("SMOKE_UI done: worlds=%d characters=%d" % [WorldStore.list_worlds().size(), CharacterStore.list_characters().size()])
	get_tree().quit(0)
