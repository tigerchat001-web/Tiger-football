extends Node
class_name TigerOnlineRoomMatchBridge

## Bridges the room peer's direct WebRTC data channel into an already-created
## two-team match. Host phone simulates the match; guest sends input intent only.
## This is an initial snapshot/input bridge, not lag compensation or anti-cheat.

const MAX_BUTTON_MASK := (1 << 24) - 1
const MIN_INPUT_INTERVAL_MS := 5
const ACTION_BITS := {
	&"sprint": 1 << 0, &"kick": 1 << 1, &"control_ball": 1 << 2,
	&"pass_ball": 1 << 3, &"pass_through": 1 << 4,
	&"pass_lofted_through": 1 << 5, &"one_two": 1 << 6,
	&"skill_feint": 1 << 7, &"skill_stepover": 1 << 8,
	&"skill_roulette": 1 << 9, &"pass_lofted": 1 << 10,
	&"pass_driven": 1 << 11, &"cross_ball": 1 << 12,
	&"tackle": 1 << 13, &"slide_tackle": 1 << 14,
	&"call_second_defender": 1 << 15, &"finesse_shot": 1 << 16,
	&"chip_shot": 1 << 17, &"switch_player": 1 << 18,
	&"pressure": 1 << 19, &"shield_ball": 1 << 20,
	&"volley_shot": 1 << 21, &"header_shot": 1 << 22,
	&"jockey": 1 << 23,
}

@export var room_peer: TigerOnlineRoomPeer
@export var home_player: TigerPlayerController
@export var away_player: TigerPlayerController
@export var ball: RigidBody3D
@export_range(5.0, 30.0, 1.0) var snapshot_rate_hz := 20.0
@export_range(5.0, 60.0, 1.0) var guest_input_rate_hz := 30.0

var _configured := false
var _snapshot_elapsed := 0.0
var _input_elapsed := 0.0
var _snapshot_sequence := 0
var _last_input_sequence := 0
var _last_snapshot_sequence := 0
var _last_input_time_ms := 0

func _ready() -> void:
	if room_peer != null:
		_bind_peer_signals()
		if room_peer.is_data_channel_open():
			_configure_match()

func bind_match(peer: TigerOnlineRoomPeer, home: TigerPlayerController, away: TigerPlayerController, match_ball: RigidBody3D) -> bool:
	if peer == null or home == null or away == null or match_ball == null:
		return false
	room_peer = peer
	home_player = home
	away_player = away
	ball = match_ball
	_bind_peer_signals()
	if room_peer.is_data_channel_open():
		return _configure_match()
	return true

func _bind_peer_signals() -> void:
	if room_peer == null:
		return
	if not room_peer.peer_connected.is_connected(_on_peer_connected):
		room_peer.peer_connected.connect(_on_peer_connected)
	if not room_peer.gameplay_packet_received.is_connected(_on_gameplay_packet_received):
		room_peer.gameplay_packet_received.connect(_on_gameplay_packet_received)

func _physics_process(delta: float) -> void:
	if not _configured or room_peer == null or not room_peer.is_data_channel_open():
		return
	if room_peer.is_room_host():
		_snapshot_elapsed += delta
		if _snapshot_elapsed >= 1.0 / maxf(snapshot_rate_hz, 1.0):
			_snapshot_elapsed = 0.0
			_publish_snapshot()
	else:
		_input_elapsed += delta
		if _input_elapsed >= 1.0 / maxf(guest_input_rate_hz, 1.0):
			_input_elapsed = 0.0
			_send_guest_input()

func _on_peer_connected() -> void:
	_configure_match()

func _configure_match() -> bool:
	if _configured:
		return true
	if room_peer == null or home_player == null or away_player == null or ball == null:
		return false
	if not is_instance_valid(home_player) or not is_instance_valid(away_player) or not is_instance_valid(ball):
		return false
	if home_player == away_player:
		return false
	home_player.controlled_ball = ball
	away_player.controlled_ball = ball
	home_player.team_group = &"team_home"
	home_player.teammate_group = &"team_home"
	away_player.team_group = &"team_away"
	away_player.teammate_group = &"team_away"
	home_player.add_to_group(&"team_home")
	away_player.add_to_group(&"team_away")
	if room_peer.is_room_host():
		home_player.can_control = true
		home_player.set_network_input_enabled(false)
		away_player.can_control = true
		away_player.set_network_input_enabled(true)
		home_player.set_physics_process(true)
		away_player.set_physics_process(true)
		ball.freeze = false
	else:
		home_player.can_control = false
		away_player.can_control = false
		home_player.set_network_input_enabled(false)
		away_player.set_network_input_enabled(false)
		home_player.set_physics_process(false)
		away_player.set_physics_process(false)
		ball.freeze = true
	_configured = true
	return true

func _send_guest_input() -> void:
	_last_input_sequence += 1
	var movement := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var buttons := 0
	for action in ACTION_BITS:
		if Input.is_action_pressed(action):
			buttons |= int(ACTION_BITS[action])
	room_peer.send_gameplay_packet({
		"kind": "input",
		"sequence": _last_input_sequence,
		"movement": [movement.x, movement.y],
		"buttons": buttons,
	})

func _on_gameplay_packet_received(packet: Dictionary) -> void:
	if not _configured:
		return
	if room_peer.is_room_host():
		var decoded := decode_input_packet(packet)
		if decoded.is_empty():
			return
		var sequence: int = decoded.sequence
		var now := Time.get_ticks_msec()
		if sequence <= _last_input_sequence or (_last_input_time_ms > 0 and now - _last_input_time_ms < MIN_INPUT_INTERVAL_MS):
			return
		_last_input_sequence = sequence
		_last_input_time_ms = now
		away_player.apply_network_input(decoded.movement, decoded.buttons)
	else:
		_apply_snapshot(packet)

static func decode_input_packet(packet: Dictionary) -> Dictionary:
	if packet.get("kind") != "input":
		return {}
	if typeof(packet.get("sequence")) != TYPE_INT or typeof(packet.get("buttons")) != TYPE_INT:
		return {}
	var movement_data = packet.get("movement")
	if not movement_data is Array or movement_data.size() != 2:
		return {}
	if typeof(movement_data[0]) not in [TYPE_INT, TYPE_FLOAT] or typeof(movement_data[1]) not in [TYPE_INT, TYPE_FLOAT]:
		return {}
	var movement := Vector2(float(movement_data[0]), float(movement_data[1]))
	if not movement.is_finite():
		return {}
	if movement.length() > 1.0:
		movement = movement.normalized()
	var buttons: int = int(packet.buttons)
	if buttons < 0 or buttons > MAX_BUTTON_MASK or int(packet.sequence) < 1:
		return {}
	return {"sequence": int(packet.sequence), "movement": movement, "buttons": buttons}

func _publish_snapshot() -> void:
	_snapshot_sequence += 1
	room_peer.send_gameplay_packet({
		"kind": "snapshot",
		"sequence": _snapshot_sequence,
		"home_position": _vector3_to_array(home_player.global_position),
		"home_yaw": home_player.global_rotation.y,
		"away_position": _vector3_to_array(away_player.global_position),
		"away_yaw": away_player.global_rotation.y,
		"ball_position": _vector3_to_array(ball.global_position),
		"ball_rotation": [ball.global_rotation.x, ball.global_rotation.y, ball.global_rotation.z],
		"ball_velocity": _vector3_to_array(ball.linear_velocity),
	})

static func is_snapshot_sequence_newer(sequence: int, last_sequence: int) -> bool:
	return sequence > 0 and sequence > last_sequence

func _apply_snapshot(packet: Dictionary) -> void:
	if packet.get("kind") != "snapshot" or typeof(packet.get("sequence")) != TYPE_INT:
		return
	var snapshot_sequence: int = int(packet.sequence)
	if not is_snapshot_sequence_newer(snapshot_sequence, _last_snapshot_sequence):
		return
	var home_position: Variant = _array_to_vector3(packet.get("home_position"))
	var away_position: Variant = _array_to_vector3(packet.get("away_position"))
	var ball_position: Variant = _array_to_vector3(packet.get("ball_position"))
	var ball_rotation: Variant = _array_to_vector3(packet.get("ball_rotation"))
	var ball_velocity: Variant = _array_to_vector3(packet.get("ball_velocity"))
	if home_position == null or away_position == null or ball_position == null or ball_rotation == null or ball_velocity == null:
		return
	if typeof(packet.get("home_yaw")) not in [TYPE_INT, TYPE_FLOAT] or typeof(packet.get("away_yaw")) not in [TYPE_INT, TYPE_FLOAT]:
		return
	var home_yaw := float(packet.home_yaw)
	var away_yaw := float(packet.away_yaw)
	if not is_finite(home_yaw) or not is_finite(away_yaw):
		return
	_last_snapshot_sequence = snapshot_sequence
	home_player.global_position = home_position
	home_player.global_rotation.y = home_yaw
	away_player.global_position = away_position
	away_player.global_rotation.y = away_yaw
	ball.global_position = ball_position
	ball.global_rotation = ball_rotation
	ball.linear_velocity = ball_velocity

static func _vector3_to_array(value: Vector3) -> Array:
	return [value.x, value.y, value.z]

static func _array_to_vector3(value) -> Variant:
	if not value is Array or value.size() != 3:
		return null
	for component in value:
		if typeof(component) not in [TYPE_INT, TYPE_FLOAT]:
			return null
	var result := Vector3(float(value[0]), float(value[1]), float(value[2]))
	return result if result.is_finite() else null
