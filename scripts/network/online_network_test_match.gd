extends Node3D
class_name TigerOnlineNetworkTestMatch

## Temporary technical greybox for verifying room-based input/snapshot flow.
## Capsule/sphere/box meshes here are explicitly NOT production assets.
signal leave_requested

@onready var home_player: TigerPlayerController = $HomePlayer
@onready var away_player: TigerPlayerController = $AwayPlayer
@onready var ball: TigerBallBody = $Ball
@onready var bridge: TigerOnlineRoomMatchBridge = $RoomMatchBridge
@onready var exit_button: Button = $TestHUD/ExitButton
@onready var status_label: Label = $TestHUD/Status

func _ready() -> void:
	exit_button.pressed.connect(func() -> void: leave_requested.emit())
	status_label.text = "NETWORK TEST GREYBOX — NOT FINAL GAME ASSETS"

func setup_online_room(peer: TigerOnlineRoomPeer) -> bool:
	return bridge.bind_match(peer, home_player, away_player, ball)

func show_connection_lost() -> void:
	status_label.text = "CONNECTION LOST — return to the menu and reconnect."
