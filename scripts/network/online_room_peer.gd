extends Node
class_name TigerOnlineRoomPeer

## Room-code rendezvous + direct WebRTC data channel.
## The WSS endpoint only forwards signaling; gameplay packets use WebRTC.
## A compatible signaling service must implement docs/ONLINE_PVP.md.

signal status_changed(status: StringName, detail: String)
signal room_created(room_code: String)
signal room_joined(room_code: String)
signal peer_connected
signal peer_disconnected
signal gameplay_packet_received(packet: Dictionary)

const MAX_SIGNAL_PACKET_BYTES := 16 * 1024
const MAX_GAMEPLAY_PACKET_BYTES := 8 * 1024
const ROOM_CODE_SCRIPT := preload("res://scripts/network/room_code.gd")

@export var signaling_url := ""
@export var ice_servers: Array[Dictionary] = [
	{"urls": ["stun:stun.l.google.com:19302"]}
]
@export_range(5, 120, 1) var room_ttl_seconds := 60

var _socket := WebSocketPeer.new()
var _rtc: WebRTCPeerConnection

func _init() -> void:
	_rtc = _create_native_peer_connection()
var _channel: WebRTCDataChannel
var _room_code := ""
var _room_token := ""
var _role := ""
var _socket_opened := false
var _rtc_initialized := false
var _offer_started := false

func _process(_delta: float) -> void:
	if _socket.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		_socket.poll()
		if _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
			_socket_opened = true
			if not _pending_message_sent and not _pending_first_message.is_empty():
				_send_signal(_pending_first_message)
				_pending_message_sent = true
			while _socket.get_available_packet_count() > 0:
				_handle_signaling_packet(_socket.get_packet())
		elif _socket.get_ready_state() == WebSocketPeer.STATE_CLOSING:
			pass
	if _rtc_initialized:
		_rtc.poll()
	if _channel != null and _channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
		while _channel.get_available_packet_count() > 0:
			var bytes := _channel.get_packet()
			if bytes.size() > MAX_GAMEPLAY_PACKET_BYTES:
				continue
			var parsed = JSON.parse_string(bytes.get_string_from_utf8())
			if parsed is Dictionary:
				gameplay_packet_received.emit(parsed)

func create_room() -> Error:
	if not _valid_configuration():
		return ERR_UNCONFIGURED
	_reset_connection()
	_role = "host"
	return _connect_signaling({"type": "create_room", "ttl_seconds": room_ttl_seconds})

func join_room(raw_code: String) -> Error:
	var canonical := ROOM_CODE_SCRIPT.normalize(raw_code)
	if canonical.is_empty():
		status_changed.emit(&"error", "Room code is invalid.")
		return ERR_INVALID_PARAMETER
	if not _valid_configuration():
		return ERR_UNCONFIGURED
	_reset_connection()
	_role = "guest"
	_room_code = canonical
	return _connect_signaling({"type": "join_room", "room_code": canonical})

func leave_room() -> void:
	if _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_send_signal({"type": "leave_room", "room_code": _room_code, "room_token": _room_token})
	_reset_connection()
	status_changed.emit(&"offline", "Left online room.")

func is_data_channel_open() -> bool:
	return _channel != null and _channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN

func send_gameplay_packet(packet: Dictionary) -> Error:
	if not is_data_channel_open():
		return ERR_UNAVAILABLE
	var bytes := JSON.stringify(packet).to_utf8_buffer()
	if bytes.size() > MAX_GAMEPLAY_PACKET_BYTES:
		return ERR_INVALID_PARAMETER
	return _channel.put_packet(bytes)

func get_room_code() -> String:
	return _room_code

func is_room_host() -> bool:
	return _role == "host"

static func _create_native_peer_connection() -> WebRTCPeerConnection:
	# The upstream extension registers a concrete ClassDB class and installs it
	# as the default native peer implementation. Do not instantiate the abstract
	# WebRTCPeerConnection base class with .new().
	const extension_path := "res://addons/webrtc_native/webrtc_native.gdextension"
	if not GDExtensionManager.is_extension_loaded(extension_path):
		if GDExtensionManager.load_extension(extension_path) != GDExtensionManager.LOAD_STATUS_OK:
			return null
	if not ClassDB.class_exists("WebRTCLibPeerConnection"):
		return null
	return ClassDB.instantiate("WebRTCLibPeerConnection") as WebRTCPeerConnection

func _valid_configuration() -> bool:
	if signaling_url.strip_edges().is_empty():
		status_changed.emit(&"error", "Set a WSS signaling endpoint before creating or joining rooms.")
		return false
	if not signaling_url.begins_with("wss://"):
		status_changed.emit(&"error", "Internet room signaling requires a secure wss:// endpoint.")
		return false
	return true

func _connect_signaling(first_message: Dictionary) -> Error:
	_pending_first_message = first_message
	_pending_message_sent = false
	var result := _socket.connect_to_url(signaling_url)
	if result != OK:
		status_changed.emit(&"error", "Could not start secure signaling connection (error %d)." % result)
		return result
	_socket_opened = false
	_pending_first_message = first_message
	status_changed.emit(&"signaling", "Connecting to room signaling service.")
	return OK

var _pending_first_message: Dictionary = {}
var _pending_message_sent := false

func _reset_connection() -> void:
	if _socket.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		_socket.close()
	_socket = WebSocketPeer.new()
	if _rtc != null:
		_rtc.close()
	_rtc = _create_native_peer_connection()
	_channel = null
	_rtc_initialized = false
	_offer_started = false
	_socket_opened = false
	_room_token = ""
	_pending_first_message.clear()
	_pending_message_sent = false

func _handle_signaling_packet(bytes: PackedByteArray) -> void:
	if bytes.size() > MAX_SIGNAL_PACKET_BYTES:
		status_changed.emit(&"error", "Signaling message exceeded size limit.")
		return
	var message = JSON.parse_string(bytes.get_string_from_utf8())
	if not message is Dictionary:
		status_changed.emit(&"error", "Signaling service sent invalid JSON.")
		return
	var kind := str(message.get("type", ""))
	match kind:
		"room_created":
			_room_code = ROOM_CODE_SCRIPT.normalize(str(message.get("room_code", "")))
			_room_token = str(message.get("room_token", ""))
			if _room_code.is_empty() or _room_token.is_empty():
				status_changed.emit(&"error", "Signaling service returned an invalid room response.")
				return
			room_created.emit(_room_code)
			status_changed.emit(&"room_ready", "Share the room code with one opponent.")
		"room_joined":
			_room_code = ROOM_CODE_SCRIPT.normalize(str(message.get("room_code", _room_code)))
			_room_token = str(message.get("room_token", ""))
			if _room_code.is_empty() or _room_token.is_empty():
				status_changed.emit(&"error", "Signaling service returned an invalid join response.")
				return
			room_joined.emit(_room_code)
			status_changed.emit(&"room_joined", "Joined room; negotiating direct connection.")
		"peer_joined":
			if _role == "host":
				_start_webrtc()
		"offer":
			_start_webrtc()
			var remote_result := _rtc.set_remote_description("offer", str(message.get("sdp", "")))
			if remote_result == OK:
				var answer_result: int = _rtc.create_answer()
				if answer_result != OK:
					status_changed.emit(&"error", "Could not create WebRTC answer (error %d)." % answer_result)
			else:
				status_changed.emit(&"error", "Could not apply WebRTC offer (error %d)." % remote_result)
		"answer":
			_rtc.set_remote_description("answer", str(message.get("sdp", "")))
		"ice_candidate":
			_start_webrtc()
			_rtc.add_ice_candidate(str(message.get("media", "")), int(message.get("index", 0)), str(message.get("candidate", "")))
		"peer_left", "room_expired", "room_full", "error":
			status_changed.emit(&"error", str(message.get("message", kind)))
		_:
			status_changed.emit(&"warning", "Ignored unknown signaling message: %s" % kind)

func _start_webrtc() -> void:
	if _rtc == null:
		status_changed.emit(&"error", "Native WebRTC implementation is not loaded on this platform.")
		return
	if _rtc_initialized:
		return
	var configuration := {"iceServers": ice_servers}
	var result := _rtc.initialize(configuration)
	if result != OK:
		status_changed.emit(&"error", "WebRTC initialization failed (error %d)." % result)
		return
	_rtc_initialized = true
	_rtc.session_description_created.connect(_on_session_description_created)
	_rtc.ice_candidate_created.connect(_on_ice_candidate_created)
	_rtc.connection_state_changed.connect(_on_webrtc_state_changed)
	_rtc.data_channel_received.connect(_on_data_channel_received)
	if _role == "host":
		_channel = _rtc.create_data_channel("tiger-football", {"negotiated": false, "id": 1, "ordered": true})
		if _channel == null:
			status_changed.emit(&"error", "Could not create WebRTC gameplay data channel.")
			return
		_channel.ready_state_changed.connect(_on_channel_state_changed)
		_create_offer()

func _create_offer() -> void:
	if _offer_started:
		return
	_offer_started = true
	var result := _rtc.create_offer()
	if result != OK:
		status_changed.emit(&"error", "Could not create WebRTC offer (error %d)." % result)

func _on_session_description_created(kind: String, sdp: String) -> void:
	var result := _rtc.set_local_description(kind, sdp)
	if result != OK:
		status_changed.emit(&"error", "Could not set local WebRTC description (error %d)." % result)
		return
	_send_signal({"type": kind, "room_code": _room_code, "room_token": _room_token, "sdp": sdp})

func _on_ice_candidate_created(media: String, index: int, candidate: String) -> void:
	_send_signal({"type": "ice_candidate", "room_code": _room_code, "room_token": _room_token, "media": media, "index": index, "candidate": candidate})

func _on_data_channel_received(channel: WebRTCDataChannel) -> void:
	_channel = channel
	_channel.ready_state_changed.connect(_on_channel_state_changed)

func _on_channel_state_changed() -> void:
	if is_data_channel_open():
		peer_connected.emit()
		status_changed.emit(&"connected", "Direct WebRTC gameplay channel is open.")

func _on_webrtc_state_changed(state: int) -> void:
	if state == WebRTCPeerConnection.STATE_DISCONNECTED or state == WebRTCPeerConnection.STATE_FAILED or state == WebRTCPeerConnection.STATE_CLOSED:
		peer_disconnected.emit()
		status_changed.emit(&"disconnected", "Direct WebRTC connection is no longer available.")

func _send_signal(message: Dictionary) -> void:
	if _socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	var bytes := JSON.stringify(message).to_utf8_buffer()
	if bytes.size() <= MAX_SIGNAL_PACKET_BYTES:
		_socket.send(bytes, WebSocketPeer.WRITE_MODE_TEXT)
