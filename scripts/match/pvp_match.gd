extends Node
class_name TigerPvPMatch

## Local two-human PvP coordinator. Attach to a match scene and assign one
## controlled player per side. Online PvP must use a separate authoritative
## networking layer; this class never pretends local input is online play.
signal local_pvp_ready
signal goal_recorded(team_group: StringName, home_score: int, away_score: int)
signal match_result(winner_group: StringName, home_score: int, away_score: int)

@export var home_team_group: StringName = &"team_home"
@export var away_team_group: StringName = &"team_away"
@export var player_one: TigerPlayerController
@export var player_two: TigerPlayerController
@export var ball: RigidBody3D

var home_score: int = 0
var away_score: int = 0
var is_configured: bool = false
var is_finished: bool = false

func configure_local_pvp(home_player: TigerPlayerController, away_player: TigerPlayerController, match_ball: RigidBody3D) -> bool:
	if home_player == null or away_player == null or match_ball == null:
		return false
	if not is_instance_valid(home_player) or not is_instance_valid(away_player) or not is_instance_valid(match_ball):
		return false
	if home_player == away_player:
		return false
	player_one = home_player
	player_two = away_player
	ball = match_ball
	_assign_human_player(player_one, home_team_group, &"player1")
	_assign_human_player(player_two, away_team_group, &"player2")
	player_one.controlled_ball = ball
	player_two.controlled_ball = ball
	player_one.can_control = true
	player_two.can_control = true
	home_score = 0
	away_score = 0
	is_finished = false
	is_configured = true
	local_pvp_ready.emit()
	return true

func _assign_human_player(player: TigerPlayerController, team: StringName, profile: StringName) -> void:
	player.team_group = team
	player.teammate_group = team
	player.input_profile = profile
	player.add_to_group(team)
	player.add_to_group(team)

func record_goal(scoring_team: StringName) -> bool:
	if not is_configured or is_finished:
		return false
	if scoring_team == home_team_group:
		home_score += 1
	elif scoring_team == away_team_group:
		away_score += 1
	else:
		return false
	goal_recorded.emit(scoring_team, home_score, away_score)
	return true

func finish_match() -> void:
	if not is_configured or is_finished:
		return
	is_finished = true
	var winner := &"draw"
	if home_score > away_score:
		winner = home_team_group
	elif away_score > home_score:
		winner = away_team_group
	match_result.emit(winner, home_score, away_score)

func reset_score() -> void:
	home_score = 0
	away_score = 0
	is_finished = false
