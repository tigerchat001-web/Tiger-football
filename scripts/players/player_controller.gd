extends CharacterBody3D
class_name TigerPlayerController

## Responsive on-foot controller. Assign authored player visuals as a child scene.
## Input actions are configured in project.godot; no placeholder player mesh is created.
@export_range(1.0, 12.0, 0.1) var move_speed: float = 5.2
@export_range(1.0, 2.5, 0.05) var sprint_multiplier: float = 1.45
@export_range(1.0, 30.0, 0.5) var acceleration: float = 18.0
@export_range(1.0, 30.0, 0.5) var braking: float = 22.0
@export_range(0.5, 4.0, 0.1) var kick_range: float = 2.0
@export_range(0.5, 3.0, 0.1) var control_range: float = 1.65
@export_range(0.1, 1.0, 0.05) var kick_power: float = 0.65
@export_range(0.1, 1.0, 0.05) var pass_power: float = 0.42
@export_range(0.1, 1.0, 0.05) var shot_power: float = 0.95
@export var controlled_ball: RigidBody3D
@export var camera_reference: Camera3D

var facing_direction: Vector3 = Vector3.FORWARD
var can_control: bool = true

func _physics_process(delta: float) -> void:
	if not can_control:
		velocity = velocity.move_toward(Vector3.ZERO, braking * delta)
		move_and_slide()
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
		try_pass_ball()
	if Input.is_action_just_pressed("kick"):
		try_shoot_ball(global_position + facing_direction * 18.0 + Vector3.UP * 1.0)

	move_and_slide()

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

func try_control_ball() -> bool:
	var ball := _get_ball()
	if ball == null or not ball.has_method("set_possession_owner"):
		return false
	if global_position.distance_to(ball.global_position) > control_range:
		return false
	return bool(ball.call("set_possession_owner", self, Vector3(0.0, 0.25, -1.05)))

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

func try_shoot_ball(target_position: Vector3) -> bool:
	var ball := _get_ball()
	if ball == null or not ball.has_method("is_possessed_by") or not ball.has_method("apply_kick"):
		return false
	if not bool(ball.call("is_possessed_by", self)):
		return false
	var shot_direction: Vector3 = target_position - ball.global_position
	if shot_direction.length_squared() < 0.001:
		return false
	return bool(ball.call("apply_kick", shot_direction.normalized(), shot_power, Vector3.UP))

## Legacy direct kick interaction retained for compatibility with early test scenes.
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
