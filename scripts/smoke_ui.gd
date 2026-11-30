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
const DiscoveryScript = preload("res://scripts/net/lan_discovery.gd")
const CoopScript = preload("res://scripts/net/coop.gd")
const RemotePlayerScript = preload("res://scripts/net/remote_player.gd")
const NetSlimeScript = preload("res://scripts/net/net_slime.gd")
const GameData = preload("res://scripts/character/game_data.gd")
const Quests = preload("res://scripts/character/quests.gd")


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
	# The co-op pieces that can be checked without a second phone.
	var decoded: Dictionary = DiscoveryScript.decode(DiscoveryScript.encode("Smoke World", "Smoke", 1, 24567))
	var net_ok: bool = str(decoded.get("world", "")) == "Smoke World" and int(decoded.get("port", 0)) == 24567
	net_ok = net_ok and DiscoveryScript.decode("{\"g\":\"other\"}".to_utf8_buffer()).is_empty()
	var coop = CoopScript.new()
	coop.name = "Coop"
	add_child(coop)
	coop.stop()
	var holder := Node2D.new()
	add_child(holder)
	var remote = RemotePlayerScript.new()
	remote.setup(character, "Guest")
	holder.add_child(remote)
	remote.apply_state(Vector2(10, 10), true, false)
	var puppet = NetSlimeScript.new()
	puppet.variant = "frost"
	holder.add_child(puppet)
	puppet.apply_state(Vector2(5, 5), "jump", 3, 9)
	puppet.take_damage(1, Vector2.RIGHT)
	await get_tree().process_frame
	puppet.pop()
	var quest_problems: PackedStringArray = []
	var all_quests := GameData.quests()
	for quest_id in all_quests:
		var quest: Dictionary = all_quests[quest_id]
		if not GameData.npcs().has(str(quest.get("giver", ""))):
			quest_problems.append("%s has no giver" % quest_id)
		if quest.has("ambition") and GameData.ambition(str(quest["ambition"])).is_empty():
			quest_problems.append("%s has an unknown ambition" % quest_id)
		var objective: Dictionary = quest.get("objective", {})
		if str(objective.get("type", "")) == "collect" and not GameData.items().has(str(objective.get("item", ""))):
			quest_problems.append("%s wants an unknown item" % quest_id)
	var tester := {"ambition": "knight", "ambition_step": 0, "items": {}, "quests": {}}
	Quests.accept(tester, "amb_knight_0")
	for i in 5:
		Quests.on_kill(tester, "green")
	var reward := Quests.turn_in(tester, "amb_knight_0")
	if reward.is_empty() or int(tester["ambition_step"]) != 1 or Quests.status(tester, "amb_knight_0") != "done":
		quest_problems.append("the quest flow did not work")
	print("SMOKE_QUESTS problems=%s" % str(quest_problems))
	if not quest_problems.is_empty():
		get_tree().quit(1)
		return
	print("SMOKE_NET ok=%s" % str(net_ok))
	if not net_ok:
		get_tree().quit(1)
		return
	print("SMOKE_UI done: worlds=%d characters=%d" % [WorldStore.list_worlds().size(), CharacterStore.list_characters().size()])
	get_tree().quit(0)
