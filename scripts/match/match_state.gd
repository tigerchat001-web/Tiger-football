extends Node
class_name TigerMatchState

## Match rules/state only. Visual assets and player/ball scenes are assigned separately.
signal match_started
signal match_paused(is_paused: bool)
signal match_time_changed(elapsed_seconds: float, period: int)
signal score_changed(home_score: int, away_score: int)
signal match_finished(home_score: int, away_score: int)

@export_range(1.0, 15.0, 0.5) var match_minutes_per_half: float = 6.0
@export var extra_time_enabled: bool = false

var home_score: int = 0
var away_score: int = 0
var elapsed_seconds: float = 0.0
var period: int = 1
var is_running: bool = false
var is_paused: bool = false
var is_finished: bool = false
var _half_time_reached: bool = false

var half_duration_seconds: float:
	get:
		return match_minutes_per_half * 60.0

func start_match() -> void:
	home_score = 0
	away_score = 0
	elapsed_seconds = 0.0
	period = 1
	is_running = true
	is_paused = false
	is_finished = false
	_half_time_reached = false
	score_changed.emit(home_score, away_score)
	match_started.emit()

func set_paused(value: bool) -> void:
	if not is_running or is_finished:
		return
	# The first-half break can only be exited through begin_second_half().
	if not value and _half_time_reached and period == 1:
		return
	if is_paused == value:
		return
	is_paused = value
	match_paused.emit(is_paused)

func is_at_half_time() -> bool:
	return _half_time_reached and period == 1 and is_paused

func register_goal(team: StringName) -> void:
	if not is_running or is_paused or is_finished:
		return
	match team:
		&"home":
			home_score += 1
		&"away":
			away_score += 1
		_:
			push_warning("Unknown team '%s'; goal ignored." % team)
			return
	score_changed.emit(home_score, away_score)

func begin_second_half() -> void:
	if not is_running or not is_at_half_time():
		return
	period = 2
	_half_time_reached = false
	is_paused = false
	match_paused.emit(false)
	match_time_changed.emit(elapsed_seconds, period)

func _process(delta: float) -> void:
	if not is_running or is_paused or is_finished:
		return
	elapsed_seconds += maxf(delta, 0.0)
	match_time_changed.emit(elapsed_seconds, period)
	if period == 1 and elapsed_seconds >= half_duration_seconds:
		_half_time_reached = true
		is_paused = true
		match_paused.emit(true)
	elif period == 2 and elapsed_seconds >= half_duration_seconds * 2.0:
		_finish_match()

func _finish_match() -> void:
	is_finished = true
	is_running = false
	is_paused = false
	match_finished.emit(home_score, away_score)

func get_clock_text() -> String:
	var seconds_in_half := elapsed_seconds
	if period == 2:
		seconds_in_half -= half_duration_seconds
	seconds_in_half = maxf(seconds_in_half, 0.0)
	var total := int(floor(seconds_in_half))
	return "%02d:%02d" % [total / 60, total % 60]
