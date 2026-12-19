extends CanvasLayer
class_name TigerMatchHUD

@export var match_state_path: NodePath

@onready var score_label: Label = $Overlay/Scoreboard/Score
@onready var clock_label: Label = $Overlay/Clock
@onready var virtual_pad: Control = $VirtualPad

func _process(_delta: float) -> void:
	var state := get_node_or_null(match_state_path) if not match_state_path.is_empty() else null
	if state == null:
		return
	var home_score := int(state.get("home_score"))
	var away_score := int(state.get("away_score"))
	score_label.text = "HOME  %d  -  %d  AWAY" % [home_score, away_score]
	if state.has_method("get_clock_text"):
		clock_label.text = str(state.call("get_clock_text"))

func set_controls_visible(visible: bool) -> void:
	if virtual_pad != null:
		virtual_pad.visible = visible
