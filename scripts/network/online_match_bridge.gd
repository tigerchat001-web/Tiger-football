extends Node
class_name TigerOnlineMatchBridge

## Connects an already-instanced two-team match to TigerOnlineSession.
## This is a wiring component, not a complete match scene or matchmaking UI.
## The host simulates gameplay; the joining device sends input intent only.

const ACTION_BITS := {
	&"sprint": 1 << 0,
	&"kick": 1 << 1,
	&"control_ball": 1 << 2,
	&"pass_ball": 1 << 3,
	&"pass_through": 1 << 4,
	&"pass_lofted_through": 1 << 5,
	&"one_two": 1 << 6,
	&"skill_feint": 1 << 7,
	&"skill_stepover": 1 << 8,
	&"skill_roulette": 1 << 9,
	&"pass_lofted": 1 << 10,
	&"pass_driven": 1 << 11,
	&"cross_ball": 1 << 12,
	&"tackle": 1 << 13,
	&"slide_tackle": 1 << 14,
	&"call_second_defender": 1 << 15,
	&"finesse_shot": 1 << 16,
	&"chip_shot": 1 << 17,
	&"switch_player": 1 << 18,
	&"pressure": 1 << 19,
	&"shield_ball": 1 << 20,
	&"volley_shot": 1 << 21,
	&"header_shot": 1 << 22,
	&"jockey": 1 << 23,
}

@export var session: TigerOnlineSession
@export var home_player: TigerPlayerController
@export var away_player: TigerPlayerController
@export var ball: RigidBody3D
@export_range(5.0, 60.0, 1.0) var snapshot_rate_hz: float = 20.0

var _snapshot_accumulator: float = 0.0
var _configured: bool = false

func _ready() -> void:
	if session != null:
		if not session.input_received.is_connected(_on_input_received):
			session.input_received.connect(_on_input_received)
		if not session.snapshot_received.is_connected(_on_snapshot_received):
			session.snapshot_received.connect(_on_snapshot_received)
		if not session.session_status_changed.is_connected(_on_session_status_changed):
			session.session_status_changed.connect(_on_session_status_changed)
		_try_configure()

func configure_match() -> bool:
	if session == null or home_player == null or away_player == null or ball == null:
		return false
	if not is_instance_valid(session) or not is_instance_valid(home_player) or not is_instance_valid(away_player) or not is_instance_valid(ball):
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
	if session.is_host():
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

func _physics_process(delta: float) -> void:
	if not _configured or session == null or not session.is_online():
		return
	if session.is_host():
		_snapshot_accumulator += delta
		var interval := 1.0 / maxf(snapshot_rate_hz, 1.0)
		if _snapshot_accumulator >= interval:
			_snapshot_accumulator = 0.0
			session.publish_snapshot(_build_authoritative_snapshot())
	else:
		var movement := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		session.send_local_input(movement, _read_local_button_mask())

func _try_configure() -> void:
	if session != null and session.is_online():
		configure_match()

func _on_session_status_changed(status: StringName, _detail: String) -> void:
	if status == &"hosting" or status == &"connected":
		_try_configure()

func _on_input_received(peer_id: int, movement: Vector2, buttons: int, _sequence: int) -> void:
	if not session.is_host() or peer_id <= 1 or away_player == null:
		return
	away_player.apply_network_input(movement, buttons)

func _read_local_button_mask() -> int:
	var mask := 0
	for action in ACTION_BITS:
		if Input.is_action_pressed(action):
			mask |= int(ACTION_BITS[action])
	return mask

func _build_authoritative_snapshot() -> Dictionary:
	return {
		"home_position": home_player.global_position,
		"home_rotation": home_player.global_rotation.y,
		"away_position": away_player.global_position,
		"away_rotation": away_player.global_rotation.y,
		"ball_position": ball.global_position,
		"ball_rotation": ball.global_rotation,
		"ball_linear_velocity": ball.linear_velocity,
	}

func _on_snapshot_received(snapshot: Dictionary) -> void:
	if session.is_host():
		return
	_apply_vector3(snapshot, "home_position", home_player, "global_position")
	_apply_rotation(snapshot, "home_rotation", home_player)
	_apply_vector3(snapshot, "away_position", away_player, "global_position")
	_apply_rotation(snapshot, "away_rotation", away_player)
	_apply_vector3(snapshot, "ball_position", ball, "global_position")
	if snapshot.get("ball_rotation") is Vector3 and ball != null:
		ball.global_rotation = snapshot["ball_rotation"]
	if snapshot.get("ball_linear_velocity") is Vector3 and ball != null:
		ball.linear_velocity = snapshot["ball_linear_velocity"]

func _apply_vector3(snapshot: Dictionary, key: String, target: Node3D, property_name: String) -> void:
	if target != null and snapshot.get(key) is Vector3:
		target.set(property_name, snapshot[key])

func _apply_rotation(snapshot: Dictionary, key: String, target: Node3D) -> void:
	if target != null and snapshot.get(key) is float:
		target.global_rotation.y = float(snapshot[key])
