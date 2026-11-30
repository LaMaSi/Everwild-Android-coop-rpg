extends RefCounted
## The rules that turn a character's choices into numbers: levels, experience,
## life, mana and attack damage. Kept in one place so the balance can be changed
## here (and in data/rules.json) without touching combat or interface code.
##
## A character is the Dictionary saved by character_store.gd. Missing fields
## (for example in older saves) fall back to sensible defaults.

const GameData = preload("res://scripts/character/game_data.gd")
const DEFAULT_WEAPON := "short_sword"


static func attribute(character: Dictionary, stat: String) -> int:
	var stats: Dictionary = character.get("stats", {})
	return int(stats.get(stat, 1))


static func level(character: Dictionary) -> int:
	return maxi(1, int(character.get("level", 1)))


static func xp(character: Dictionary) -> int:
	return int(character.get("xp", 0))


static func unspent_points(character: Dictionary) -> int:
	return int(character.get("unspent_points", 0))


static func max_level() -> int:
	return int(GameData.rules().get("max_level", 10))


static func is_max_level(character: Dictionary) -> bool:
	return level(character) >= max_level()


## Experience needed to go from `at_level` to the next level.
static func xp_needed(at_level: int) -> int:
	var rules := GameData.rules()
	return int(rules.get("xp_base", 20)) + int(rules.get("xp_step", 10)) * (at_level - 1)


static func max_life(character: Dictionary) -> int:
	return 20 + 5 * attribute(character, "constitution") + 4 * (level(character) - 1)


static func max_mana(character: Dictionary) -> int:
	return 10 + 5 * attribute(character, "intelligence") + 2 * (level(character) - 1)


static func equipped_weapon_id(character: Dictionary) -> String:
	return str(character.get("equipped_weapon", DEFAULT_WEAPON))


static func equipped_weapon(character: Dictionary) -> Dictionary:
	var weapons := GameData.weapons()
	var id := equipped_weapon_id(character)
	if weapons.has(id):
		return weapons[id]
	return weapons.get(DEFAULT_WEAPON, {})


## Damage of one hit with the given weapon.
static func weapon_damage(character: Dictionary, weapon: Dictionary) -> int:
	var scaled := float(weapon.get("damage", 1)) + attribute(character, "strength") * float(weapon.get("strength_scale", 0.0))
	return maxi(1, roundi(scaled))


## Adds experience, handling level-ups. Returns how many levels were gained.
## Each level grants attribute points to spend (see data/rules.json).
static func add_xp(character: Dictionary, amount: int) -> int:
	if is_max_level(character):
		return 0
	var current_level := level(character)
	var current_xp := xp(character) + amount
	var gained := 0
	while current_level < max_level() and current_xp >= xp_needed(current_level):
		current_xp -= xp_needed(current_level)
		current_level += 1
		gained += 1
	if current_level >= max_level():
		current_xp = 0
	character["level"] = current_level
	character["xp"] = current_xp
	character["unspent_points"] = unspent_points(character) + gained * int(GameData.rules().get("points_per_level", 2))
	return gained


## Spends one unspent point on an attribute. Returns false if not allowed.
static func spend_point(character: Dictionary, stat: String) -> bool:
	var cap := int(GameData.rules().get("stat_cap", 10))
	if unspent_points(character) <= 0 or attribute(character, stat) >= cap:
		return false
	var stats: Dictionary = character.get("stats", {})
	stats[stat] = attribute(character, stat) + 1
	character["stats"] = stats
	character["unspent_points"] = unspent_points(character) - 1
	return true


# --- Gold, weapons, items and spells -------------------------------------------


static func gold(character: Dictionary) -> int:
	return int(character.get("gold", 0))


static func add_gold(character: Dictionary, amount: int) -> void:
	character["gold"] = maxi(0, gold(character) + amount)


## Ids of the weapons the character owns. Everyone starts with the short sword.
static func owned_weapons(character: Dictionary) -> Array:
	var owned: Array = character.get("weapons", [])
	if not owned.has(DEFAULT_WEAPON):
		owned = [DEFAULT_WEAPON] + owned
	return owned


static func add_weapon(character: Dictionary, weapon_id: String) -> void:
	var owned := owned_weapons(character).duplicate()
	if not owned.has(weapon_id):
		owned.append(weapon_id)
	character["weapons"] = owned


static func remove_weapon(character: Dictionary, weapon_id: String) -> void:
	if weapon_id == DEFAULT_WEAPON:
		return
	var owned := owned_weapons(character).duplicate()
	owned.erase(weapon_id)
	character["weapons"] = owned
	if equipped_weapon_id(character) == weapon_id:
		character["equipped_weapon"] = DEFAULT_WEAPON


static func equip_weapon(character: Dictionary, weapon_id: String) -> bool:
	if not owned_weapons(character).has(weapon_id):
		return false
	character["equipped_weapon"] = weapon_id
	return true


## Item id -> how many the character carries.
static func items(character: Dictionary) -> Dictionary:
	var carried: Dictionary = character.get("items", {})
	return carried


static func item_count(character: Dictionary, item_id: String) -> int:
	return int(items(character).get(item_id, 0))


static func add_item(character: Dictionary, item_id: String, amount: int = 1) -> void:
	var carried: Dictionary = items(character)
	carried[item_id] = maxi(0, item_count(character, item_id) + amount)
	if int(carried[item_id]) == 0:
		carried.erase(item_id)
	character["items"] = carried


static func spell(spell_id: String) -> Dictionary:
	var all_spells := GameData.spells()
	return all_spells.get(spell_id, {})


## Damage of one cast of a spell.
static func spell_damage(character: Dictionary, spell_data: Dictionary) -> int:
	var scaled := float(spell_data.get("damage", 1)) + attribute(character, "intelligence") * float(spell_data.get("intelligence_scale", 0.0))
	return maxi(1, roundi(scaled))
