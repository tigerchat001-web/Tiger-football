extends Node3D

const PITCH_LENGTH := 100.0
const PITCH_WIDTH := 64.0
const BALL_RADIUS := 0.22

func _ready() -> void:
	_build_environment()
	_build_pitch()
	_build_ball()
	_build_camera()

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.035, 0.12, 0.075)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.72)
	environment.ambient_light_energy = 0.65
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -25.0, 0.0)
	sun.light_energy = 1.15
	add_child(sun)

func _build_pitch() -> void:
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.08, 0.34, 0.13)
	grass.roughness = 0.95

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(PITCH_WIDTH, PITCH_LENGTH)
	ground.mesh = plane
	ground.material_override = grass
	ground.position.y = -0.08
	add_child(ground)

	var line_material := StandardMaterial3D.new()
	line_material.albedo_color = Color(0.92, 0.95, 0.88)
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_line(Vector3(0, 0.015, 0), Vector3(PITCH_WIDTH, 0.015, 0), line_material)
	_add_line(Vector3(-PITCH_WIDTH / 2, 0.015, -PITCH_LENGTH / 2), Vector3(PITCH_WIDTH / 2, 0.015, -PITCH_LENGTH / 2), line_material)
	_add_line(Vector3(-PITCH_WIDTH / 2, 0.015, PITCH_LENGTH / 2), Vector3(PITCH_WIDTH / 2, 0.015, PITCH_LENGTH / 2), line_material)
	_add_line(Vector3(-PITCH_WIDTH / 2, 0.015, -PITCH_LENGTH / 2), Vector3(-PITCH_WIDTH / 2, 0.015, PITCH_LENGTH / 2), line_material)
	_add_line(Vector3(PITCH_WIDTH / 2, 0.015, -PITCH_LENGTH / 2), Vector3(PITCH_WIDTH / 2, 0.015, PITCH_LENGTH / 2), line_material)
	_add_line(Vector3(-PITCH_WIDTH / 2, 0.015, 0), Vector3(PITCH_WIDTH / 2, 0.015, 0), line_material)
	_add_circle(Vector3(0, 0.02, 0), 9.15, line_material)

func _add_line(a: Vector3, b: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
	mesh.surface_add_vertex(a)
	mesh.surface_add_vertex(b)
	mesh.surface_end()
	mesh_instance.mesh = mesh
	add_child(mesh_instance)

func _add_circle(center: Vector3, radius: float, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material)
	for i in range(65):
		var angle := TAU * float(i) / 64.0
		mesh.surface_add_vertex(center + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius))
	mesh.surface_end()
	mesh_instance.mesh = mesh
	add_child(mesh_instance)

func _build_ball() -> void:
	var body := RigidBody3D.new()
	body.name = "Football"
	body.position = Vector3(0, BALL_RADIUS + 0.1, 0)
	body.mass = 0.43
	body.linear_damp = 0.12
	body.angular_damp = 0.08
	var sphere := SphereMesh.new()
	sphere.radius = BALL_RADIUS
	sphere.height = BALL_RADIUS * 2.0
	var visual := MeshInstance3D.new()
	visual.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.95, 0.95, 0.9)
	material.roughness = 0.55
	visual.material_override = material
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = BALL_RADIUS
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _build_camera() -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(0, 62, 78)
	camera.rotation_degrees = Vector3(-38, 0, 0)
	camera.current = true
	add_child(camera)
