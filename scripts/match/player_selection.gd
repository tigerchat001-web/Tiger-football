extends Node
class_name TigerPlayerSelection

## Match-level coordinator for user-controlled player switching and defensive support.
@export var player_group: StringName = &"team_home"
@export var ball: RigidBody3D
@export var active_player: TigerPlayerController
@export_range(0.0, 10.0, 0.25) var current_player_switch_bias: float = 2.0

var _players: Array[TigerPlayerController] = []

func _ready() -> void:
	refresh_players()

func refresh_players() -> void:
	_players.clear()
	for candidate in get_tree().get_nodes_in_group(player_group):
		if candidate is TigerPlayerController and not candidate.is_queued_for_deletion():
			var player := candidate as TigerPlayerController
			player.team_group = player_group
			player.add_to_group(player.teammate_group)
			_players.append(player)
			if not player.player_switch_requested.is_connected(_on_player_switch_requested):
				player.player_switch_requested.connect(_on_player_switch_requested)
			if not player.pressure_requested.is_connected(_on_pressure_requested):
				player.pressure_requested.connect(_on_pressure_requested)
	if active_player != null and not _players.has(active_player):
		active_player = null
	if active_player == null and not _players.is_empty():
		set_active_player(_players[0])
	else:
		set_active_player(active_player)

func set_active_player(player: TigerPlayerController) -> bool:
	if player == null or not is_instance_valid(player) or not _players.has(player):
		return false
	active_player = player
	for candidate in _players:
		candidate.can_control = candidate == active_player
	return true

func switch_to_nearest_player() -> bool:
	if ball == null or not is_instance_valid(ball):
		return false
	var best: TigerPlayerController
	var best_score := INF
	for player in _players:
		if not is_instance_valid(player):
			continue
		var score := player.global_position.distance_to(ball.global_position)
		if player == active_player:
			score += current_player_switch_bias
		if score < best_score:
			best_score = score
			best = player
	return set_active_player(best)

func request_second_defender() -> bool:
	if active_player == null or not is_instance_valid(active_player):
		return false
	return active_player.call_second_defender()

func _on_player_switch_requested() -> void:
	switch_to_nearest_player()

func _on_pressure_requested() -> void:
	request_second_defender()
