class_name NetworkManager
extends Node
## Handles ENet Host/Join connections for 1v1 Online Clash Royale matches.

signal connection_succeeded
signal connection_failed
signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)

enum NetMode { OFFLINE_BOT, ONLINE_HOST, ONLINE_CLIENT }

const DEFAULT_PORT := 7777

var mode: NetMode = NetMode.OFFLINE_BOT
var peer: ENetMultiplayerPeer = null
var connected_peer_id: int = 0


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func host_game(port: int = DEFAULT_PORT) -> Error:
	disconnect_net()
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_server(port, 1)
	if err != OK:
		return err
	peer = enet
	multiplayer.multiplayer_peer = peer
	mode = NetMode.ONLINE_HOST
	connected_peer_id = 0
	return OK


func join_game(ip: String, port: int = DEFAULT_PORT) -> Error:
	disconnect_net()
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_client(ip.strip_edges(), port)
	if err != OK:
		return err
	peer = enet
	multiplayer.multiplayer_peer = peer
	mode = NetMode.ONLINE_CLIENT
	connected_peer_id = 1
	return OK


func disconnect_net() -> void:
	var old_peer := peer
	peer = null
	if multiplayer.multiplayer_peer and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if old_peer and old_peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
		old_peer.close()
	connected_peer_id = 0
	mode = NetMode.OFFLINE_BOT


func is_online() -> bool:
	return mode != NetMode.OFFLINE_BOT


func is_host() -> bool:
	return mode == NetMode.ONLINE_HOST


func is_client() -> bool:
	return mode == NetMode.ONLINE_CLIENT


func get_local_ipv4_list() -> Array[String]:
	var ips: Array[String] = []
	for addr in IP.get_local_addresses():
		if ":" in addr or addr.begins_with("127.") or addr.begins_with("169.254."):
			continue
		if addr not in ips:
			ips.append(addr)
	if ips.is_empty():
		ips.append("127.0.0.1")
	return ips


func _on_peer_connected(id: int) -> void:
	connected_peer_id = id
	peer_joined.emit(id)


func _on_peer_disconnected(id: int) -> void:
	call_deferred("_handle_peer_left", id)


func _on_connected_to_server() -> void:
	connected_peer_id = 1
	connection_succeeded.emit()


func _on_connection_failed() -> void:
	call_deferred("disconnect_net")
	connection_failed.emit()


func _on_server_disconnected() -> void:
	call_deferred("_handle_peer_left", 1)


func _handle_peer_left(id: int) -> void:
	if mode == NetMode.OFFLINE_BOT:
		return
	if connected_peer_id == id:
		connected_peer_id = 0
	peer_left.emit(id)
