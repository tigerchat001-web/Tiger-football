extends SceneTree

const MatchState = preload("res://scripts/match/match_state.gd")
const MatchFlow = preload("res://scripts/match/match_flow.gd")
const BallBody = preload("res://scripts/ball/ball_body.gd")
const PlayerController = preload("res://scripts/players/player_controller.gd")
const PlayerSelection = preload("res://scripts/match/player_selection.gd")
const VirtualPad = preload("res://scripts/ui/virtual_pad.gd")
const MatchHUDScene = preload("res://scenes/ui/match_hud.tscn")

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
	await _test_match_lifecycle()
	await _test_ball_and_player()
	await _test_teammate_pass_and_shot_profiles()
	await _test_tackling_and_team_rules()
	await _test_pass_variants_and_second_defender()
	await _test_player_selection_and_pad_multitouch()
	await _test_match_hud_scene()
	await _test_goalkeeper_saves()
	if failures == 0:
		print("TIGER FOOTBALL FOUNDATION TESTS: ALL PASSED")
		quit(0)
	else:
		push_error("TIGER FOOTBALL FOUNDATION TESTS FAILED: %d" % failures)
		quit(1)

func _test_match_lifecycle() -> void:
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

func _test_goalkeeper_saves() -> void:
	var keeper = load("res://scripts/players/goalkeeper_controller.gd").new()
	root.add_child(keeper)
	var slow_ball = BallBody.new()
	root.add_child(slow_ball)
	slow_ball.global_position = Vector3(0.0, 0.0, -1.0)
	slow_ball.linear_velocity = Vector3(0.0, 0.0, 4.0)
	_check(keeper.try_save_ball(slow_ball) == &"caught", "goalkeeper catches a reachable slow shot")
	_check(slow_ball.is_possessed_by(keeper), "caught ball is owned by goalkeeper")
	_check(keeper.try_save_ball(slow_ball) == &"missed", "goalkeeper cooldown blocks repeated save")
	keeper.cooldown_remaining = 0.0
	slow_ball.stop_ball()
	slow_ball.global_position = Vector3(0.0, 0.0, -1.0)
	slow_ball.linear_velocity = Vector3(0.0, 0.0, 14.0)
	_check(keeper.try_save_ball(slow_ball) == &"parried", "goalkeeper parries a high-speed shot")
	_check(slow_ball.linear_velocity.z < 0.0, "parry redirects ball away from goal")
	var distant_ball = BallBody.new()
	root.add_child(distant_ball)
	distant_ball.global_position = Vector3(0.0, 0.0, -10.0)
	distant_ball.linear_velocity = Vector3(0.0, 0.0, 8.0)
	_check(keeper.try_save_ball(distant_ball) == &"missed", "goalkeeper cannot save outside reach")
	keeper.queue_free()
	slow_ball.queue_free()
	distant_ball.queue_free()

func _test_tackling_and_team_rules() -> void:
	var ball = BallBody.new()
	root.add_child(ball)
	var defender = PlayerController.new()
	var opponent = PlayerController.new()
	var teammate = PlayerController.new()
	root.add_child(defender)
	root.add_child(opponent)
	root.add_child(teammate)
	defender.controlled_ball = ball
	defender.team_group = &"team_home"
	opponent.team_group = &"team_away"
	teammate.team_group = &"team_home"
	defender.add_to_group(defender.team_group)
	opponent.add_to_group(opponent.team_group)
	teammate.add_to_group(teammate.team_group)
	opponent.global_position = Vector3(0.0, 0.0, -0.5)
	teammate.global_position = Vector3(0.0, 0.0, -0.5)
	ball.global_position = Vector3(0.0, 0.0, -0.5)
	_check(ball.set_possession_owner(teammate), "teammate takes initial possession")
	_check(not defender.try_tackle_ball(), "player cannot tackle a teammate")
	_check(ball.is_possessed_by(teammate), "friendly possession remains unchanged")
	_check(ball.set_possession_owner(opponent), "opponent takes possession for tackle test")
	_check(defender.try_tackle_ball(), "defender wins ball from opponent in tackle range")
	_check(ball.is_possessed_by(defender), "successful tackle transfers ball ownership")
	_check(not defender.try_tackle_ball(), "tackle cooldown prevents immediate repeat tackle")
	ball.stop_ball()
	ball.global_position = Vector3(0.0, 0.0, -5.0)
	_check(not defender.try_tackle_ball(true), "slide tackle cannot reach beyond extended range")
	defender.queue_free()
	opponent.queue_free()
	teammate.queue_free()
	ball.queue_free()

func _test_teammate_pass_and_shot_profiles() -> void:
	var ball = BallBody.new()
	root.add_child(ball)
	var passer = PlayerController.new()
	var teammate = PlayerController.new()
	root.add_child(passer)
	root.add_child(teammate)
	passer.controlled_ball = ball
	passer.facing_direction = Vector3.FORWARD
	passer.pass_assist_range = 30.0
	teammate.add_to_group(passer.teammate_group)
	teammate.global_position = Vector3(0.0, 0.0, -8.0)
	ball.global_position = Vector3(0.0, 0.0, -0.8)
	_check(passer.try_control_ball(), "player controls ball before assisted pass")
	_check(passer.try_pass_to_best_teammate(), "player selects an eligible forward teammate for pass")
	_check(ball.possession_owner == null, "assisted pass releases ball ownership")
	await physics_frame
	_check(ball.linear_velocity.z < 0.0, "assisted pass travels toward selected teammate")

	ball.stop_ball()
	ball.global_position = passer.global_position + Vector3(0.0, 0.0, -0.8)
	_check(passer.try_control_ball(), "player regains ball before finesse shot")
	_check(passer.try_shoot_ball(Vector3(0.0, 0.0, -20.0), &"finesse"), "finesse shot profile is accepted")
	await physics_frame
	_check(ball.linear_velocity.length() > 0.0, "finesse shot creates physical movement")

	ball.stop_ball()
	ball.global_position = passer.global_position + Vector3(0.0, 0.0, -0.8)
	_check(passer.try_control_ball(), "player regains ball before chip shot")
	_check(passer.try_shoot_ball(Vector3(0.0, 0.0, -20.0), &"chip"), "chip shot profile is accepted")
	await physics_frame
	_check(ball.linear_velocity.y > 0.0, "chip shot produces elevated trajectory")

	ball.stop_ball()
	_check(not passer.try_shoot_ball(Vector3.ZERO, &"unknown"), "unknown shot profile is rejected")
	passer.queue_free()
	teammate.queue_free()
	ball.queue_free()


func _test_pass_variants_and_second_defender() -> void:
	var ball = BallBody.new()
	root.add_child(ball)
	var passer = PlayerController.new()
	var teammate = PlayerController.new()
	var opponent = PlayerController.new()
	root.add_child(passer)
	root.add_child(teammate)
	root.add_child(opponent)
	passer.controlled_ball = ball
	teammate.controlled_ball = ball
	passer.facing_direction = Vector3.FORWARD
	teammate.global_position = Vector3(0.0, 0.0, -9.0)
	teammate.add_to_group(passer.teammate_group)
	ball.global_position = Vector3(0.0, 0.0, -0.8)
	_check(passer.try_control_ball(), "pass variant test acquires possession")
	_check(passer.try_pass_ball(Vector3.FORWARD, &"lofted"), "lofted pass profile is accepted")
	await physics_frame
	_check(ball.linear_velocity.y > 0.0, "lofted pass has a raised trajectory")
	ball.stop_ball()
	ball.global_position = Vector3(0.0, 0.0, -0.8)
	_check(passer.try_control_ball(), "passer regains possession for driven pass")
	_check(passer.try_pass_ball(Vector3.FORWARD, &"driven"), "driven pass profile is accepted")
	await physics_frame
	_check(ball.linear_velocity.length() > 0.0, "driven pass produces ball movement")
	ball.stop_ball()
	ball.global_position = Vector3(0.0, 0.0, -0.8)
	_check(passer.try_control_ball(), "passer regains possession for through pass")
	_check(passer.try_through_pass(), "through pass selects and leads a forward teammate")
	_check(ball.possession_owner == null, "through pass releases possession")
	await physics_frame
	_check(ball.linear_velocity.length() > 0.0, "through pass produces physical movement")
	ball.stop_ball()
	ball.global_position = Vector3(0.0, 0.0, -0.8)
	_check(passer.try_control_ball(), "passer regains possession for lofted through pass")
	_check(passer.try_through_pass(true), "lofted through pass is accepted")
	await physics_frame
	_check(ball.linear_velocity.y > 0.0, "lofted through pass lifts the ball")
	ball.stop_ball()
	ball.global_position = Vector3(0.0, 0.0, -0.8)
	_check(passer.try_control_ball(), "passer regains possession for manual aim")
	_check(passer.try_manual_pass(Vector3.RIGHT, &"ground", 1.0), "manual directional pass accepts charged power")
	_check(ball.possession_owner == null, "manual pass releases possession")
	await physics_frame
	_check(ball.linear_velocity.x > 0.0, "manual pass follows the selected aim direction")
	ball.stop_ball()
	ball.global_position = passer.global_position + Vector3(0.0, 0.5, -1.0)
	_check(not passer.try_volley_shot(Vector3(0.0, 0.5, -10.0)), "volley rejects a ball below aerial strike height")
	ball.global_position = passer.global_position + Vector3(0.0, 1.0, -1.0)
	_check(passer.try_volley_shot(Vector3(0.0, 1.0, -10.0)), "volley strikes a ball at aerial height")
	await physics_frame
	_check(ball.linear_velocity.length() > 0.0, "volley creates physical ball movement")
	ball.stop_ball()
	ball.global_position = passer.global_position + Vector3(0.0, 1.3, -1.0)
	_check(passer.try_header_shot(Vector3(0.0, 1.3, -10.0)), "header strikes a ball above head-height threshold")
	ball.stop_ball()
	ball.global_position = Vector3(0.0, 0.0, -0.8)
	_check(passer.try_control_ball(), "passer regains possession for one-two")
	_check(passer.try_one_two_pass(), "one-two pass is sent to an eligible teammate")
	_check(teammate.one_two_return_target == passer, "receiver stores the one-two return target")
	teammate.can_control = false
	_check(teammate.process_one_two_run_ai(0.1), "one-two receiver starts an off-ball forward run")
	_check(teammate.velocity.z < 0.0, "one-two receiver accelerates into forward space")
	ball.set_possession_owner(teammate)
	_check(teammate.try_one_two_return_pass(), "receiver can return the one-two pass")
	_check(ball.possession_owner == null, "one-two return releases the ball")
	ball.set_possession_owner(passer)
	_check(passer.try_skill_move(&"body_feint"), "body feint skill action is accepted")
	_check(not passer.try_skill_move(&"roulette"), "skill move cooldown prevents immediate chaining")
	passer.skill_move_cooldown_remaining = 0.0
	_check(passer.try_skill_move(&"roulette"), "roulette turn skill is accepted after cooldown")
	passer.skill_move_cooldown_remaining = 0.0
	_check(passer.try_skill_move(&"double_touch"), "double-touch skill action is accepted")

	passer.team_group = &"team_home"
	opponent.team_group = &"team_away"
	teammate.team_group = &"team_home"
	passer.add_to_group(passer.team_group)
	opponent.add_to_group(opponent.team_group)
	teammate.add_to_group(teammate.team_group)
	opponent.global_position = Vector3(0.0, 0.0, -2.0)
	teammate.global_position = Vector3(0.0, 0.0, -2.5)
	ball.set_possession_owner(opponent)
	_check(passer.get_pressure_direction().z < 0.0, "pressure direction points toward opponent ball carrier")
	_check(passer.call_second_defender(), "call second defender selects nearest eligible teammate")
	_check(teammate.second_defender_requested, "called teammate receives defensive pressure target")
	_check(teammate.second_defender_target == opponent, "second defender targets the opponent in possession")
	teammate.global_position = Vector3(0.0, 0.0, -10.0)
	_check(teammate.process_second_defender_ai(0.1), "called second defender runs its defensive AI step")
	_check(teammate.velocity.z > 0.0, "second defender moves toward the opponent carrier")
	ball.set_possession_owner(teammate)
	_check(passer.get_pressure_direction() == Vector3.ZERO, "pressure ignores own-team possession")
	_check(not passer.call_second_defender(), "second defender is not called against own-team possession")
	passer.queue_free()
	teammate.queue_free()
	opponent.queue_free()
	ball.queue_free()

func _test_player_selection_and_pad_multitouch() -> void:
	var ball = BallBody.new()
	var first = PlayerController.new()
	var second = PlayerController.new()
	root.add_child(ball)
	root.add_child(first)
	root.add_child(second)
	first.add_to_group(&"selection_test_team")
	second.add_to_group(&"selection_test_team")
	first.global_position = Vector3(0.0, 0.0, -12.0)
	second.global_position = Vector3(0.0, 0.0, -3.0)
	ball.global_position = Vector3(0.0, 0.0, -2.0)
	var selector = PlayerSelection.new()
	selector.ball = ball
	selector.player_group = &"selection_test_team"
	root.add_child(selector)
	selector.refresh_players()
	_check(selector.active_player == first, "selection manager assigns an initial controlled player")
	_check(selector.switch_to_nearest_player(), "manual player switch selects nearest player to ball")
	_check(selector.active_player == second, "nearest teammate becomes active player")
	_check(second.can_control and not first.can_control, "only selected player receives user control")
	var pad = VirtualPad.new()
	root.add_child(pad)
	pad._press_action(&"pass_ball")
	pad._press_action(&"pass_ball")
	pad._release_action(&"pass_ball")
	_check(Input.is_action_pressed(&"pass_ball"), "multi-touch keeps shared action held while another finger remains")
	pad._release_action(&"pass_ball")
	_check(not Input.is_action_pressed(&"pass_ball"), "multi-touch releases action after final finger lifts")
	pad.queue_free()
	selector.queue_free()
	first.queue_free()
	second.queue_free()
	ball.queue_free()

func _test_match_hud_scene() -> void:
	var hud = MatchHUDScene.instantiate()
	root.add_child(hud)
	await process_frame
	_check(hud.get_node_or_null("VirtualPad") != null, "match HUD instantiates the virtual PAD")
	_check(hud.get_node_or_null("Overlay/Scoreboard/Score") != null, "match HUD includes a scoreboard label")
	_check(hud.get_node_or_null("Overlay/Clock") != null, "match HUD includes a match clock")
	hud.queue_free()

func _test_ball_and_player() -> void:
	var ball = BallBody.new()
	root.add_child(ball)
	_check(not ball.apply_kick(Vector3.ZERO, 0.5), "ball rejects zero-direction kick")
	_check(not ball.apply_kick(Vector3.FORWARD, 0.0), "ball rejects zero-power kick")
	_check(ball.apply_kick(Vector3.FORWARD, 0.5), "ball accepts valid kick")
	await physics_frame
	_check(ball.linear_velocity.length() > 0.0, "valid kick produces ball velocity")
	ball.stop_ball()
	_check(ball.linear_velocity == Vector3.ZERO and ball.angular_velocity == Vector3.ZERO, "ball reset clears linear and angular velocity")

	var player = PlayerController.new()
	root.add_child(player)
	player.controlled_ball = ball
	player.kick_range = 2.0
	player.control_range = 1.65
	ball.global_position = player.global_position + Vector3(0.0, 0.0, -1.0)
	_check(player.try_control_ball(), "player gains possession inside control range")
	_check(ball.is_possessed_by(player), "ball records its current possession owner")
	_check(player.try_pass_ball(Vector3.FORWARD), "possessing player can make a pass")
	_check(ball.possession_owner == null, "pass releases ball possession")
	await physics_frame
	_check(ball.linear_velocity.length() > 0.0, "pass produces physical ball movement")

	ball.stop_ball()
	ball.global_position = player.global_position + Vector3(0.0, 0.0, -1.0)
	_check(player.try_control_ball(), "player can regain a loose ball")
	Input.action_press(&"shield_ball")
	player._update_owned_ball_offset(false)
	_check(ball.possession_offset.x > 0.0, "shielding moves ball to protected side of player")
	Input.action_release(&"shield_ball")
	_check(player.try_shoot_ball(player.global_position + Vector3(0.0, 0.0, -20.0)), "possessing player can shoot toward a target")
	_check(ball.possession_owner == null, "shot releases ball possession")
	await physics_frame
	_check(ball.linear_velocity.length() > 0.0, "shot produces physical ball movement")

	ball.stop_ball()
	ball.global_position = player.global_position + Vector3(0.0, 0.0, -1.0)
	_check(player.try_kick_ball(), "legacy player kick remains available inside range")
	ball.global_position = player.global_position + Vector3(0.0, 0.0, -10.0)
	_check(not player.try_kick_ball(), "player cannot kick ball outside interaction range")
	player.can_control = false
	_check(not player.can_control, "player controller supports disabling user control")
	player.queue_free()
	ball.queue_free()
