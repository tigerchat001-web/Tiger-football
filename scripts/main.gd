extends Node3D

## TIGER FOOTBALL runtime entry point.
## Production pitch, player, ball, and stadium visuals must be authored assets
## imported as PackedScenes. Do not generate final 3D models from primitives.

@export var stadium_scene: PackedScene
@export var match_ball_scene: PackedScene

@onready var main_menu: Control = $MainMenuLayer/MainMenu
@onready var online_lobby: TigerOnlineRoomLobby = $MainMenuLayer/OnlineRoomLobby
@onready var online_button: Button = $MainMenuLayer/MainMenu/Center/Panel/Margin/MenuVBox/OnlineButton
@onready var exit_button: Button = $MainMenuLayer/MainMenu/Center/Panel/Margin/MenuVBox/ExitButton
@onready var menu_status: Label = $MainMenuLayer/MainMenu/Center/Panel/Margin/MenuVBox/MenuStatus

const ONLINE_TEST_MATCH_SCENE := preload("res://scenes/match/online_network_test_match.tscn")
var active_online_match: TigerOnlineNetworkTestMatch

func _ready() -> void:
	_setup_environment()
	_setup_camera()
	_load_authored_scenes()
	_setup_navigation()

func _setup_navigation() -> void:
	online_button.pressed.connect(_on_online_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	online_lobby.back_requested.connect(_on_lobby_back_requested)
	online_lobby.room_peer.peer_connected.connect(_on_online_peer_connected)
	online_lobby.room_peer.peer_disconnected.connect(_on_online_peer_disconnected)
	var endpoint := str(ProjectSettings.get_setting("tiger_football/online/signaling_url", ""))
	if endpoint.is_empty():
		menu_status.text = "Room-code PvP is prepared. Configure a secure WSS signaling URL to play online."
	else:
		menu_status.text = "Create a room or join a friend using a room code."

func _on_online_pressed() -> void:
	main_menu.hide()
	online_lobby.show()

func _on_lobby_back_requested() -> void:
	online_lobby.room_peer.leave_room()
	online_lobby.hide()
	main_menu.show()

func _on_online_peer_connected() -> void:
	if active_online_match != null and is_instance_valid(active_online_match):
		return
	active_online_match = ONLINE_TEST_MATCH_SCENE.instantiate()
	add_child(active_online_match)
	active_online_match.leave_requested.connect(_on_online_test_match_leave)
	if not active_online_match.setup_online_room(online_lobby.room_peer):
		online_lobby.status_label.text = "WebRTC is connected, but the test match could not bind its player and ball nodes."
		active_online_match.queue_free()
		active_online_match = null
		return
	main_menu.hide()
	online_lobby.hide()

func _on_online_peer_disconnected() -> void:
	if active_online_match != null and is_instance_valid(active_online_match):
		active_online_match.show_connection_lost()

func _on_online_test_match_leave() -> void:
	if online_lobby.room_peer != null:
		online_lobby.room_peer.leave_room()
	if active_online_match != null and is_instance_valid(active_online_match):
		active_online_match.queue_free()
	active_online_match = null
	online_lobby.hide()
	main_menu.show()

func _on_exit_pressed() -> void:
	get_tree().quit()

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
