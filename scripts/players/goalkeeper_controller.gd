extends CharacterBody3D
class_name TigerGoalkeeperController

## Testable goalkeeper save response. Attach to a goalkeeper CharacterBody3D scene.
## The authored goalkeeper mesh, rig and animations are supplied by the scene, not generated here.
@export_range(0.5, 5.0, 0.1) var save_reach: float = 2.4
@export_range(1.0, 15.0, 0.5) var catch_speed_limit: float = 7.5
@export_range(0.1, 1.0, 0.05) var parry_restitution: float = 0.72
@export_range(0.1, 2.0, 0.05) var save_cooldown: float = 0.45
@export_range(0.0, 5.0, 0.1) var parry_push: float = 1.5
@export var possession_offset: Vector3 = Vector3(0.0, 0.3, -0.8)

var cooldown_remaining: float = 0.0

signal dive_requested(direction: Vector3, intensity: float)
signal goalkeeper_target_changed(target_position: Vector3)

## Configure these values from the goal scene. goal_forward points from the goal line
## into the field of play; goal_right is derived from its basis.
@export var goal_center: Vector3 = Vector3.ZERO
@export var goal_forward: Vector3 = Vector3(0.0, 0.0, 1.0)
@export_range(0.0, 2.0, 0.05) var goal_line_offset: float = 0.55
@export_range(1.0, 5.0, 0.1) var goal_half_width: float = 3.55
@export_range(0.0, 2.0, 0.05) var tracking_prediction_seconds: float = 0.35
@export_range(0.1, 1.5, 0.05) var tracking_response: float = 0.45
@export_range(0.2, 2.0, 0.05) var dive_trigger_distance: float = 0.85
@export_range(0.5, 8.0, 0.1) var dive_speed: float = 4.2
@export_range(0.15, 0.8, 0.05) var dive_duration: float = 0.38
@export_range(0.3, 2.0, 0.05) var dive_cooldown: float = 1.0
@export_range(0.1, 1.0, 0.05) var dive_min_ball_speed: float = 2.5

var goal_right: Vector3 = Vector3.RIGHT
var dive_time_remaining: float = 0.0
var dive_cooldown_remaining: float = 0.0
var tracking_enabled: bool = true
var last_dive_direction: Vector3 = Vector3.ZERO

## Call once after the goalkeeper and goal are placed in the match scene.
## goal_forward must point outward from the goal mouth toward the pitch.
func configure_goal(center: Vector3, forward: Vector3, half_width: float = 3.55) -> void:
	goal_center = center
	goal_forward = forward
	goal_forward.y = 0.0
	if goal_forward.length_squared() < 0.001:
		goal_forward = Vector3(0.0, 0.0, 1.0)
	goal_forward = goal_forward.normalized()
	goal_right = goal_forward.cross(Vector3.UP).normalized()
	goal_half_width = maxf(1.0, half_width)
	global_position = goal_center + goal_forward * goal_line_offset
	goalkeeper_target_changed.emit(global_position)

func set_tracking_enabled(enabled: bool) -> void:
	tracking_enabled = enabled

func _get_goalkeeper_home_position() -> Vector3:
	return goal_center + goal_forward.normalized() * goal_line_offset

func _get_predicted_goal_target(ball: RigidBody3D) -> Vector3:
	var home := _get_goalkeeper_home_position()
	var ball_position := ball.global_position
	var ball_velocity := ball.linear_velocity
	var lateral := (ball_position - goal_center).dot(goal_right)
	var predicted_lateral := lateral
	var toward_goal_speed := -ball_velocity.dot(goal_forward)
	if toward_goal_speed > 0.1:
		var distance_to_line := (ball_position - goal_center).dot(goal_forward)
		var time_to_line := clampf(distance_to_line / toward_goal_speed, 0.0, tracking_prediction_seconds)
		predicted_lateral += ball_velocity.dot(goal_right) * time_to_line
	var bounded_lateral := clampf(predicted_lateral, -goal_half_width + 0.45, goal_half_width - 0.45)
	return home + goal_right * bounded_lateral

func _process_goalkeeper_positioning(delta: float, ball: RigidBody3D) -> void:
	if not tracking_enabled or dive_time_remaining > 0.0:
		return
	var target := _get_predicted_goal_target(ball)
	var weight := 1.0 - exp(-delta / maxf(0.05, tracking_response))
	var next_position := global_position.lerp(target, weight)
	next_position.y = global_position.y
	global_position = next_position
	var facing := ball.global_position - global_position
	facing.y = 0.0
	if facing.length_squared() > 0.001:
		look_at(global_position + facing.normalized(), Vector3.UP)
	goalkeeper_target_changed.emit(target)
	_try_start_dive(ball, target)

func _try_start_dive(ball: RigidBody3D, target: Vector3) -> bool:
	if dive_cooldown_remaining > 0.0 or cooldown_remaining > 0.0:
		return false
	if ball.linear_velocity.length() < dive_min_ball_speed:
		return false
	var lateral_error := (target - global_position).dot(goal_right)
	if absf(lateral_error) < dive_trigger_distance:
		return false
	var toward_goal := -ball.linear_velocity.dot(goal_forward)
	if toward_goal <= 0.1:
		return false
	last_dive_direction = goal_right * signf(lateral_error)
	dive_time_remaining = dive_duration
	dive_cooldown_remaining = dive_cooldown
	dive_requested.emit(last_dive_direction, clampf(absf(lateral_error) / dive_trigger_distance, 0.5, 1.0))
	return true

func _physics_process(delta: float) -> void:
	cooldown_remaining = maxf(0.0, cooldown_remaining - delta)
	dive_cooldown_remaining = maxf(0.0, dive_cooldown_remaining - delta)
	if dive_time_remaining > 0.0:
		var step := minf(delta, dive_time_remaining)
		var destination := global_position + last_dive_direction * dive_speed * step
		var home := _get_goalkeeper_home_position()
		var lateral := clampf((destination - home).dot(goal_right), -goal_half_width + 0.4, goal_half_width - 0.4)
		destination = home + goal_right * lateral
		destination.y = global_position.y
		global_position = destination
		dive_time_remaining = maxf(0.0, dive_time_remaining - delta)
		return
	var ball_node := get_tree().get_first_node_in_group("tiger_ball")
	if ball_node is RigidBody3D:
		_process_goalkeeper_positioning(delta, ball_node as RigidBody3D)

func _physics_process(delta: float) -> void:
	cooldown_remaining = maxf(0.0, cooldown_remaining - delta)

## Returns &"caught", &"parried", or &"missed".
func try_save_ball(ball: RigidBody3D) -> StringName:
	if cooldown_remaining > 0.0 or ball == null or not is_instance_valid(ball):
		return &"missed"
	if global_position.distance_to(ball.global_position) > save_reach:
		return &"missed"

	var velocity: Vector3 = ball.linear_velocity
	var toward_keeper := global_position - ball.global_position
	if toward_keeper.length_squared() < 0.0001 or velocity.dot(toward_keeper.normalized()) <= 0.0:
		return &"missed"

	cooldown_remaining = save_cooldown
	if velocity.length() <= catch_speed_limit and ball.has_method("set_possession_owner"):
		if ball.has_method("stop_ball"):
			ball.call("stop_ball")
		if bool(ball.call("set_possession_owner", self, possession_offset)):
			return &"caught"

	if ball.has_method("release_possession"):
		ball.call("release_possession")
	var outward_normal := (ball.global_position - global_position).normalized()
	var reflected := velocity - 2.0 * velocity.dot(outward_normal) * outward_normal
	if reflected.length_squared() < 0.0001:
		reflected = outward_normal
	ball.linear_velocity = reflected.normalized() * velocity.length() * parry_restitution + outward_normal * parry_push
	ball.sleeping = false
	return &"parried"
