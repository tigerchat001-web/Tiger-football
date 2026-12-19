extends SceneTree

const EXTENSION_PATH := "res://addons/webrtc_native/webrtc_native.gdextension"
const NATIVE_PEER_CLASS := "WebRTCLibPeerConnection"

func _initialize() -> void:
	# The base WebRTCPeerConnection class is abstract. Instantiating it directly
	# bypasses WebRTCPeerConnection.create() and does not prove the native
	# implementation is registered. Test the concrete class registered by the
	# upstream godotengine/webrtc-native extension instead.
	if not FileAccess.file_exists(EXTENSION_PATH):
		_fail("Native WebRTC GDExtension descriptor is missing.")
		return
	if not GDExtensionManager.is_extension_loaded(EXTENSION_PATH):
		_fail("Native WebRTC GDExtension did not load: " + EXTENSION_PATH)
		return

	if not ClassDB.class_exists(NATIVE_PEER_CLASS):
		_fail("Native peer implementation class is not registered: " + NATIVE_PEER_CLASS)
		return
	if not ClassDB.class_exists("WebRTCLibDataChannel"):
		_fail("Native data channel implementation class is not registered.")
		return

	# Use Godot's public factory: it honors the default implementation registered
	# by webrtc-native. Direct .new() on WebRTCPeerConnection creates the abstract
	# base extension and triggers required-virtual-method errors (for example _close).
	var peer: WebRTCPeerConnection = WebRTCPeerConnection.create()
	if peer == null:
		_fail("WebRTCPeerConnection.create() returned null; native default implementation is not registered.")
		return
	if peer.get_class() != NATIVE_PEER_CLASS:
		_fail("WebRTC factory returned %s instead of %s." % [peer.get_class(), NATIVE_PEER_CLASS])
		return

	var init_error: int = peer.initialize({
		"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}]
	})
	if init_error != OK:
		peer.close()
		_fail("Native WebRTC initialize() failed with error %d." % init_error)
		return

	peer.poll()
	peer.close()
	print("TIGER FOOTBALL WEBRTC NATIVE EXTENSION: CONCRETE IMPLEMENTATION LOADED AND INITIALIZED")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
