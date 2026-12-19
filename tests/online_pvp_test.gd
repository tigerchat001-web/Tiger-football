extends SceneTree

const OnlineSession = preload("res://scripts/network/online_session.gd")
const PlayerController = preload("res://scripts/players/player_controller.gd")
const BallBody = preload("res://scripts/ball/ball_body.gd")
const RoomCode = preload("res://scripts/network/room_code.gd")
const RoomPeer = preload("res://scripts/network/online_room_peer.gd")
const RoomLobbyScene = preload("res://scenes/ui/online_room_lobby.tscn")
const RoomMatchBridge = preload("res://scripts/network/online_room_match_bridge.gd")
const MainScene = preload("res://scenes/main.tscn")
const OnlineTestMatchScene = preload("res://scenes/match/online_network_test_match.tscn")

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run_tests")

func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: " + message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func _run_tests() -> void:
	_test_input_sanitization()
	_test_room_codes_and_peer_configuration()
	_test_room_lobby_scene()
	_test_main_menu_room_navigation()
	_test_online_test_match_scene()
	_test_room_match_packet_validation()
	_test_session_guardrails()
	_test_network_player_input()
	if failures == 0:
		print("TIGER FOOTBALL ONLINE PvP TESTS: ALL PASSED")
		quit(0)
	else:
		push_error("TIGER FOOTBALL ONLINE PvP TESTS FAILED: %d" % failures)
		quit(1)

func _test_input_sanitization() -> void:
	_check(OnlineSession.sanitize_movement(Vector2.ZERO) == Vector2.ZERO, "zero movement remains zero")
	_check(OnlineSession.sanitize_movement(Vector2(0.4, 0.3)).is_equal_approx(Vector2(0.4, 0.3)), "valid movement remains unchanged")
	var clamped: Vector2 = OnlineSession.sanitize_movement(Vector2(3.0, 4.0))
	_check(is_equal_approx(clamped.length(), 1.0), "oversized movement is normalized to unit length")
	_check(OnlineSession.sanitize_movement(Vector2(NAN, 0.0)) == Vector2.ZERO, "non-finite movement is rejected")

func _test_room_codes_and_peer_configuration() -> void:
	_check(RoomCode.normalize("tgr-7k2p9m") == "TGR-7K2P9M", "room codes normalize case and separators")
	_check(RoomCode.normalize("7K2P9M") == "TGR-7K2P9M", "compact room codes receive canonical prefix")
	_check(RoomCode.normalize("TGR-000000").is_empty(), "ambiguous characters are rejected")
	_check(RoomCode.normalize("TGR-7K2P9").is_empty(), "short room codes are rejected")
	var room_peer := RoomPeer.new()
	root.add_child(room_peer)
	_check(room_peer.create_room() == ERR_UNCONFIGURED, "room creation refuses to run without a configured WSS endpoint")
	_check(room_peer.join_room("not-a-room") == ERR_INVALID_PARAMETER, "invalid room code is rejected before network access")
	_check(room_peer.join_room("TGR-7K2P9M") == ERR_UNCONFIGURED, "valid room code still requires a configured WSS endpoint")
	room_peer.queue_free()

func _test_room_lobby_scene() -> void:
	var lobby := RoomLobbyScene.instantiate()
	root.add_child(lobby)
	_check(lobby.get_node_or_null("RoomPeer") != null, "online room lobby owns a WebRTC room peer")
	_check(lobby.get_node_or_null("Center/Panel/Margin/VBox/CreateRoomButton") != null, "online room lobby exposes create-room action")
	_check(lobby.get_node_or_null("Center/Panel/Margin/VBox/JoinRow/JoinRoomButton") != null, "online room lobby exposes join-room action")
	lobby.queue_free()

func _test_main_menu_room_navigation() -> void:
	var main_scene := MainScene.instantiate()
	root.add_child(main_scene)
	_check(main_scene.get_node_or_null("MainMenuLayer/MainMenu/Center/Panel/Margin/MenuVBox/OnlineButton") != null, "main menu exposes online PvP navigation")
	_check(main_scene.get_node_or_null("MainMenuLayer/OnlineRoomLobby") != null, "main scene mounts online room lobby")
	var menu: Control = main_scene.get_node("MainMenuLayer/MainMenu")
	var lobby: Control = main_scene.get_node("MainMenuLayer/OnlineRoomLobby")
	_check(menu.visible and not lobby.visible, "main menu starts visible with room lobby hidden")
	main_scene.get_node("MainMenuLayer/MainMenu/Center/Panel/Margin/MenuVBox/OnlineButton").pressed.emit()
	_check(not menu.visible and lobby.visible, "online PvP button opens the room lobby")
	lobby.back_requested.emit()
	_check(menu.visible and not lobby.visible, "lobby back action returns to main menu")
	main_scene.queue_free()

func _test_online_test_match_scene() -> void:
	var match_scene := OnlineTestMatchScene.instantiate()
	root.add_child(match_scene)
	_check(match_scene.get_node_or_null("HomePlayer") is PlayerController, "online test match contains a home player controller")
	_check(match_scene.get_node_or_null("AwayPlayer") is PlayerController, "online test match contains an away player controller")
	_check(match_scene.get_node_or_null("Ball") is BallBody, "online test match contains the football physics body")
	var room_peer := RoomPeer.new()
	root.add_child(room_peer)
	_check(match_scene.setup_online_room(room_peer), "online test match binds a room peer to player and ball nodes")
	match_scene.show_connection_lost()
	_check(str(match_scene.get_node("TestHUD/Status").text).contains("CONNECTION LOST"), "online test match shows a connection-lost message")
	room_peer.queue_free()
	match_scene.queue_free()

func _test_room_match_packet_validation() -> void:
	var valid := RoomMatchBridge.decode_input_packet({"kind": "input", "sequence": 1, "movement": [3.0, 4.0], "buttons": 2})
	_check(not valid.is_empty(), "room match bridge accepts a valid input packet")
	_check(is_equal_approx(valid.movement.length(), 1.0), "room match bridge clamps remote movement to unit length")
	_check(RoomMatchBridge.decode_input_packet({"kind": "goal", "sequence": 2, "movement": [0.0, 0.0], "buttons": 0}).is_empty(), "room match bridge rejects gameplay authority messages")
	_check(RoomMatchBridge.decode_input_packet({"kind": "input", "sequence": 0, "movement": [0.0, 0.0], "buttons": 0}).is_empty(), "room match bridge rejects invalid sequence numbers")
	_check(RoomMatchBridge.decode_input_packet({"kind": "input", "sequence": 3, "movement": [NAN, 0.0], "buttons": 0}).is_empty(), "room match bridge rejects non-finite movement")
	_check(RoomMatchBridge.is_snapshot_sequence_newer(1, 0), "room match bridge accepts the first authoritative snapshot")
	_check(not RoomMatchBridge.is_snapshot_sequence_newer(1, 1), "room match bridge rejects duplicate snapshots")
	_check(not RoomMatchBridge.is_snapshot_sequence_newer(0, 0), "room match bridge rejects zero snapshot sequence")
	_check(not RoomMatchBridge.is_snapshot_sequence_newer(4, 5), "room match bridge rejects out-of-order snapshots")

func _test_network_player_input() -> void:
	var player := PlayerController.new()
	root.add_child(player)
	var buttons := (1 << 1) | (1 << 3)
	player.apply_network_input(Vector2(2.0, 0.0), buttons)
	_check(player.network_input_enabled, "remote input mode enables on first packet")
	_check(player._network_movement.is_equal_approx(Vector2.RIGHT), "remote movement is clamped to unit length")
	_check(player._is_action_pressed(&"kick"), "remote kick button is held")
	_check(player._is_action_just_pressed(&"kick"), "remote kick edge is detected")
	player._clear_network_input_edges()
	player.apply_network_input(Vector2.ZERO, 0)
	_check(not player._is_action_pressed(&"kick"), "remote kick button releases")
	_check(player._is_action_just_released(&"kick"), "remote kick release edge is detected")
	player.set_network_input_enabled(false)
	_check(not player.network_input_enabled, "remote input mode can be disabled")
	player.queue_free()

func _test_session_guardrails() -> void:
	var session := OnlineSession.new()
	root.add_child(session)
	_check(not session.is_online(), "new session starts offline")
	_check(not session.is_host(), "offline session is not a host")
	_check(session.get_peer_team(999) == &"", "unknown peer has no team assignment")
	_check(session.join_match("") == ERR_INVALID_PARAMETER, "empty host address is rejected")
	session.leave_match()
	_check(not session.is_online(), "leave keeps the session offline")
	session.queue_free()
