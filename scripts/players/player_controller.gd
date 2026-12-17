extends CharacterBody3D
class_name TigerPlayerController

signal player_switch_requested
signal skill_move_requested(skill_name: StringName)
signal aerial_action_requested(action_name: StringName)

## Responsive player controller. Assign authored player visuals as a child scene.
@export_range(1.0, 12.0, 0.1) var move_speed: float = 5.2
@export_range(1.0, 2.5, 0.05) var sprint_multiplier: float = 1.45
@export_range(1.0, 30.0, 0.5) var acceleration: float = 18.0
@export_range(1.0, 30.0, 0.5) var braking: float = 22.0
@export_range(0.5, 4.0, 0.1) var kick_range: float = 2.0
@export_range(0.5, 3.0, 0.1) var control_range: float = 1.65
@export_range(0.1, 1.0, 0.05) var kick_power: float = 0.65
@export_range(0.1, 1.0, 0.05) var pass_power: float = 0.42
@export_range(0.1, 1.0, 0.05) var shot_power: float = 0.95
@export_range(0.0, 1.0, 0.05) var finesse_power: float = 0.72
@export_range(0.0, 2.0, 0.05) var chip_lift: float = 1.35
@export var teammate_group: StringName = &"tiger_teammates"
@export var team_group: StringName = &"team_home"
@export_range(0.5, 3.0, 0.1) var tackle_range: float = 1.7
@export_range(0.2, 3.0, 0.1) var tackle_cooldown: float = 1.0
@export_range(2.0, 40.0, 1.0) var pass_assist_range: float = 24.0
@export_range(2.0, 40.0, 1.0) var through_pass_lead: float = 8.0
@export_range(2.0, 30.0, 1.0) var second_defender_range: float = 22.0
@export_range(1.0, 10.0, 0.1) var defensive_support_speed: float = 4.6
@export_range(0.5, 3.0, 0.1) var defensive_pressure_distance: float = 1.35
@export_range(0.0, 1.0, 0.05) var defensive_intercept_lead: float = 0.25
@export_range(0.1, 1.0, 0.05) var jockey_speed_ratio: float = 0.52
@export_range(0.0, 1.0, 0.05) var pressure_assist_weight: float = 0.6
@export_range(0.2, 2.0, 0.05) var one_two_link_duration: float = 1.0
@export_range(1.0, 10.0, 0.1) var one_two_run_speed: float = 5.8
@export_range(0.2, 2.0, 0.05) var max_control_charge_seconds: float = 0.9
@export_range(0.5, 4.0, 0.1) var skill_move_cooldown: float = 1.0
@export_range(1.0, 8.0, 0.1) var skill_move_impulse: float = 3.2
@export var controlled_ball: RigidBody3D
@export var camera_reference: Camera3D
## `player1` uses the standard mobile/keyboard map; `player2` uses the local PvP map.
@export_enum("player1", "player2") var input_profile: StringName = &"player1"

var facing_direction: Vector3 = Vector3.FORWARD
var can_control: bool = true
var tackle_cooldown_remaining: float = 0.0
var second_defender_target: Node3D
var second_defender_requested: bool = false
var defensive_ai_enabled: bool = false
var one_two_return_target: Node3D
var one_two_time_remaining: float = 0.0
var one_two_run_active: bool = false
var skill_move_cooldown_remaining: float = 0.0
var pass_charge_seconds: float = 0.0
var shot_charge_seconds: float = 0.0
var network_input_enabled: bool = false
var _network_movement: Vector2 = Vector2.ZERO
var _network_buttons: int = 0
var _network_pressed_edges: int = 0
var _network_released_edges: int = 0

func _physics_process(delta: float) -> void:
	if defensive_ai_enabled and second_defender_requested:
		if process_second_defender_ai(delta):
			_clear_network_input_edges()
			return
	tackle_cooldown_remaining = maxf(0.0, tackle_cooldown_remaining - delta)
	skill_move_cooldown_remaining = maxf(0.0, skill_move_cooldown_remaining - delta)
	one_two_time_remaining = maxf(0.0, one_two_time_remaining - delta)
	if one_two_time_remaining <= 0.0:
		one_two_return_target = null
		one_two_run_active = false
	if one_two_run_active and not can_control:
		process_one_two_run_ai(delta)
		_clear_network_input_edges()
		return
	if not can_control:
		velocity = velocity.move_toward(Vector3.ZERO, braking * delta)
		move_and_slide()
		_update_owned_ball_offset(false)
		_clear_network_input_edges()
		return
	var input_vector: Vector2 = _network_movement if network_input_enabled else Input.get_vector(_action_name(&"move_left"), _action_name(&"move_right"), _action_name(&"move_forward"), _action_name(&"move_back"))
	var move_direction := _get_camera_relative_direction(input_vector)
	var pressure_direction := get_pressure_direction()
	var pressing := _is_action_pressed("pressure") and pressure_direction.length_squared() > 0.001
	var jockeying := _is_action_pressed("jockey") and pressure_direction.length_squared() > 0.001
	if pressing:
		move_direction = pressure_direction if move_direction.length_squared() < 0.001 else (move_direction + pressure_direction * pressure_assist_weight).normalized()
	var sprinting := _is_action_pressed("sprint")
	var shielding := _is_shielding_ball()
	var target_speed := move_speed * (sprint_multiplier if sprinting else 1.0) * (0.58 if shielding else 1.0) * (jockey_speed_ratio if jockeying else (1.08 if pressing else 1.0))
	var target_velocity := move_direction * target_speed
	var rate := acceleration if move_direction.length_squared() > 0.001 else braking
	velocity.x = move_toward(velocity.x, target_velocity.x, rate * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, rate * delta)
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0
	if move_direction.length_squared() > 0.001:
		facing_direction = move_direction.normalized()
		if jockeying or pressing:
			facing_direction = pressure_direction
		rotation.y = atan2(-facing_direction.x, -facing_direction.z)
	if _is_action_just_pressed("control_ball"):
		try_control_ball()
	if _is_action_just_pressed("pass_ball"):
		pass_charge_seconds = 0.0
	if _is_action_pressed("pass_ball"):
		pass_charge_seconds = minf(max_control_charge_seconds, pass_charge_seconds + delta)
	if _is_action_just_released("pass_ball"):
		try_pass_to_best_teammate(pass_charge_seconds / max_control_charge_seconds)
		pass_charge_seconds = 0.0
	if _is_action_just_pressed("pass_through"):
		try_through_pass(false)
	if _is_action_just_pressed("pass_lofted_through"):
		try_through_pass(true)
	if _is_action_just_pressed("one_two"):
		try_one_two_pass()
	if _is_action_just_pressed("skill_feint"):
		try_skill_move(&"body_feint")
	if _is_action_just_pressed("skill_stepover"):
		try_skill_move(&"stepover")
	if _is_action_just_pressed("skill_roulette"):
		try_skill_move(&"roulette")
	if _is_action_just_pressed("pass_lofted"):
		try_pass_ball(facing_direction, &"lofted")
	if _is_action_just_pressed("pass_driven"):
		try_pass_ball(facing_direction, &"driven")
	if _is_action_just_pressed("cross_ball"):
		try_cross_ball()
	if _is_action_just_pressed("tackle"):
		try_tackle_ball(false)
	if _is_action_just_pressed("slide_tackle"):
		try_tackle_ball(true)
	if _is_action_just_pressed("call_second_defender"):
		call_second_defender()
	if _is_action_just_pressed("switch_player"):
		player_switch_requested.emit()
	if _is_action_just_pressed("kick"):
		shot_charge_seconds = 0.0
	if _is_action_pressed("kick"):
		shot_charge_seconds = minf(max_control_charge_seconds, shot_charge_seconds + delta)
	if _is_action_just_released("kick"):
		try_shoot_ball(global_position + facing_direction * 18.0 + Vector3.UP, &"power", 0.5 + 0.5 * shot_charge_seconds / max_control_charge_seconds)
		shot_charge_seconds = 0.0
	if _is_action_just_pressed("finesse_shot"):
		try_shoot_ball(global_position + facing_direction * 18.0, &"finesse")
	if _is_action_just_pressed("chip_shot"):
		try_shoot_ball(global_position + facing_direction * 18.0 + Vector3.UP * 5.0, &"chip")
	if _is_action_just_pressed("volley_shot"):
		try_volley_shot(global_position + facing_direction * 18.0 + Vector3.UP * 0.2)
	if _is_action_just_pressed("header_shot"):
		try_header_shot(global_position + facing_direction * 18.0 + Vector3.UP * 0.8)
	move_and_slide()
	_update_owned_ball_offset(sprinting)
	_clear_network_input_edges()


func apply_network_input(movement: Vector2, buttons: int) -> void:
	var next_buttons := maxi(0, buttons)
	_network_pressed_edges |= next_buttons & ~_network_buttons
	_network_released_edges |= _network_buttons & ~next_buttons
	_network_movement = movement.limit_length(1.0) if movement.is_finite() else Vector2.ZERO
	_network_buttons = next_buttons
	network_input_enabled = true

func set_network_input_enabled(enabled: bool) -> void:
	network_input_enabled = enabled
	if not enabled:
		_network_movement = Vector2.ZERO
		_network_buttons = 0
		_clear_network_input_edges()

func _clear_network_input_edges() -> void:
	_network_pressed_edges = 0
	_network_released_edges = 0

func _network_action_bit(action: StringName) -> int:
	match action:
		&"sprint": return 1 << 0
		&"kick": return 1 << 1
		&"control_ball": return 1 << 2
		&"pass_ball": return 1 << 3
		&"pass_through": return 1 << 4
		&"pass_lofted_through": return 1 << 5
		&"one_two": return 1 << 6
		&"skill_feint": return 1 << 7
		&"skill_stepover": return 1 << 8
		&"skill_roulette": return 1 << 9
		&"pass_lofted": return 1 << 10
		&"pass_driven": return 1 << 11
		&"cross_ball": return 1 << 12
		&"tackle": return 1 << 13
		&"slide_tackle": return 1 << 14
		&"call_second_defender": return 1 << 15
		&"finesse_shot": return 1 << 16
		&"chip_shot": return 1 << 17
		&"switch_player": return 1 << 18
		&"pressure": return 1 << 19
		&"shield_ball": return 1 << 20
		&"volley_shot": return 1 << 21
		&"header_shot": return 1 << 22
		&"jockey": return 1 << 23
	return 0


func _action_name(action: StringName) -> StringName:
	if input_profile == &"player2":
		return StringName("p2_" + String(action))
	return action

func _is_action_pressed(action: StringName) -> bool:
	if network_input_enabled:
		return (_network_buttons & _network_action_bit(action)) != 0
	return Input.is_action_pressed(_action_name(action))

func _is_action_just_pressed(action: StringName) -> bool:
	if network_input_enabled:
		return (_network_pressed_edges & _network_action_bit(action)) != 0
	return Input.is_action_just_pressed(_action_name(action))

func _is_action_just_released(action: StringName) -> bool:
	if network_input_enabled:
		return (_network_released_edges & _network_action_bit(action)) != 0
	return Input.is_action_just_released(_action_name(action))

func _get_camera_relative_direction(input_vector: Vector2) -> Vector3:
	if input_vector.length_squared() < 0.001:
		return Vector3.ZERO
	if camera_reference == null:
		return Vector3(input_vector.x, 0.0, input_vector.y).normalized()
	var forward := -camera_reference.global_basis.z
	var right := camera_reference.global_basis.x
	forward.y = 0.0
	right.y = 0.0
	return (right.normalized() * input_vector.x + forward.normalized() * -input_vector.y).normalized()

func get_pressure_direction() -> Vector3:
	var ball := _get_ball()
	if ball == null:
		return Vector3.ZERO
	var owner_value = ball.get("possession_owner")
	if not owner_value is Node3D:
		return Vector3.ZERO
	var opponent := owner_value as Node3D
	if opponent.is_in_group(team_group):
		return Vector3.ZERO
	var direction := opponent.global_position - global_position
	direction.y = 0.0
	return direction.normalized() if direction.length_squared() > 0.001 else Vector3.ZERO
func _get_ball() -> Node:
	if controlled_ball == null or not is_instance_valid(controlled_ball):
		return null
	return controlled_ball

func _is_shielding_ball() -> bool:
	var ball := _get_ball()
	return ball != null and ball.has_method("is_possessed_by") and bool(ball.call("is_possessed_by", self)) and _is_action_pressed("shield_ball")

func _update_owned_ball_offset(sprinting: bool) -> void:
	var ball := _get_ball()
	if ball == null or not ball.has_method("is_possessed_by") or not bool(ball.call("is_possessed_by", self)):
		return
	if ball.has_method("set_possession_offset"):
		if _is_shielding_ball():
			ball.call("set_possession_offset", Vector3(0.48, 0.18, -0.28))
			return
		var speed_ratio := clampf(Vector2(velocity.x, velocity.z).length() / (move_speed * sprint_multiplier), 0.0, 1.0)
		var forward_distance := lerpf(0.92, 1.38, speed_ratio) + (0.16 if sprinting else 0.0)
		ball.call("set_possession_offset", Vector3(0.0, 0.22, -forward_distance))

func try_control_ball() -> bool:
	var ball := _get_ball()
	if ball == null or not ball.has_method("set_possession_owner") or global_position.distance_to(ball.global_position) > control_range:
		return false
	return bool(ball.call("set_possession_owner", self, Vector3(0.0, 0.22, -0.92)))

func try_tackle_ball(slide_tackle: bool = false) -> bool:
	if tackle_cooldown_remaining > 0.0:
		return false
	var ball := _get_ball()
	if ball == null or not ball.has_method("set_possession_owner"):
		return false
	var offset: Vector3 = ball.global_position - global_position
	offset.y = 0.0
	if offset.length() > tackle_range * (1.35 if slide_tackle else 1.0):
		return false
	var owner_value = ball.get("possession_owner")
	var current_owner: Node3D = owner_value as Node3D if owner_value is Node3D else null
	if current_owner == self or (current_owner != null and current_owner.is_in_group(team_group)):
		return false
	if not bool(ball.call("set_possession_owner", self, Vector3(0.0, 0.22, -0.92))):
		return false
	tackle_cooldown_remaining = tackle_cooldown * (1.4 if slide_tackle else 1.0)
	return true

func try_pass_ball(direction: Vector3 = Vector3.ZERO, pass_type: StringName = &"ground", power_scale: float = 1.0) -> bool:
	var ball := _get_ball()
	if ball == null or not ball.has_method("is_possessed_by") or not ball.has_method("apply_kick_profile"):
		return false
	if not bool(ball.call("is_possessed_by", self)):
		return false
	var pass_direction := direction if direction.length_squared() > 0.001 else facing_direction
	if pass_direction.length_squared() < 0.001:
		return false
	var charge_multiplier := clampf(power_scale, 0.25, 1.75)
	var power := minf(1.0, pass_power * charge_multiplier)
	var lift := 0.0
	var spin := 0.08
	match pass_type:
		&"ground":
			pass
		&"driven":
			power = minf(1.0, pass_power * 1.35 * charge_multiplier)
			lift = 0.02
		&"lofted":
			power = pass_power * 0.92 * charge_multiplier
			lift = 1.05
		&"through":
			power = pass_power * 1.12 * charge_multiplier
			lift = 0.08
		&"lofted_through":
			power = pass_power * charge_multiplier
			lift = 0.9
		&"cross":
			power = pass_power * 1.18 * charge_multiplier
			lift = 1.25
			spin = 0.42
		_:
			return false
	return bool(ball.call("apply_kick_profile", pass_direction.normalized(), power, lift, Vector3.UP, spin))

func try_pass_to_best_teammate(charge_ratio: float = 0.0) -> bool:
	var target := _find_best_teammate(false)
	if target == null:
		return false
	var charged_power := lerpf(0.7, 1.45, clampf(charge_ratio, 0.0, 1.0))
	return try_pass_ball(target.global_position - global_position, &"ground", charged_power)

func try_manual_pass(direction: Vector3, pass_type: StringName = &"ground", charge_ratio: float = 0.0) -> bool:
	var charged_power := lerpf(0.7, 1.45, clampf(charge_ratio, 0.0, 1.0))
	return try_pass_ball(direction, pass_type, charged_power)

func try_one_two_pass() -> bool:
	var ball := _get_ball()
	if ball == null or not ball.has_method("is_possessed_by") or not bool(ball.call("is_possessed_by", self)):
		return false
	var receiver := _find_best_teammate(false)
	if receiver == null or not receiver.has_method("receive_one_two_link"):
		return false
	if not try_pass_ball(receiver.global_position - global_position, &"ground"):
		return false
	receiver.call("receive_one_two_link", self, one_two_link_duration)
	return true

func receive_one_two_link(return_target: Node3D, duration: float = 1.0) -> void:
	one_two_return_target = return_target
	one_two_time_remaining = maxf(0.0, duration)
	one_two_run_active = one_two_time_remaining > 0.0

func try_one_two_return_pass() -> bool:
	if one_two_time_remaining <= 0.0 or one_two_return_target == null or not is_instance_valid(one_two_return_target):
		return false
	var target := one_two_return_target
	if not try_pass_ball(target.global_position - global_position, &"ground"):
		return false
	one_two_return_target = null
	one_two_time_remaining = 0.0
	one_two_run_active = false
	return true

func process_one_two_run_ai(delta: float) -> bool:
	if not one_two_run_active or can_control or one_two_time_remaining <= 0.0:
		return false
	var run_direction := facing_direction.normalized()
	velocity.x = move_toward(velocity.x, run_direction.x * one_two_run_speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, run_direction.z * one_two_run_speed, acceleration * delta)
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0
	move_and_slide()
	return true
func try_skill_move(skill_name: StringName, direction: Vector3 = Vector3.ZERO) -> bool:
	var supported_skills: Array[StringName] = [&"body_feint", &"stepover", &"roulette", &"double_touch", &"elastico", &"marseille_turn", &"chop_turn", &"drag_back", &"flip_flap", &"rainbow_flick"]
	var ball := _get_ball()
	if skill_move_cooldown_remaining > 0.0 or not supported_skills.has(skill_name):
		return false
	if ball == null or not ball.has_method("is_possessed_by") or not bool(ball.call("is_possessed_by", self)):
		return false
	var forward := facing_direction.normalized()
	var lateral := Vector3(-forward.z, 0.0, forward.x)
	var move_direction := direction
	if move_direction.length_squared() < 0.001:
		match skill_name:
			&"body_feint", &"stepover":
				move_direction = lateral + forward * (0.35 if skill_name == &"stepover" else 0.0)
			&"double_touch", &"elastico", &"flip_flap":
				move_direction = lateral * 1.4 + forward * 0.65
			&"roulette", &"marseille_turn", &"rainbow_flick":
				move_direction = -forward + lateral * 0.35
			&"chop_turn":
				move_direction = lateral - forward * 0.7
			&"drag_back":
				move_direction = -forward
	move_direction.y = 0.0
	if move_direction.length_squared() < 0.001:
		return false
	move_direction = move_direction.normalized()
	velocity.x += move_direction.x * skill_move_impulse
	velocity.z += move_direction.z * skill_move_impulse
	if skill_name in [&"roulette", &"marseille_turn", &"chop_turn"]:
		facing_direction = -facing_direction
		rotation.y = atan2(-facing_direction.x, -facing_direction.z)
	skill_move_cooldown_remaining = skill_move_cooldown
	skill_move_requested.emit(skill_name)
	return true
func try_through_pass(lofted: bool = false) -> bool:
	var target := _find_best_teammate(true)
	if target == null:
		return false
	var target_velocity := Vector3.ZERO
	var velocity_value = target.get("velocity")
	if velocity_value is Vector3:
		target_velocity = velocity_value as Vector3
	var lead := target.global_position + target_velocity * 0.45 + facing_direction * through_pass_lead
	return try_pass_ball(lead - global_position, &"lofted_through" if lofted else &"through")

func try_cross_ball() -> bool:
	var target := _find_best_teammate(true)
	var cross_direction := facing_direction
	if target != null:
		cross_direction = target.global_position + Vector3.UP * 2.0 - global_position
	else:
		cross_direction += Vector3.UP * 0.22
	return try_pass_ball(cross_direction, &"cross")

func _find_best_teammate(allow_lead: bool) -> Node3D:
	var best_target: Node3D
	var best_score := INF
	for candidate in get_tree().get_nodes_in_group(teammate_group):
		if not candidate is Node3D or candidate == self:
			continue
		var target := candidate as Node3D
		var offset := target.global_position - global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance < 2.0 or distance > pass_assist_range:
			continue
		var alignment := facing_direction.dot(offset.normalized())
		if alignment < (0.0 if allow_lead else -0.15):
			continue
		var score := distance + (1.0 - alignment) * 8.0
		if score < best_score:
			best_score = score
			best_target = target
	return best_target

func call_second_defender() -> bool:
	var ball := _get_ball()
	if ball == null:
		return false
	var opponent: Node3D
	var owner_value = ball.get("possession_owner")
	if owner_value is Node3D:
		opponent = owner_value as Node3D
	if opponent == null or opponent.is_in_group(team_group):
		return false
	var best_defender: Node3D
	var best_score := INF
	for candidate in get_tree().get_nodes_in_group(teammate_group):
		if not candidate is Node3D or candidate == self:
			continue
		var teammate := candidate as Node3D
		if teammate.is_in_group(team_group) and teammate.has_method("receive_second_defender_call"):
			var distance := teammate.global_position.distance_to(opponent.global_position)
			if distance <= second_defender_range and distance < best_score:
				best_score = distance
				best_defender = teammate
	if best_defender == null:
		return false
	best_defender.call("receive_second_defender_call", opponent)
	second_defender_requested = true
	second_defender_target = opponent
	return true

func receive_second_defender_call(target: Node3D) -> void:
	second_defender_target = target
	second_defender_requested = target != null and is_instance_valid(target)
	defensive_ai_enabled = second_defender_requested

func process_second_defender_ai(delta: float) -> bool:
	if not second_defender_requested:
		return false
	if second_defender_target == null or not is_instance_valid(second_defender_target) or second_defender_target.is_queued_for_deletion():
		clear_second_defender_call()
		return false
	var target_position := second_defender_target.global_position
	var target_velocity := Vector3.ZERO
	var target_velocity_value = second_defender_target.get("velocity")
	if target_velocity_value is Vector3:
		target_velocity = target_velocity_value as Vector3
	target_position += target_velocity * defensive_intercept_lead
	var to_target := target_position - global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance > defensive_pressure_distance:
		var direction := to_target.normalized()
		velocity.x = move_toward(velocity.x, direction.x * defensive_support_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * defensive_support_speed, acceleration * delta)
		facing_direction = direction
		rotation.y = atan2(-direction.x, -direction.z)
	else:
		velocity.x = move_toward(velocity.x, 0.0, braking * delta)
		velocity.z = move_toward(velocity.z, 0.0, braking * delta)
		var face := second_defender_target.global_position - global_position
		face.y = 0.0
		if face.length_squared() > 0.001:
			facing_direction = face.normalized()
			rotation.y = atan2(-facing_direction.x, -facing_direction.z)
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0
	move_and_slide()
	return true

func clear_second_defender_call() -> void:
	second_defender_target = null
	second_defender_requested = false
	defensive_ai_enabled = false
	velocity.x = 0.0
	velocity.z = 0.0

func try_shoot_ball(target_position: Vector3, shot_type: StringName = &"power", power_scale: float = 1.0) -> bool:
	var ball := _get_ball()
	if ball == null or not ball.has_method("is_possessed_by") or not bool(ball.call("is_possessed_by", self)):
		return false
	var direction: Vector3 = target_position - ball.global_position
	if direction.length_squared() < 0.001:
		return false
	var power := shot_power * clampf(power_scale, 0.25, 1.5)
	var lift := 0.25
	var spin_axis := Vector3.UP
	var spin_strength := 0.12
	match shot_type:
		&"finesse":
			power = finesse_power * clampf(power_scale, 0.25, 1.5)
			lift = 0.42
			spin_axis = Vector3.UP + Vector3(0.0, 0.0, 1.0)
			spin_strength = 0.75
		&"chip":
			power = shot_power * 0.72 * clampf(power_scale, 0.25, 1.5)
			lift = chip_lift
			spin_strength = 0.08
		&"power":
			pass
		_:
			return false
	return bool(ball.call("apply_kick_profile", direction.normalized(), power, lift, spin_axis, spin_strength))

func try_volley_shot(target_position: Vector3) -> bool:
	return _try_aerial_strike(target_position, &"volley", 0.9, 0.28, 0.22)

func try_header_shot(target_position: Vector3) -> bool:
	return _try_aerial_strike(target_position, &"header", 1.15, 0.18, 0.04)

func _try_aerial_strike(target_position: Vector3, action_name: StringName, minimum_height: float, lift: float, spin: float) -> bool:
	var ball := _get_ball()
	if ball == null or not ball.has_method("apply_kick_profile"):
		return false
	if ball.global_position.y < global_position.y + minimum_height:
		return false
	if global_position.distance_to(ball.global_position) > kick_range * 1.5:
		return false
	var owner_value = ball.get("possession_owner")
	if owner_value is Node3D and owner_value != self:
		return false
	var direction: Vector3 = target_position - ball.global_position
	if direction.length_squared() < 0.001:
		return false
	var success := bool(ball.call("apply_kick_profile", direction.normalized(), shot_power * (0.9 if action_name == &"volley" else 0.72), lift, Vector3.UP, spin))
	if success:
		aerial_action_requested.emit(action_name)
	return success
func try_kick_ball() -> bool:
	var ball := _get_ball()
	if ball == null or not ball.has_method("apply_kick"):
		return false
	var offset: Vector3 = ball.global_position - global_position
	if offset.length() > kick_range:
		return false
	var direction := facing_direction if offset.length_squared() < 0.001 else Vector3(offset.x, 0.0, offset.z).normalized()
	return bool(ball.call("apply_kick", direction, kick_power, Vector3.UP))
