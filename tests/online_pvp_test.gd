extends SceneTree

const OnlineSession = preload("res://scripts/network/online_session.gd")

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
	_test_session_guardrails()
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
