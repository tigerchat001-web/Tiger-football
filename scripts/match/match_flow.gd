extends Node
class_name TigerMatchFlow

## Coordinates match state transitions without assuming placeholder visuals.
signal kickoff_ready
signal half_time_reached
signal full_time_reached(home_score: int, away_score: int)

@export var match_state: TigerMatchState

func _ready() -> void:
	if match_state == null:
		push_warning("TigerMatchFlow: assign a TigerMatchState node in the Inspector.")
		return
	match_state.match_started.connect(_on_match_started)
	match_state.match_paused.connect(_on_match_paused)
	match_state.match_finished.connect(_on_match_finished)

func kickoff() -> void:
	if match_state == null:
		push_error("Cannot kickoff: MatchState is not assigned.")
		return
	match_state.start_match()

func resume_after_half_time() -> void:
	if match_state == null:
		return
	match_state.begin_second_half()
	match_state.set_paused(false)

func pause_match() -> void:
	if match_state != null:
		match_state.set_paused(true)

func resume_match() -> void:
	if match_state != null and not match_state._half_time_reached:
		match_state.set_paused(false)

func _on_match_started() -> void:
	kickoff_ready.emit()

func _on_match_paused(paused: bool) -> void:
	if paused and match_state.period == 1 and match_state._half_time_reached:
		half_time_reached.emit()

func _on_match_finished(home_score: int, away_score: int) -> void:
	full_time_reached.emit(home_score, away_score)
