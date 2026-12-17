extends RigidBody3D
class_name TigerBallBody

## Physics behaviour for the authored football mesh.
## Assign a reviewed ball mesh and a SphereShape3D collision shape in the scene.
@export_range(0.1, 2.0, 0.05) var max_kick_power: float = 1.0
@export_range(0.0, 20.0, 0.1) var maximum_speed: float = 32.0
@export_range(0.0, 8.0, 0.1) var kick_lift: float = 0.8
@export_range(0.0, 1.0, 0.01) var kick_spin: float = 0.22
@export_range(1.0, 40.0, 0.5) var possession_stiffness: float = 20.0
@export_range(1.0, 20.0, 0.5) var possession_damping: float = 8.0
@export_range(10.0, 200.0, 1.0) var possession_force_limit: float = 100.0

var possession_owner: Node3D
var possession_offset: Vector3 = Vector3(0.0, 0.25, -1.05)

func _ready() -> void:
	add_to_group("tiger_ball")
	continuous_cd = true
	can_sleep = false
	linear_damp = 0.18
	angular_damp = 0.12

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if possession_owner == null:
		return
	if not is_instance_valid(possession_owner) or possession_owner.is_queued_for_deletion():
		release_possession()
		return

	var target_position := possession_owner.global_transform * possession_offset
	var position_error := target_position - state.transform.origin
	var force := (position_error * possession_stiffness - state.linear_velocity * possession_damping) * mass
	if force.length() > possession_force_limit:
		force = force.normalized() * possession_force_limit
	state.apply_central_force(force)

func set_possession_owner(owner: Node3D, offset: Vector3 = Vector3(0.0, 0.25, -1.05)) -> bool:
	if owner == null or not is_instance_valid(owner):
		return false
	possession_owner = owner
	possession_offset = offset
	sleeping = false
	return true

func release_possession() -> void:
	possession_owner = null
	sleeping = false

func is_possessed_by(owner: Node3D) -> bool:
	return possession_owner == owner

func set_possession_offset(offset: Vector3) -> void:
	possession_offset = offset

func apply_kick(direction: Vector3, power: float, spin_axis: Vector3 = Vector3.UP) -> bool:
	return apply_kick_profile(direction, power, kick_lift, spin_axis, kick_spin)

func apply_kick_profile(direction: Vector3, power: float, lift: float, spin_axis: Vector3, spin_strength: float) -> bool:
	if direction.length_squared() < 0.0001 or power <= 0.0:
		return false

	release_possession()
	var strength := clampf(power, 0.0, max_kick_power)
	var kick_direction := direction.normalized()
	var impulse := kick_direction * (strength * 12.0)
	impulse.y += maxf(0.0, lift) * strength
	apply_central_impulse(impulse)

	if spin_axis.length_squared() > 0.0001 and spin_strength > 0.0:
		apply_torque_impulse(spin_axis.normalized() * strength * spin_strength)
	return true

func stop_ball() -> void:
	release_possession()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	sleeping = false

func clamp_velocity() -> void:
	var speed := linear_velocity.length()
	if speed > maximum_speed:
		linear_velocity = linear_velocity.normalized() * maximum_speed
