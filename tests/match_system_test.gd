extends SceneTree

const MatchState = preload("res://scripts/match/match_state.gd")
const MatchFlow = preload("res://scripts/match/match_flow.gd")

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run_tests")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
	else:
		print("PASS: " + message)

func _run_tests() -> void:
	var state = MatchState.new()
	state.match_minutes_per_half = 1.0
	root.add_child(state)

	var flow = MatchFlow.new()
	flow.match_state = state
	root.add_child(flow)

	flow.kickoff()
	_check(state.is_running and state.period == 1, "kickoff starts first half")
	_check(state.home_score == 0 and state.away_score == 0, "kickoff resets score")

	state.register_goal(&"home")
	state.register_goal(&"away")
	_check(state.home_score == 1 and state.away_score == 1, "both teams can score")

	flow.pause_match()
	state.register_goal(&"home")
	_check(state.home_score == 1, "goals are ignored while paused")
	flow.resume_match()
	_check(not state.is_paused, "manual pause can be resumed")

	state._process(60.0)
	_check(state.is_at_half_time(), "first half stops at halftime")
	_check(state.period == 1, "halftime does not silently advance period")
	flow.resume_match()
	_check(state.is_at_half_time(), "generic resume cannot bypass halftime")
	state.register_goal(&"away")
	_check(state.away_score == 1, "goals are ignored during halftime")

	flow.resume_after_half_time()
	_check(state.period == 2 and not state.is_paused, "explicit action starts second half")
	_check(state.get_clock_text() == "00:00", "second-half clock resets display")
	state._process(60.0)
	_check(state.is_finished and not state.is_running, "full time ends match")
	_check(state.home_score == 1 and state.away_score == 1, "final score is preserved")

	state.queue_free()
	flow.queue_free()
	if failures == 0:
		print("MATCH SYSTEM TESTS: ALL PASSED")
		quit(0)
	else:
		push_error("MATCH SYSTEM TESTS FAILED: %d" % failures)
		quit(1)
