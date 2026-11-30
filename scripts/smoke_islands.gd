extends Node
## Developer check (run by the cloud build): generates every island of the
## prototype world and verifies that all exits and locations exist and can be
## walked to from the island's start point. Also prints how long generation took.

const IslandScript = preload("res://scripts/world/island.gd")
const WorldGen = preload("res://scripts/world/world_gen.gd")
const GameData = preload("res://scripts/character/game_data.gd")


func _ready() -> void:
	var world := WorldGen.generate_world(12345)
	var failures := 0
	for spec in world["islands"]:
		var island = IslandScript.new()
		island.spec = spec
		island.merchant_chance = 1.0
		island.character_id = "smoke"
		island.state = {}
		add_child(island)
		island.generate()
		island.reveal_around(Vector2(island.cols * 16, island.rows * 16), Vector2(200, 240))
		island.save_seen()
		island.map_image()
		var markers: Array = island.map_markers()
		var start: Vector2i = island.spawn_tile(-1)
		var problems: PackedStringArray = []
		for exit_info in spec["exits"]:
			var gate: Vector2i = island.gate_tile(int(exit_info["id"]))
			if gate == Vector2i(-1, -1):
				problems.append("exit %d was not placed" % int(exit_info["id"]))
			elif not island.is_reachable(start, gate):
				problems.append("exit %d is not reachable" % int(exit_info["id"]))
		var expected_people := 0
		for entry in spec["locations"]:
			if str(entry[0]) == "village" and GameData.npcs().has(str(entry[1])):
				expected_people += 1
		var found_people := 0
		for person in get_tree().get_nodes_in_group("npcs"):
			if island.is_ancestor_of(person):
				found_people += 1
		if found_people < expected_people:
			problems.append("expected at least %d villagers, found %d" % [expected_people, found_people])
		if island.merchant_tile.x < 0:
			problems.append("the merchant was not placed")
		var places: Array = island.location_tiles()
		if places.size() != (spec["locations"] as Array).size():
			problems.append("only %d of %d locations placed" % [places.size(), (spec["locations"] as Array).size()])
		for tile in places:
			if not island.is_reachable(start, tile):
				problems.append("a location is not reachable")
		print(
			"SMOKE island %s %dx%d gen=%d ms props=%d slimes=%d plants=%d markers=%d people=%d problems=%s"
			% [spec["name"], island.cols, island.rows, island.gen_ms, island.prop_count, island.enemy_count, island.plant_count, markers.size(), found_people, str(problems)]
		)
		if not problems.is_empty():
			failures += 1
		island.queue_free()
	print("SMOKE_RESULT failures=%d" % failures)
	get_tree().quit(failures)
