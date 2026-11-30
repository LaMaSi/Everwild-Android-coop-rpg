extends Node
## Two-player co-op over the home Wi-Fi.
##
## The host's phone holds the world and runs everything that happens in it
## (slimes, trees, the merchant). A guest's phone shows what the host sends
## (the other player, the slimes) and sends its own position and its hits. Each
## character stays on its owner's phone: the guest only shows its character to the
## host when joining.
##
## Roles: "solo" (nothing connected), "host" (listening, at most one guest) and
## "client" (a guest in somebody else's world).
## The node must be called "Coop" and sit at the same place in both phones' scene
## trees, because Godot matches remote calls by node path.

signal joined(info: Dictionary)
signal join_failed(reason: String)
signal connection_lost
signal peer_joined(guest_name: String)
signal peer_left(guest_name: String)
## A guest is told that the host is travelling to another island.
signal travel_offered(option: Dictionary, host_name: String)
## A guest must now enter this island (info: island_id, exit_id, state).
signal travel_go(info: Dictionary)
## The host is asked by a guest to travel.
signal travel_requested(option: Dictionary, guest_name: String, peer: int)
signal travel_refused
## The host proposed a trip and the guest answered (true = go together).
signal travel_answered(accepted: bool, option: Dictionary)
## The host took the proposal back.
signal offer_cancelled
signal damage_received(amount: int, direction: Vector2)
signal kill_reward(xp: int, gold: int, variant: String)

const GameData = preload("res://scripts/character/game_data.gd")
const LanDiscovery = preload("res://scripts/net/lan_discovery.gd")
const RemotePlayerScript = preload("res://scripts/net/remote_player.gd")
const NetSlimeScript = preload("res://scripts/net/net_slime.gd")

const PORT := 24567
const STATES := ["idle", "wander", "windup", "jump", "recover", "hurt"]
const VARIANTS := ["green", "frost", "scorpion"]
const SNAPSHOT_INTERVAL := 0.1
const STATE_INTERVAL := 0.066
const JOIN_TIMEOUT := 8.0

var role := "solo"
var world_name := ""
var host_name := ""
var host_character: Dictionary = {}
var world_seed := 0

## The island being shown and the player on this phone (set by the game).
var island: Node2D = null
var island_id := 0
var local_player: Node2D = null

var _peers: Dictionary = {}
var _enemy_puppets: Dictionary = {}
var _remote_players: Dictionary = {}
var _announcers: Array = []
var _announce_timer := 0.0
var _snapshot_timer := 0.0
var _state_timer := 0.0
var _join_character: Dictionary = {}
var _join_wait := 0.0
var _joined := false
var _last_option: Dictionary = {}
var _host_traveling := false
var _auto_follow: Array = []
var _proposal: Dictionary = {}
var _proposal_time := 0.0


func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


func is_host() -> bool:
	return role == "host"


func is_client() -> bool:
	return role == "client"


func has_peers() -> bool:
	return role == "host" and not _peers.is_empty()


func peer_name(peer: int) -> String:
	if _peers.has(peer):
		return str(_peers[peer]["name"])
	return "A friend"


# --- Starting and stopping ---------------------------------------------------


func start_host(new_world_name: String, new_seed: int, character: Dictionary) -> bool:
	stop()
	if DisplayServer.get_name() == "headless":
		return false
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 1) != OK:
		return false
	multiplayer.multiplayer_peer = peer
	role = "host"
	world_name = new_world_name
	world_seed = new_seed
	host_name = str(character.get("name", "Host"))
	host_character = character
	_setup_announcers()
	return true


func join(ip: String, character: Dictionary) -> void:
	stop()
	_join_character = character
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, PORT) != OK:
		join_failed.emit("Could not start connecting.")
		return
	multiplayer.multiplayer_peer = peer
	role = "client"
	_joined = false
	_join_wait = JOIN_TIMEOUT


func stop() -> void:
	_clear_puppets()
	for id in _peers.keys():
		var node: Node = _peers[id]["node"]
		if is_instance_valid(node):
			node.queue_free()
	_peers.clear()
	if role != "solo":
		var peer := multiplayer.multiplayer_peer
		if peer != null:
			peer.close()
		multiplayer.multiplayer_peer = null
	for announcer in _announcers:
		(announcer as PacketPeerUDP).close()
	_announcers.clear()
	role = "solo"
	_joined = false
	_join_wait = 0.0
	_host_traveling = false
	_auto_follow.clear()
	island = null
	local_player = null


func _setup_announcers() -> void:
	_announcers.clear()
	var targets: Array = ["255.255.255.255"]
	var mine := LanDiscovery.local_address()
	if mine != "":
		var parts := mine.split(".")
		targets.append("%s.%s.%s.255" % [parts[0], parts[1], parts[2]])
	for target in targets:
		var udp := PacketPeerUDP.new()
		udp.set_broadcast_enabled(true)
		if udp.set_dest_address(str(target), LanDiscovery.PORT) == OK:
			_announcers.append(udp)


# --- The game tells us where things are --------------------------------------


## Call before the current island is freed: puppets must not be freed with it.
func before_island_change() -> void:
	_clear_puppets()
	for id in _peers.keys():
		var node: Node = _peers[id]["node"]
		if is_instance_valid(node) and node.get_parent() != null:
			node.get_parent().remove_child(node)
		_peers[id]["here"] = false
	island = null


func set_island(new_island: Node2D, new_island_id: int, player: Node2D) -> void:
	island = new_island
	island_id = new_island_id
	local_player = player


## The host has finished entering an island: guests who agreed can follow now.
func host_arrived() -> void:
	_host_traveling = false
	for id in _auto_follow:
		_send_travel_go(int(id))
	_auto_follow.clear()


func _clear_puppets() -> void:
	for uid in _enemy_puppets.keys():
		var puppet: Node = _enemy_puppets[uid]
		if is_instance_valid(puppet):
			puppet.queue_free()
	_enemy_puppets.clear()
	for id in _remote_players.keys():
		var other: Node = _remote_players[id]
		if is_instance_valid(other):
			other.queue_free()
	_remote_players.clear()


# --- Every frame -------------------------------------------------------------


func _process(delta: float) -> void:
	if role == "host":
		_announce_timer -= delta
		if _announce_timer <= 0.0:
			_announce_timer = 1.0
			var packet := LanDiscovery.encode(world_name, host_name, _peers.size(), PORT)
			for announcer in _announcers:
				(announcer as PacketPeerUDP).put_packet(packet)
		if not _proposal.is_empty():
			_proposal_time -= delta
			if _proposal_time <= 0.0:
				var expired := _proposal
				_proposal = {}
				cancel_proposal_message()
				travel_answered.emit(false, expired)
		_snapshot_timer -= delta
		if _snapshot_timer <= 0.0 and island != null and local_player != null:
			_snapshot_timer = SNAPSHOT_INTERVAL
			_send_snapshot()
	elif role == "client":
		if not _joined and _join_wait > 0.0:
			_join_wait -= delta
			if _join_wait <= 0.0:
				stop()
				join_failed.emit("The host did not answer.")
				return
		_state_timer -= delta
		if _state_timer <= 0.0 and _joined and island != null and local_player != null:
			_state_timer = STATE_INTERVAL
			var moving: bool = local_player.velocity.length() > 5.0
			rpc_id(1, "srv_state", island_id, local_player.position, moving, local_player.is_dead, local_player.facing)


func _send_snapshot() -> void:
	var players: Array = [[1, local_player.position.x, local_player.position.y, local_player.velocity.length() > 5.0, local_player.is_dead, local_player.facing.x, local_player.facing.y]]
	var enemies: Array = []
	for node in get_tree().get_nodes_in_group("enemies"):
		if not node.has_method("net_state"):
			continue
		enemies.append(
			[
				int(node.uid),
				node.position.x,
				node.position.y,
				STATES.find(str(node.net_state())),
				int(node.health),
				int(node.max_health),
				VARIANTS.find(str(node.variant)),
			]
		)
	for id in _peers.keys():
		if _peers[id]["here"]:
			rpc_id(int(id), "cl_snapshot", players, enemies)


# --- Joining: the guest's side -----------------------------------------------


func _on_connected_to_server() -> void:
	rpc_id(1, "srv_hello", GameData.build_label(), _join_character)


func _on_connection_failed() -> void:
	if role == "client":
		stop()
		join_failed.emit("Could not reach the host. Are you on the same Wi-Fi?")


func _on_server_disconnected() -> void:
	if role == "client":
		var was_joined := _joined
		stop()
		if was_joined:
			connection_lost.emit()
		else:
			join_failed.emit("The host closed the connection.")


@rpc("authority", "call_remote", "reliable")
func cl_welcome(info: Dictionary) -> void:
	if role != "client":
		return
	_joined = true
	world_name = str(info.get("world_name", "World"))
	host_name = str(info.get("host_name", "Host"))
	host_character = info.get("host_character", {})
	joined.emit(info)


@rpc("authority", "call_remote", "reliable")
func cl_refused(reason: String) -> void:
	if role != "client":
		return
	call_deferred("stop")
	join_failed.emit(reason)


# --- Joining: the host's side ------------------------------------------------


@rpc("any_peer", "call_remote", "reliable")
func srv_hello(build: String, character: Dictionary) -> void:
	if role != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if build != GameData.build_label():
		rpc_id(id, "cl_refused", "Different versions: the host has %s, you have %s. Install the same build on both phones." % [GameData.build_label(), build])
		return
	if _peers.has(id):
		return
	if island == null:
		rpc_id(id, "cl_refused", "The host is travelling between islands. Try again in a moment.")
		return
	var guest_name := str(character.get("name", "Guest"))
	var proxy := RemotePlayerScript.new()
	proxy.peer_id = id
	proxy.setup(character, guest_name)
	proxy.damage_sink = _send_damage
	proxy.add_to_group("players")
	_peers[id] = {"name": guest_name, "character": character, "node": proxy, "here": true}
	island.add_entity(proxy)
	proxy.position = local_player.position
	rpc_id(
		id,
		"cl_welcome",
		{
			"world_name": world_name,
			"host_name": host_name,
			"host_character": host_character,
			"seed": world_seed,
			"island_id": island_id,
			"exit_id": -1,
			"state": island.state.duplicate(true),
		}
	)
	peer_joined.emit(guest_name)


func _on_peer_disconnected(id: int) -> void:
	if role != "host" or not _peers.has(id):
		return
	var guest_name := str(_peers[id]["name"])
	var node: Node = _peers[id]["node"]
	if is_instance_valid(node):
		node.queue_free()
	_peers.erase(id)
	_auto_follow.erase(id)
	peer_left.emit(guest_name)


# --- Positions and the slimes ------------------------------------------------


@rpc("any_peer", "call_remote", "unreliable_ordered")
func srv_state(guest_island: int, pos: Vector2, moving: bool, dead: bool, face: Vector2) -> void:
	if role != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if not _peers.has(id) or not _peers[id]["here"] or guest_island != island_id:
		return
	var node: Node = _peers[id]["node"]
	if is_instance_valid(node):
		node.apply_state(pos, moving, dead, face)


@rpc("authority", "call_remote", "unreliable_ordered")
func cl_snapshot(players: Array, enemies: Array) -> void:
	if role != "client" or island == null:
		return
	for entry in players:
		var id := int(entry[0])
		var other: Node = _remote_players.get(id)
		if other == null or not is_instance_valid(other):
			var created := RemotePlayerScript.new()
			created.peer_id = id
			created.setup(host_character, host_name)
			island.add_entity(created)
			_remote_players[id] = created
			other = created
		other.apply_state(Vector2(float(entry[1]), float(entry[2])), bool(entry[3]), bool(entry[4]), Vector2(float(entry[5]), float(entry[6])))
	var seen := {}
	for entry in enemies:
		var uid := int(entry[0])
		seen[uid] = true
		var puppet: Node = _enemy_puppets.get(uid)
		if puppet == null or not is_instance_valid(puppet):
			var created_slime := NetSlimeScript.new()
			created_slime.uid = uid
			created_slime.variant = str(VARIANTS[clampi(int(entry[6]), 0, VARIANTS.size() - 1)])
			created_slime.hit_sink = _send_hit
			island.add_entity(created_slime)
			_enemy_puppets[uid] = created_slime
			puppet = created_slime
		var state_index := clampi(int(entry[3]), 0, STATES.size() - 1)
		puppet.apply_state(Vector2(float(entry[1]), float(entry[2])), str(STATES[state_index]), int(entry[4]), int(entry[5]))
	for uid in _enemy_puppets.keys():
		if not seen.has(uid):
			var gone: Node = _enemy_puppets[uid]
			if is_instance_valid(gone):
				gone.pop()
			_enemy_puppets.erase(uid)


func _send_hit(uid: int, amount: int, direction: Vector2, knockback: float) -> void:
	if role == "client" and _joined:
		rpc_id(1, "srv_hit", uid, amount, direction, knockback)


@rpc("any_peer", "call_remote", "reliable")
func srv_hit(uid: int, amount: int, direction: Vector2, knockback: float) -> void:
	if role != "host":
		return
	for node in get_tree().get_nodes_in_group("enemies"):
		if node.has_method("net_state") and int(node.uid) == uid:
			node.take_damage(clampi(amount, 1, 60), direction.normalized(), clampf(knockback, 0.0, 500.0))
			return


func _send_damage(peer: int, amount: int, direction: Vector2) -> void:
	if role == "host":
		rpc_id(peer, "cl_damage", amount, direction)


@rpc("authority", "call_remote", "reliable")
func cl_damage(amount: int, direction: Vector2) -> void:
	if role == "client":
		damage_received.emit(amount, direction)


## The host tells guests what a slain slime was worth (experience and coins are shared).
func broadcast_kill(xp: int, gold: int, variant: String) -> void:
	if role != "host":
		return
	for id in _peers.keys():
		rpc_id(int(id), "cl_kill", xp, gold, variant)


@rpc("authority", "call_remote", "reliable")
func cl_kill(xp: int, gold: int, variant: String) -> void:
	if role == "client":
		kill_reward.emit(xp, gold, variant)


# --- Travelling between islands ------------------------------------------------


## The host asks the guest whether to travel together. Nothing happens until the
## guest answers (see `travel_answered`); a "no" cancels the trip for both.
func propose_travel(option: Dictionary) -> void:
	if role != "host" or _peers.is_empty():
		return
	_proposal = option
	_proposal_time = 20.0
	for id in _peers.keys():
		rpc_id(int(id), "cl_travel_offer", option, host_name)


func cancel_proposal() -> void:
	if _proposal.is_empty():
		return
	_proposal = {}
	cancel_proposal_message()


func cancel_proposal_message() -> void:
	for id in _peers.keys():
		rpc_id(int(id), "cl_offer_cancelled")


## The host is travelling and the guest comes along (both agreed).
func begin_travel(option: Dictionary) -> void:
	if role != "host":
		return
	_last_option = option
	_host_traveling = true
	for id in _peers.keys():
		_peers[id]["here"] = false
		if not _auto_follow.has(id):
			_auto_follow.append(id)


func _send_travel_go(id: int) -> void:
	if not _peers.has(id) or island == null:
		return
	var node: Node = _peers[id]["node"]
	if is_instance_valid(node) and node.get_parent() == null:
		island.add_entity(node)
	_peers[id]["here"] = true
	var state: Dictionary = island.state.duplicate(true)
	rpc_id(id, "cl_travel_go", {"island_id": island_id, "exit_id": int(_last_option.get("to_exit", -1)), "state": state})


@rpc("authority", "call_remote", "reliable")
func cl_travel_offer(option: Dictionary, from_name: String) -> void:
	if role == "client":
		travel_offered.emit(option, from_name)


@rpc("authority", "call_remote", "reliable")
func cl_travel_go(info: Dictionary) -> void:
	if role == "client":
		travel_go.emit(info)


@rpc("authority", "call_remote", "reliable")
func cl_travel_refused() -> void:
	if role == "client":
		travel_refused.emit()


## The guest answers the host's proposal.
func answer_offer(accept: bool) -> void:
	if role == "client" and _joined:
		rpc_id(1, "srv_answer", accept)


@rpc("any_peer", "call_remote", "reliable")
func srv_answer(accept: bool) -> void:
	if role != "host" or _proposal.is_empty():
		return
	var option := _proposal
	_proposal = {}
	travel_answered.emit(accept, option)


@rpc("authority", "call_remote", "reliable")
func cl_offer_cancelled() -> void:
	if role == "client":
		offer_cancelled.emit()


## A guest asks the host to travel to another island.
func request_travel(option: Dictionary) -> void:
	if role == "client" and _joined:
		rpc_id(1, "srv_travel_request", option)


@rpc("any_peer", "call_remote", "reliable")
func srv_travel_request(option: Dictionary) -> void:
	if role != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if _peers.has(id):
		travel_requested.emit(option, str(_peers[id]["name"]), id)


func refuse_request(peer: int) -> void:
	if role == "host" and _peers.has(peer):
		rpc_id(peer, "cl_travel_refused")


# --- Trees, plants and the other player's swing ---------------------------------


## A tree was chopped or a plant picked here: tell the other phone.
func send_object(kind: String, uid: int) -> void:
	if role == "host":
		for id in _peers.keys():
			if _peers[id]["here"]:
				rpc_id(int(id), "cl_object", kind, uid)
	elif role == "client" and _joined:
		rpc_id(1, "srv_object", kind, uid)


@rpc("any_peer", "call_remote", "reliable")
func srv_object(kind: String, uid: int) -> void:
	if role == "host" and island != null:
		island.apply_remote_object(kind, uid)


@rpc("authority", "call_remote", "reliable")
func cl_object(kind: String, uid: int) -> void:
	if role == "client" and island != null:
		island.apply_remote_object(kind, uid)


func send_swing(weapon_id: String, facing: Vector2) -> void:
	if role == "host":
		for id in _peers.keys():
			if _peers[id]["here"]:
				rpc_id(int(id), "cl_swing", weapon_id, facing)
	elif role == "client" and _joined:
		rpc_id(1, "srv_swing", weapon_id, facing)


@rpc("any_peer", "call_remote", "reliable")
func srv_swing(weapon_id: String, facing: Vector2) -> void:
	if role != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if _peers.has(id) and is_instance_valid(_peers[id]["node"]):
		_peers[id]["node"].play_swing(weapon_id, facing)


@rpc("authority", "call_remote", "reliable")
func cl_swing(weapon_id: String, facing: Vector2) -> void:
	if role != "client":
		return
	var other: Node = _remote_players.get(1)
	if other != null and is_instance_valid(other):
		other.play_swing(weapon_id, facing)
