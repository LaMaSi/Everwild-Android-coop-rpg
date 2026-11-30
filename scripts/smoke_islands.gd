extends Node
## Developer check (run by the cloud build): generates every island of the
## prototype world and verifies that all exits and locations exist and can be
## walked to from the island's start point. Also prints how long generation took.

const IslandScript = preload("res://scripts/world/island.gd")
const WorldGen = preload("res://scripts/world/world_gen.gd")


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
		if island.merchant_tile.x < 0:
			problems.append("the merchant was not placed")
		var places: Array = island.location_tiles()
		if places.size() != (spec["locations"] as Array).size():
			problems.append("only %d of %d locations placed" % [places.size(), (spec["locations"] as Array).size()])
		for tile in places:
			if not island.is_reachable(start, tile):
				problems.append("a location is not reachable")
		print(
			"SMOKE island %s %dx%d gen=%d ms props=%d slimes=%d plants=%d markers=%d problems=%s"
			% [spec["name"], island.cols, island.rows, island.gen_ms, island.prop_count, island.enemy_count, island.plant_count, markers.size(), str(problems)]
		)
		if not problems.is_empty():
			failures += 1
		island.queue_free()
	print("SMOKE_RESULT failures=%d" % failures)
	get_tree().quit(failures)
