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
