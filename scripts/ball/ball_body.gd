extends RigidBody3D
class_name TigerBallBody

## Physics behaviour for the authored football mesh.
## Assign a reviewed ball mesh and a SphereShape3D collision shape in the scene.
@export_range(0.1, 2.0, 0.05) var max_kick_power: float = 1.0
@export_range(0.0, 20.0, 0.1) var maximum_speed: float = 32.0
@export_range(0.0, 8.0, 0.1) var kick_lift: float = 0.8
@export_range(0.0, 1.0, 0.01) var kick_spin: float = 0.22

func _ready() -> void:
	continuous_cd = true
	can_sleep = false
	linear_damp = 0.18
	angular_damp = 0.12

func apply_kick(direction: Vector3, power: float, spin_axis: Vector3 = Vector3.UP) -> bool:
	if direction.length_squared() < 0.0001:
		return false
	if power <= 0.0:
		return false

	var strength := clampf(power, 0.0, max_kick_power)
	var kick_direction := direction.normalized()
	var impulse := kick_direction * (strength * 12.0)
	impulse.y += kick_lift * strength
	apply_central_impulse(impulse)

	if spin_axis.length_squared() > 0.0001:
		apply_torque_impulse(spin_axis.normalized() * strength * kick_spin)

	return true

func stop_ball() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	sleeping = false

func clamp_velocity() -> void:
	var speed := linear_velocity.length()
	if speed > maximum_speed:
		linear_velocity = linear_velocity.normalized() * maximum_speed
