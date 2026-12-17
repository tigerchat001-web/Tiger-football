extends Node
class_name TigerOnlineSession

## ENet transport foundation for two-device PvP.
## The host is peer 1 and owns match simulation. Remote peers submit bounded
## input intent only; clients never submit authoritative transforms or scores.

signal session_status_changed(status: StringName, detail: String)
signal remote_player_joined(peer_id: int, team: StringName)
signal remote_player_left(peer_id: int)
signal input_received(peer_id: int, movement: Vector2, buttons: int, sequence: int)
signal snapshot_received(snapshot: Dictionary)

const DEFAULT_PORT: int = 24560
const MAX_INPUT_VECTOR_LENGTH: float = 1.0
const MAX_BUTTON_MASK: int = (1 << 24) - 1
const MIN_INPUT_INTERVAL_MS: int = 5

var _last_sequence_by_peer: Dictionary = {}
var _last_input_time_by_peer: Dictionary = {}
var _team_by_peer: Dictionary = {}
var _local_sequence: int = 0
var _is_hosting: bool = false

func host_match(port: int = DEFAULT_PORT) -> Error:
	leave_match()
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_server(port, 1) # Host + one opponent = two players.
	if result != OK:
		session_status_changed.emit(&"error", "Could not host ENet server (error %d)." % result)
		return result
	multiplayer.multiplayer_peer = peer
	_is_hosting = true
	_team_by_peer[1] = &"team_home"
	_connect_peer_signals()
	session_status_changed.emit(&"hosting", "Waiting for one opponent on UDP port %d." % port)
	return OK

func join_match(address: String, port: int = DEFAULT_PORT) -> Error:
	leave_match()
	var host_address := address.strip_edges()
	if host_address.is_empty():
		return ERR_INVALID_PARAMETER
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_client(host_address, port)
	if result != OK:
		session_status_changed.emit(&"error", "Could not start ENet connection (error %d)." % result)
		return result
	multiplayer.multiplayer_peer = peer
	_is_hosting = false
	_connect_peer_signals()
	session_status_changed.emit(&"connecting", "Connecting to %s:%d." % [host_address, port])
	return OK

func leave_match() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	_last_sequence_by_peer.clear()
	_last_input_time_by_peer.clear()
	_team_by_peer.clear()
	_local_sequence = 0
	_is_hosting = false
	session_status_changed.emit(&"offline", "Disconnected.")

func is_online() -> bool:
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		return false
	return multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func is_host() -> bool:
	return _is_hosting and multiplayer.multiplayer_peer != null

func get_peer_team(peer_id: int) -> StringName:
	return _team_by_peer.get(peer_id, &"")

## Call from the local PAD/controller. The bitmask is game-defined action intent.
## It is deliberately not a transform, score, possession, or physics state.
func send_local_input(movement: Vector2, buttons: int) -> void:
	if not is_online():
		return
	_local_sequence += 1
	var safe_movement := sanitize_movement(movement)
	var safe_buttons := clampi(buttons, 0, MAX_BUTTON_MASK)
	if multiplayer.is_server():
		_accept_input(1, safe_movement, safe_buttons, _local_sequence)
	else:
		_rpc_submit_input.rpc_id(1, safe_movement, safe_buttons, _local_sequence)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_submit_input(movement: Vector2, buttons: int, sequence: int) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id <= 1 or not _team_by_peer.has(sender_id):
		return
	_accept_input(sender_id, movement, buttons, sequence)

func _accept_input(peer_id: int, movement: Vector2, buttons: int, sequence: int) -> void:
	if sequence <= int(_last_sequence_by_peer.get(peer_id, 0)):
		return
	var now := Time.get_ticks_msec()
	var previous_time := int(_last_input_time_by_peer.get(peer_id, 0))
	if previous_time > 0 and now - previous_time < MIN_INPUT_INTERVAL_MS:
		return
	var safe_movement := sanitize_movement(movement)
	var safe_buttons := clampi(buttons, 0, MAX_BUTTON_MASK)
	_last_sequence_by_peer[peer_id] = sequence
	_last_input_time_by_peer[peer_id] = now
	input_received.emit(peer_id, safe_movement, safe_buttons, sequence)

## Server publishes a compact authoritative state snapshot at the match layer's
## chosen tick rate. Only the server may call this method.
func publish_snapshot(snapshot: Dictionary) -> void:
	if not multiplayer.is_server() or not is_online():
		return
	_rpc_receive_snapshot.rpc(snapshot)

@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_receive_snapshot(snapshot: Dictionary) -> void:
	snapshot_received.emit(snapshot)

static func sanitize_movement(movement: Vector2) -> Vector2:
	if not movement.is_finite():
		return Vector2.ZERO
	if movement.length() > MAX_INPUT_VECTOR_LENGTH:
		return movement.normalized()
	return movement

func _connect_peer_signals() -> void:
	if not multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.connect(_on_peer_connected)
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	if not multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.connect(_on_connected_to_server)
	if not multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.connect(_on_connection_failed)
	if not multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.connect(_on_server_disconnected)

func _on_peer_connected(peer_id: int) -> void:
	if not _is_hosting or peer_id <= 1:
		return
	if _team_by_peer.size() >= 2:
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)
		return
	_team_by_peer[peer_id] = &"team_away"
	remote_player_joined.emit(peer_id, &"team_away")
	session_status_changed.emit(&"connected", "Opponent connected (peer %d)." % peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	_last_sequence_by_peer.erase(peer_id)
	_last_input_time_by_peer.erase(peer_id)
	_team_by_peer.erase(peer_id)
	remote_player_left.emit(peer_id)
	session_status_changed.emit(&"opponent_left", "Peer %d disconnected." % peer_id)

func _on_connected_to_server() -> void:
	_team_by_peer[multiplayer.get_unique_id()] = &"team_away"
	session_status_changed.emit(&"connected", "Connected to host. Waiting for match assignment.")

func _on_connection_failed() -> void:
	session_status_changed.emit(&"error", "Connection failed. Check address, port, firewall and network.")

func _on_server_disconnected() -> void:
	leave_match()
	session_status_changed.emit(&"error", "Host disconnected.")
