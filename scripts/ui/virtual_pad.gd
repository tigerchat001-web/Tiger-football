extends Control
class_name TigerVirtualPad

## Multi-touch landscape controller. Add this Control above the match camera.
## Button actions feed the same InputMap used by keyboard/controller gameplay.
@export_range(0.12, 0.3, 0.01) var stick_radius_ratio: float = 0.19
@export_range(0.04, 0.12, 0.01) var button_radius_ratio: float = 0.065
@export_range(0.1, 1.0, 0.05) var stick_deadzone: float = 0.18
@export_enum("player1", "player2") var input_profile: StringName = &"player1"
@export var mirrored_layout: bool = false

const BUTTONS := [
	{"id": "shoot", "action": "kick", "label": "SHOOT", "p": Vector2(0.91, 0.72), "scale": 1.3},
	{"id": "pass", "action": "pass_ball", "label": "PASS", "p": Vector2(0.78, 0.83), "scale": 1.15},
	{"id": "through", "action": "pass_through", "label": "THRU", "p": Vector2(0.91, 0.91), "scale": 1.1},
	{"id": "cross", "action": "cross_ball", "label": "CROSS", "p": Vector2(0.68, 0.94), "scale": 1.05},
	{"id": "sprint", "action": "sprint", "label": "DASH", "p": Vector2(0.56, 0.78), "scale": 1.05},
	{"id": "switch", "action": "switch_player", "label": "SWITCH", "p": Vector2(0.72, 0.65)},
	{"id": "pressure", "action": "pressure", "label": "PRESS", "p": Vector2(0.84, 0.52)},
	{"id": "tackle", "action": "tackle", "label": "TACKLE", "p": Vector2(0.95, 0.48), "scale": 1.05},
	{"id": "second", "action": "call_second_defender", "label": "2ND", "p": Vector2(0.64, 0.53)},
	{"id": "one_two", "action": "one_two", "label": "1-2", "p": Vector2(0.55, 0.94)},
	{"id": "feint", "action": "skill_feint", "label": "FEINT", "p": Vector2(0.55, 0.58)},
	{"id": "shield", "action": "shield_ball", "label": "SHIELD", "p": Vector2(0.79, 0.42)},
	{"id": "loft", "action": "pass_lofted", "label": "LOFT", "p": Vector2(0.61, 0.28)},
	{"id": "drive", "action": "pass_driven", "label": "DRIVE", "p": Vector2(0.55, 0.40)},
	{"id": "finesse", "action": "finesse_shot", "label": "FINESSE", "p": Vector2(0.77, 0.28)},
	{"id": "chip", "action": "chip_shot", "label": "CHIP", "p": Vector2(0.93, 0.31)},
	{"id": "step", "action": "skill_stepover", "label": "STEP", "p": Vector2(0.43, 0.56)},
	{"id": "spin", "action": "skill_roulette", "label": "TURN", "p": Vector2(0.43, 0.43)},
	{"id": "volley", "action": "volley_shot", "label": "VOLLEY", "p": Vector2(0.43, 0.29)},
	{"id": "header", "action": "header_shot", "label": "HEAD", "p": Vector2(0.43, 0.72)},
	{"id": "loft_through", "action": "pass_lofted_through", "label": "LOFT THRU", "p": Vector2(0.32, 0.88)},
	{"id": "jockey", "action": "jockey", "label": "JOCKEY", "p": Vector2(0.32, 0.70)}
]

var _stick_touch: int = -999
var _stick_vector := Vector2.ZERO
var _button_touches: Dictionary = {}
var _action_touch_counts: Dictionary = {}
var _mouse_stick := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process_input(true)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_handle_press(touch.index, touch.position)
		else:
			_handle_release(touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _stick_touch:
			_update_stick(drag.position)
		elif _button_touches.has(drag.index):
			_update_button_drag(drag.index, drag.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_handle_press(-1, event.position)
		else:
			_handle_release(-1)
	elif event is InputEventMouseMotion and _mouse_stick:
		_update_stick(event.position)

func _handle_press(pointer_id: int, point: Vector2) -> void:
	if _stick_touch == -999 and ((not mirrored_layout and point.x < size.x * 0.48) or (mirrored_layout and point.x > size.x * 0.52)):
		_stick_touch = pointer_id
		_mouse_stick = pointer_id == -1
		_update_stick(point)
		return
	var button := _button_at(point)
	if button.is_empty():
		return
	var action: StringName = StringName(button.action)
	_button_touches[pointer_id] = action
	_press_action(action)
	queue_redraw()

func _handle_release(pointer_id: int) -> void:
	if pointer_id == _stick_touch:
		_stick_touch = -999
		_mouse_stick = false
		_stick_vector = Vector2.ZERO
		_set_move_actions(Vector2.ZERO)
	if _button_touches.has(pointer_id):
		var action: StringName = _button_touches[pointer_id]
		_button_touches.erase(pointer_id)
		_release_action(action)
	queue_redraw()

func _update_button_drag(pointer_id: int, point: Vector2) -> void:
	var button := _button_at(point)
	var next_action: StringName = StringName(button.action) if not button.is_empty() else &""
	var old_action: StringName = _button_touches[pointer_id]
	if old_action == next_action:
		return
	_release_action(old_action)
	if next_action != &"":
		_press_action(next_action)
		_button_touches[pointer_id] = next_action
	else:
		_button_touches.erase(pointer_id)


func _action_name(action: StringName) -> StringName:
	if input_profile == &"player2":
		return StringName("p2_" + String(action))
	return action

func _press_action(action: StringName) -> void:
	var count: int = int(_action_touch_counts.get(action, 0))
	_action_touch_counts[action] = count + 1
	if count == 0:
		Input.action_press(_action_name(action))

func _release_action(action: StringName) -> void:
	var count: int = int(_action_touch_counts.get(action, 0))
	if count <= 1:
		_action_touch_counts.erase(action)
		Input.action_release(_action_name(action))
	else:
		_action_touch_counts[action] = count - 1

func _update_stick(point: Vector2) -> void:
	var center := Vector2(size.x * (0.81 if mirrored_layout else 0.19), size.y * 0.78)
	var radius := minf(size.x * stick_radius_ratio, size.y * 0.25)
	var delta := point - center
	_stick_vector = (delta / maxf(radius, 1.0)).limit_length(1.0)
	if _stick_vector.length() < stick_deadzone:
		_stick_vector = Vector2.ZERO
	_set_move_actions(_stick_vector)
	queue_redraw()

func _set_move_actions(value: Vector2) -> void:
	for action in [&"move_left", &"move_right", &"move_forward", &"move_back"]:
		Input.action_release(_action_name(action))
	if value.x < 0.0:
		Input.action_press(_action_name(&"move_left"), -value.x)
	elif value.x > 0.0:
		Input.action_press(_action_name(&"move_right"), value.x)
	if value.y < 0.0:
		Input.action_press(_action_name(&"move_forward"), -value.y)
	elif value.y > 0.0:
		Input.action_press(_action_name(&"move_back"), value.y)

func _button_at(point: Vector2) -> Dictionary:
	var base_radius := minf(size.x, size.y) * button_radius_ratio
	for button in BUTTONS:
		var center: Vector2 = Vector2((1.0 - button.p.x if mirrored_layout else button.p.x) * size.x, button.p.y * size.y)
		var radius := base_radius * float(button.get("scale", 0.85))
		if point.distance_to(center) <= radius * 1.35:
			return button
	return {}

func _draw() -> void:
	var stick_center := Vector2(size.x * (0.81 if mirrored_layout else 0.19), size.y * 0.78)
	var stick_radius := minf(size.x * stick_radius_ratio, size.y * 0.25)
	draw_circle(stick_center, stick_radius, Color(0.04, 0.08, 0.10, 0.32))
	draw_arc(stick_center, stick_radius, 0.0, TAU, 48, Color(0.85, 0.93, 0.95, 0.7), 2.0)
	draw_circle(stick_center + _stick_vector * stick_radius * 0.62, stick_radius * 0.36, Color(0.78, 0.88, 0.92, 0.55))
	var font := ThemeDB.fallback_font
	var font_size := maxi(12, int(minf(size.x, size.y) * 0.022))
	var base_radius := minf(size.x, size.y) * button_radius_ratio
	for button in BUTTONS:
		var center: Vector2 = Vector2((1.0 - button.p.x if mirrored_layout else button.p.x) * size.x, button.p.y * size.y)
		var radius := base_radius * float(button.get("scale", 0.85))
		var pressed := _button_touches.values().has(_action_name(StringName(button.action)))
		var fill := Color(0.08, 0.13, 0.17, 0.72) if not pressed else Color(0.20, 0.55, 0.70, 0.9)
		draw_circle(center, radius, fill)
		draw_arc(center, radius, 0.0, TAU, 32, Color(0.88, 0.94, 0.97, 0.8), 2.0)
		var label: String = button.label
		var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		draw_string(font, center + Vector2(-text_size.x * 0.5, font_size * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)

func release_all_controls() -> void:
	for action in _action_touch_counts.keys():
		Input.action_release(_action_name(action))
	_action_touch_counts.clear()
	_button_touches.clear()
	_stick_touch = -999
	_stick_vector = Vector2.ZERO
	_set_move_actions(Vector2.ZERO)
	queue_redraw()

func _exit_tree() -> void:
	release_all_controls()
