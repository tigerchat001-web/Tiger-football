extends Node3D

## TIGER FOOTBALL runtime entry point.
## Production pitch, player, ball, and stadium visuals must be authored assets
## imported as PackedScenes. Do not generate final 3D models from primitives here.

@export var stadium_scene: PackedScene
@export var match_ball_scene: PackedScene

func _ready() -> void:
	_setup_environment()
	_setup_camera()
	_load_authored_scenes()

func _setup_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.035, 0.12, 0.075, 1.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.72)
	environment.ambient_light_energy = 0.65
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.name = "MatchSun"
	sun.rotation_degrees = Vector3(-55.0, -25.0, 0.0)
	sun.light_energy = 1.15
	add_child(sun)

func _setup_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "MatchCamera"
	camera.position = Vector3(0.0, 62.0, 78.0)
	camera.rotation_degrees = Vector3(-38.0, 0.0, 0.0)
	camera.current = true
	add_child(camera)

func _load_authored_scenes() -> void:
	# These scenes are assigned after their authored GLB/glTF assets pass review.
	if stadium_scene != null:
		var stadium := stadium_scene.instantiate()
		stadium.name = "AuthoredStadium"
		add_child(stadium)

	if match_ball_scene != null:
		var ball := match_ball_scene.instantiate()
		ball.name = "AuthoredMatchBall"
		add_child(ball)
