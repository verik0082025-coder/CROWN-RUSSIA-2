extends Control

signal movement_changed(value: Vector2)
signal sprint_changed(value: bool)
signal camera_toggle_requested

const STICK_RADIUS := 88.0
const STICK_KNOB_RADIUS := 35.0
const STICK_TRAVEL := 55.0
const SPRINT_RADIUS := 70.0

var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_value := Vector2.ZERO
var _sprint_id := -1

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input(event: InputEvent) -> void:
	var size := get_viewport_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < size.x * 0.43 and event.position.y > size.y * 0.48 and _stick_id == -1:
				_stick_id = event.index
				_stick_origin = event.position
				_set_stick(event.position)
			elif _inside_sprint(event.position, size) and _sprint_id == -1:
				_sprint_id = event.index
				sprint_changed.emit(true)
			elif _inside_camera_button(event.position, size):
				camera_toggle_requested.emit()
			accept_event()
		else:
			if event.index == _stick_id:
				_stick_id = -1
				_stick_value = Vector2.ZERO
				movement_changed.emit(Vector2.ZERO)
				queue_redraw()
			if event.index == _sprint_id:
				_sprint_id = -1
				sprint_changed.emit(false)
			accept_event()
	elif event is InputEventScreenDrag and event.index == _stick_id:
		_set_stick(event.position)
		accept_event()

func _set_stick(position: Vector2) -> void:
	_stick_value = ((position - _stick_origin) / STICK_TRAVEL).limit_length(1.0)
	movement_changed.emit(_stick_value)
	queue_redraw()

func _inside_sprint(p: Vector2, s: Vector2) -> bool:
	return p.distance_to(Vector2(s.x - 112.0, s.y - 132.0)) < SPRINT_RADIUS + 12.0

func _inside_camera_button(p: Vector2, s: Vector2) -> bool:
	return Rect2(s.x - 178.0, 22.0, 154.0, 72.0).has_point(p)

func _draw() -> void:
	var s := get_viewport_rect().size
	var center := _stick_origin if _stick_id != -1 else Vector2(145.0, s.y - 145.0)
	draw_circle(center, STICK_RADIUS, Color(0.035, 0.045, 0.055, 0.48))
	draw_arc(center, STICK_RADIUS - 3.0, 0.0, TAU, 48, Color(0.78, 0.82, 0.88, 0.42), 3.0)
	draw_circle(center + _stick_value * STICK_TRAVEL, STICK_KNOB_RADIUS, Color(0.88, 0.91, 0.96, 0.82))
	draw_arc(center + _stick_value * STICK_TRAVEL, STICK_KNOB_RADIUS - 2.0, 0.0, TAU, 36, Color(1.0, 1.0, 1.0, 0.65), 2.0)

	var sprint_center := Vector2(s.x - 112.0, s.y - 132.0)
	draw_circle(sprint_center, SPRINT_RADIUS, Color(0.66, 0.075, 0.065, 0.88))
	draw_arc(sprint_center, SPRINT_RADIUS - 3.0, 0.0, TAU, 48, Color(1.0, 0.56, 0.48, 0.85), 3.0)
	draw_string(ThemeDB.fallback_font, sprint_center + Vector2(-30.0, 7.0), "БЕГ", HORIZONTAL_ALIGNMENT_CENTER, 60.0, 22, Color.WHITE)

	var camera_rect := Rect2(s.x - 178.0, 22.0, 154.0, 72.0)
	draw_rect(camera_rect, Color(0.035, 0.045, 0.055, 0.78), true, 14.0)
	draw_rect(camera_rect, Color(0.85, 0.88, 0.92, 0.55), false, 14.0, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(s.x - 160.0, 67.0), "КАМЕРА", HORIZONTAL_ALIGNMENT_CENTER, 118.0, 19, Color.WHITE)

	draw_circle(Vector2(82.0, 82.0), 56.0, Color(0.02, 0.04, 0.05, 0.68))
	draw_circle(Vector2(82.0, 82.0), 43.0, Color(0.20, 0.28, 0.25, 0.92))
	for i in range(5):
		draw_line(Vector2(42.0 + i * 20.0, 42.0), Vector2(42.0 + i * 20.0, 122.0), Color(0.65, 0.70, 0.66, 0.35), 2.0)
	draw_line(Vector2(82.0, 42.0), Vector2(82.0, 122.0), Color(0.75, 0.78, 0.72, 0.45), 3.0)
	draw_line(Vector2(42.0, 82.0), Vector2(122.0, 82.0), Color(0.75, 0.78, 0.72, 0.45), 3.0)
	draw_circle(Vector2(82.0, 82.0), 5.0, Color(1.0, 0.25, 0.16))
