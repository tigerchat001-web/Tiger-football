extends Control
class_name TigerOnlineRoomLobby

signal back_requested

## Reusable room-code lobby. Assign a deployed WSS endpoint before enabling
## internet matchmaking; this scene does not fabricate local/offline rooms.

@export var signaling_endpoint := ""

@onready var room_peer: TigerOnlineRoomPeer = $RoomPeer
@onready var room_code_input: LineEdit = $Center/Panel/Margin/VBox/JoinRow/RoomCodeInput
@onready var room_code_label: Label = $Center/Panel/Margin/VBox/RoomCodeValue
@onready var status_label: Label = $Center/Panel/Margin/VBox/StatusLabel
@onready var create_button: Button = $Center/Panel/Margin/VBox/CreateRoomButton
@onready var join_button: Button = $Center/Panel/Margin/VBox/JoinRow/JoinRoomButton
@onready var leave_button: Button = $Center/Panel/Margin/VBox/LeaveRoomButton
@onready var copy_button: Button = $Center/Panel/Margin/VBox/CopyRoomCodeButton
@onready var back_button: Button = $Center/Panel/Margin/VBox/BackButton

func _ready() -> void:
	if signaling_endpoint.strip_edges().is_empty():
		signaling_endpoint = str(ProjectSettings.get_setting("tiger_football/online/signaling_url", ""))
	room_peer.signaling_url = signaling_endpoint.strip_edges()
	create_button.pressed.connect(_on_create_pressed)
	join_button.pressed.connect(_on_join_pressed)
	leave_button.pressed.connect(_on_leave_pressed)
	copy_button.pressed.connect(_on_copy_pressed)
	back_button.pressed.connect(_on_back_pressed)
	room_peer.status_changed.connect(_on_status_changed)
	room_peer.room_created.connect(_on_room_ready)
	room_peer.room_joined.connect(_on_room_ready)
	room_peer.peer_connected.connect(_on_peer_connected)
	if room_peer.signaling_url.is_empty():
		status_label.text = "Online rooms are not configured yet. A secure WSS endpoint is required."
	leave_button.disabled = true
	copy_button.disabled = true

func _on_create_pressed() -> void:
	var result := room_peer.create_room()
	if result == OK:
		status_label.text = "Connecting securely to the room service…"

func _on_join_pressed() -> void:
	var result := room_peer.join_room(room_code_input.text)
	if result == OK:
		status_label.text = "Joining room…"

func _on_leave_pressed() -> void:
	room_peer.leave_room()
	room_code_label.text = "No room"
	leave_button.disabled = true
	copy_button.disabled = true

func _on_copy_pressed() -> void:
	var code := room_peer.get_room_code()
	if not code.is_empty():
		DisplayServer.clipboard_set(code)
		status_label.text = "Room code copied: " + code

func _on_status_changed(status: StringName, detail: String) -> void:
	status_label.text = detail
	if status == &"room_ready" or status == &"room_joined":
		leave_button.disabled = false
		copy_button.disabled = room_peer.get_room_code().is_empty()
	elif status == &"offline" or status == &"error":
		if status == &"offline":
			leave_button.disabled = true

func _on_room_ready(code: String) -> void:
	room_code_label.text = code
	room_code_input.text = code
	copy_button.disabled = false
	leave_button.disabled = false

func _on_peer_connected() -> void:
	status_label.text = "Opponent connected. Direct WebRTC link is ready."

func _on_back_pressed() -> void:
	back_requested.emit()
