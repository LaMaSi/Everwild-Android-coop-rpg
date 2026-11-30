extends Node
## Finds worlds hosted on the same Wi-Fi. A hosting phone shouts a short message
## once a second (UDP broadcast); this node listens for those messages and keeps a
## list of the worlds it heard. Also holds the helpers both sides share.

const PORT := 24568
const GAME_ID := "everwild"
const FORGET_AFTER_MSEC := 4000

var _udp: PacketPeerUDP
var _hosts: Dictionary = {}


## The text a host sends.
static func encode(world_name: String, host_name: String, players: int, game_port: int) -> PackedByteArray:
	var message := {"g": GAME_ID, "w": world_name, "h": host_name, "n": players, "p": game_port}
	return JSON.stringify(message).to_utf8_buffer()


## Reads a message; an empty dictionary if it is not from this game.
static func decode(bytes: PackedByteArray) -> Dictionary:
	var parsed: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	if not parsed is Dictionary:
		return {}
	var message: Dictionary = parsed
	if str(message.get("g", "")) != GAME_ID:
		return {}
	return {
		"world": str(message.get("w", "?")),
		"host": str(message.get("h", "?")),
		"players": int(message.get("n", 0)),
		"port": int(message.get("p", 0)),
	}


## This phone's address on the home network ("" if there is none).
static func local_address() -> String:
	for address in IP.get_local_addresses():
		var text := str(address)
		if text.count(".") == 3 and (text.begins_with("192.168.") or text.begins_with("10.") or text.begins_with("172.")):
			return text
	return ""


## The address of the world joined last time, so it need not be typed again.
static func last_host() -> String:
	var config := ConfigFile.new()
	if config.load("user://lan.cfg") != OK:
		return ""
	return str(config.get_value("lan", "last_ip", ""))


static func remember_host(ip: String) -> void:
	var config := ConfigFile.new()
	config.set_value("lan", "last_ip", ip)
	config.save("user://lan.cfg")


## Starts listening. Does nothing on a machine without a screen (the cloud tests).
func start() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	stop()
	_udp = PacketPeerUDP.new()
	if _udp.bind(PORT, "*") != OK:
		_udp = null
		return false
	return true


func stop() -> void:
	if _udp != null:
		_udp.close()
		_udp = null
	_hosts.clear()


func is_listening() -> bool:
	return _udp != null


func _process(_delta: float) -> void:
	if _udp == null:
		return
	while _udp.get_available_packet_count() > 0:
		var bytes := _udp.get_packet()
		var info := decode(bytes)
		if info.is_empty():
			continue
		info["ip"] = _udp.get_packet_ip()
		info["seen"] = Time.get_ticks_msec()
		_hosts[str(info["ip"])] = info


## The worlds heard recently.
func hosts() -> Array:
	var now := Time.get_ticks_msec()
	var found: Array = []
	for key in _hosts.keys():
		var info: Dictionary = _hosts[key]
		if now - int(info["seen"]) > FORGET_AFTER_MSEC:
			_hosts.erase(key)
		else:
			found.append(info)
	return found
