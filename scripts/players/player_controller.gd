extends CharacterBody3D
class_name TigerPlayerController

## Responsive on-foot controller. Assign authored player visuals as a child scene.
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
@export var controlled_ball: RigidBody3D
@export var camera_reference: Camera3D

var facing_direction: Vector3 = Vector3.FORWARD
var can_control: bool = true
var tackle_cooldown_remaining: float = 0.0

func _physics_process(delta: float) -> void:
	tackle_cooldown_remaining = maxf(0.0, tackle_cooldown_remaining - delta)
	if not can_control:
		velocity = velocity.move_toward(Vector3.ZERO, braking * delta)
		move_and_slide()
		_update_owned_ball_offset(false)
		return

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_direction := _get_camera_relative_direction(input_vector)
	var sprinting := Input.is_action_pressed("sprint")
	var target_speed := move_speed * (sprint_multiplier if sprinting else 1.0)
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
		rotation.y = atan2(-facing_direction.x, -facing_direction.z)

	if Input.is_action_just_pressed("control_ball"):
		try_control_ball()
	if Input.is_action_just_pressed("pass_ball"):
		try_pass_to_best_teammate()
	if Input.is_action_just_pressed("tackle"):
		try_tackle_ball(false)
	if Input.is_action_just_pressed("kick"):
		try_shoot_ball(global_position + facing_direction * 18.0 + Vector3.UP * 1.0, &"power")

	move_and_slide()
	_update_owned_ball_offset(sprinting)

func _get_camera_relative_direction(input_vector: Vector2) -> Vector3:
	if input_vector.length_squared() < 0.001:
		return Vector3.ZERO
	if camera_reference == null:
		return Vector3(input_vector.x, 0.0, input_vector.y).normalized()
	var forward := -camera_reference.global_basis.z
	var right := camera_reference.global_basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	return (right * input_vector.x + forward * -input_vector.y).normalized()

func _get_ball() -> Node:
	if controlled_ball == null or not is_instance_valid(controlled_ball):
		return null
	return controlled_ball

func _update_owned_ball_offset(sprinting: bool) -> void:
	var ball := _get_ball()
	if ball == null or not ball.has_method("is_possessed_by") or not bool(ball.call("is_possessed_by", self)):
		return
	if ball.has_method("set_possession_offset"):
		var speed_ratio := clampf(Vector2(velocity.x, velocity.z).length() / (move_speed * sprint_multiplier), 0.0, 1.0)
		var forward_distance := lerpf(0.92, 1.38, speed_ratio)
		if sprinting:
			forward_distance += 0.16
		ball.call("set_possession_offset", Vector3(0.0, 0.22, -forward_distance))

func try_control_ball() -> bool:
	var ball := _get_ball()
	if ball == null or not ball.has_method("set_possession_owner"):
		return false
	if global_position.distance_to(ball.global_position) > control_range:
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
	var allowed_range := tackle_range * (1.35 if slide_tackle else 1.0)
	if offset.length() > allowed_range:
		return false
	var current_owner: Node3D = null
	var owner_value = ball.get("possession_owner")
	if owner_value is Node3D:
		current_owner = owner_value as Node3D
	if current_owner == self:
		return false
	if current_owner != null and current_owner.is_in_group(team_group):
		return false
	if not bool(ball.call("set_possession_owner", self, Vector3(0.0, 0.22, -0.92))):
		return false
	tackle_cooldown_remaining = tackle_cooldown * (1.4 if slide_tackle else 1.0)
	return true

func try_pass_ball(direction: Vector3 = Vector3.ZERO) -> bool:
	var ball := _get_ball()
	if ball == null or not ball.has_method("is_possessed_by") or not ball.has_method("apply_kick"):
		return false
	if not bool(ball.call("is_possessed_by", self)):
		return false
	var pass_direction := direction
	if pass_direction.length_squared() < 0.001:
		pass_direction = facing_direction
	pass_direction.y = clampf(pass_direction.y, -0.12, 0.18)
	if pass_direction.length_squared() < 0.001:
		return false
	return bool(ball.call("apply_kick", pass_direction.normalized(), pass_power, Vector3.UP))

func try_pass_to_best_teammate() -> bool:
	var best_target: Node3D = null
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
		if alignment < -0.15:
			continue
		var score := distance + (1.0 - alignment) * 8.0
		if score < best_score:
			best_score = score
			best_target = target
	if best_target == null:
		return false
	return try_pass_ball(best_target.global_position - global_position)

func try_shoot_ball(target_position: Vector3, shot_type: StringName = &"power") -> bool:
	var ball := _get_ball()
	if ball == null or not ball.has_method("is_possessed_by"):
		return false
	if not bool(ball.call("is_possessed_by", self)):
		return false
	var shot_direction: Vector3 = target_position - ball.global_position
	if shot_direction.length_squared() < 0.001:
		return false
	if not ball.has_method("apply_kick_profile"):
		return bool(ball.call("apply_kick", shot_direction.normalized(), shot_power, Vector3.UP))
	var power := shot_power
	var lift := 0.25
	var spin_axis := Vector3.UP
	var spin_strength := 0.12
	match shot_type:
		&"finesse":
			power = finesse_power
			lift = 0.42
			spin_axis = Vector3.UP + Vector3(0.0, 0.0, 1.0)
			spin_strength = 0.75
		&"chip":
			power = shot_power * 0.72
			lift = chip_lift
			spin_strength = 0.08
		&"power":
			power = shot_power
			lift = 0.25
		_:
			return false
	return bool(ball.call("apply_kick_profile", shot_direction.normalized(), power, lift, spin_axis, spin_strength))

## Compatibility interaction for early test scenes.
func try_kick_ball() -> bool:
	var ball := _get_ball()
	if ball == null or not ball.has_method("apply_kick"):
		return false
	var offset: Vector3 = ball.global_position - global_position
	if offset.length() > kick_range:
		return false
	var kick_direction := facing_direction
	if offset.length_squared() > 0.001:
		kick_direction = Vector3(offset.x, 0.0, offset.z).normalized()
	if kick_direction.length_squared() < 0.001:
		kick_direction = Vector3.FORWARD
	return bool(ball.call("apply_kick", kick_direction, kick_power, Vector3.UP))
