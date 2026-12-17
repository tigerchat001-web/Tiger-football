extends SceneTree

const EXTENSION_PATH := "res://addons/webrtc_native/webrtc_native.gdextension"

func _initialize() -> void:
	# ClassDB exposes Godot's abstract WebRTC fallback even when the native
	# extension is absent, so class_exists()/instantiate()/close() alone are
	# not a valid native-extension smoke test.
	if not FileAccess.file_exists(EXTENSION_PATH):
		_fail("Native WebRTC GDExtension descriptor is missing.")
		return
	if not GDExtensionManager.is_extension_loaded(EXTENSION_PATH):
		_fail("Native WebRTC GDExtension did not load: " + EXTENSION_PATH)
		return

	if not ClassDB.class_exists("WebRTCPeerConnection"):
		_fail("WebRTCPeerConnection class is not registered.")
		return
	if not ClassDB.class_exists("WebRTCDataChannel"):
		_fail("WebRTCDataChannel class is not registered.")
		return

	var peer = ClassDB.instantiate("WebRTCPeerConnection")
	if peer == null:
		_fail("Could not instantiate WebRTCPeerConnection.")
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
	print("TIGER FOOTBALL WEBRTC NATIVE EXTENSION: LOADED AND INITIALIZED")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
