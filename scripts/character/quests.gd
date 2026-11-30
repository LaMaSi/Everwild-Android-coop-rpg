extends RefCounted
## Tasks from NPCs. Quest definitions are in data/quests.json; what a character
## has done is stored in the character itself:
##   character["quests"] = {quest_id: {"status": "active" | "done", "progress": n}}
## Kill counts, visits and talks are counted in "progress"; collect quests look at
## the items the character carries and take them when the quest is handed in.

const GameData = preload("res://scripts/character/game_data.gd")
const Stats = preload("res://scripts/character/character_stats.gd")


static func definition(quest_id: String) -> Dictionary:
	return GameData.quests().get(quest_id, {})


static func _book(character: Dictionary) -> Dictionary:
	if not character.has("quests"):
		character["quests"] = {}
	return character["quests"]


## "available", "active", "ready" (can be handed in) or "done".
static func status(character: Dictionary, quest_id: String) -> String:
	var entry: Dictionary = _book(character).get(quest_id, {})
	if entry.is_empty():
		return "available"
	if str(entry.get("status", "")) == "done":
		return "done"
	return "ready" if is_complete(character, quest_id) else "active"


static func required(quest_id: String) -> int:
	var objective: Dictionary = definition(quest_id).get("objective", {})
	return maxi(1, int(objective.get("count", 1)))


static func progress(character: Dictionary, quest_id: String) -> int:
	var objective: Dictionary = definition(quest_id).get("objective", {})
	if str(objective.get("type", "")) == "collect":
		return mini(required(quest_id), Stats.item_count(character, str(objective.get("item", ""))))
	var entry: Dictionary = _book(character).get(quest_id, {})
	return mini(required(quest_id), int(entry.get("progress", 0)))


static func is_complete(character: Dictionary, quest_id: String) -> bool:
	return progress(character, quest_id) >= required(quest_id)


## A short line such as "Slimes 2/4" for the objective display.
static func progress_text(character: Dictionary, quest_id: String) -> String:
	var objective: Dictionary = definition(quest_id).get("objective", {})
	var count := "%d/%d" % [progress(character, quest_id), required(quest_id)]
	match str(objective.get("type", "")):
		"kill":
			var names := {"frost": "Frost slimes ", "scorpion": "Scorpions "}
			return str(names.get(str(objective.get("target", "")), "Slimes ")) + count
		"collect":
			var item: Dictionary = GameData.items().get(str(objective.get("item", "")), {})
			return "%s %s" % [str(item.get("name", "Items")), count]
		"visit":
			return "Visit %s" % str(objective.get("island", "?"))
		"talk":
			var npc: Dictionary = GameData.npcs().get(str(objective.get("npc", "")), {})
			return "Talk to %s" % str(npc.get("name", "someone"))
	return count


## Quests this person offers to this character right now (not done, ambition fits).
static func offers(character: Dictionary, town: String) -> Array:
	var npc: Dictionary = GameData.npcs().get(town, {})
	var found: Array = []
	for quest_id in npc.get("quests", []):
		var quest := definition(str(quest_id))
		if quest.is_empty() or status(character, str(quest_id)) == "done":
			continue
		if quest.has("ambition"):
			if str(character.get("ambition", "")) != str(quest["ambition"]):
				continue
			if int(character.get("ambition_step", 0)) != int(quest.get("step", 0)):
				continue
		found.append(str(quest_id))
	return found


static func accept(character: Dictionary, quest_id: String) -> void:
	_book(character)[quest_id] = {"status": "active", "progress": 0}


## Active quests (including ones ready to hand in), in the order they were taken.
static func active(character: Dictionary) -> Array:
	var found: Array = []
	for quest_id in _book(character):
		if str(_book(character)[quest_id].get("status", "")) == "active":
			found.append(str(quest_id))
	return found


static func done_count(character: Dictionary) -> int:
	var total := 0
	for quest_id in _book(character):
		if str(_book(character)[quest_id].get("status", "")) == "done":
			total += 1
	return total


## Something happened. Returns the quests that just became ready to hand in.
static func _count(character: Dictionary, type: String, matches: Callable) -> Array:
	var newly: Array = []
	for quest_id in active(character):
		var objective: Dictionary = definition(quest_id).get("objective", {})
		if str(objective.get("type", "")) != type or not matches.call(objective):
			continue
		var was_ready := is_complete(character, quest_id)
		var entry: Dictionary = _book(character)[quest_id]
		entry["progress"] = int(entry.get("progress", 0)) + 1
		if not was_ready and is_complete(character, quest_id):
			newly.append(quest_id)
	return newly


## An enemy was beaten. `variant` is "green" or "frost".
static func on_kill(character: Dictionary, variant: String) -> Array:
	return _count(
		character, "kill", func(objective: Dictionary) -> bool: return (str(objective.get("target", "slime")) == "slime" and variant != "scorpion") or str(objective.get("target", "")) == variant
	)


static func on_visit(character: Dictionary, island_name: String) -> Array:
	return _count(character, "visit", func(objective: Dictionary) -> bool: return str(objective.get("island", "")) == island_name)


static func on_talk(character: Dictionary, town: String) -> Array:
	return _count(character, "talk", func(objective: Dictionary) -> bool: return str(objective.get("npc", "")) == town)


## Hands a finished quest in: takes collected items, marks it done, moves the
## ambition forward. Returns the rewards ({"gold", "xp", "items"}) or {} if it was
## not ready. The caller pays them out.
static func turn_in(character: Dictionary, quest_id: String) -> Dictionary:
	if status(character, quest_id) != "ready":
		return {}
	var quest := definition(quest_id)
	var objective: Dictionary = quest.get("objective", {})
	if str(objective.get("type", "")) == "collect":
		Stats.add_item(character, str(objective.get("item", "")), -required(quest_id))
	_book(character)[quest_id]["status"] = "done"
	if quest.has("ambition") and str(character.get("ambition", "")) == str(quest["ambition"]):
		character["ambition_step"] = int(quest.get("step", 0)) + 1
	return quest.get("reward", {}).duplicate(true)


## The line for the character sheet: ambition and the milestone being worked on.
static func ambition_text(character: Dictionary) -> String:
	var info := GameData.ambition(str(character.get("ambition", "")))
	if info.is_empty():
		return ""
	var milestones: Array = info.get("milestones", [])
	var step := int(character.get("ambition_step", 0))
	var line := "Ambition: %s" % str(info.get("name", "?"))
	if step < milestones.size():
		line += "\n  Next: %s (%d of %d)" % [str(milestones[step]), step + 1, milestones.size()]
		var has_task := false
		for quest in GameData.quests().values():
			if str(quest.get("ambition", "")) == str(info.get("id", "")) and int(quest.get("step", -1)) == step:
				has_task = true
		if not has_task:
			line += "\n  (This part of your story is still being written.)"
	return line
