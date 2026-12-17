extends SceneTree

func _initialize() -> void:
	var required_classes := ["WebRTCPeerConnection", "WebRTCDataChannel"]
	for class_name in required_classes:
		if not ClassDB.class_exists(class_name):
			push_error("Required WebRTC native class is not registered: " + class_name)
			quit(1)
			return

	var peer = ClassDB.instantiate("WebRTCPeerConnection")
	if peer == null:
		push_error("Could not instantiate WebRTCPeerConnection.")
		quit(1)
		return

	peer.close()
	print("TIGER FOOTBALL WEBRTC EXTENSION SMOKE TEST: PASSED")
	quit(0)
