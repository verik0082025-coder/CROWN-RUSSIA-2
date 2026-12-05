extends Control

signal movement_changed(value: Vector2)
signal sprint_changed(value: bool)
signal camera_toggle_requested
signal flight_toggle_requested
signal flight_vertical_changed(value: float)
signal camera_dragged(delta: Vector2)

const STICK_RADIUS := 88.0
const STICK_KNOB_RADIUS := 35.0
const STICK_TRAVEL := 55.0
const SPRINT_RADIUS := 70.0

var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_value := Vector2.ZERO
var _sprint_id := -1
var _flight_id := -1
var _up_id := -1
var _down_id := -1
var _flight_active := false
var _look_id := -1

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_flight_active(active: bool) -> void:
	_flight_active = active
	queue_redraw()

func _input(event: InputEvent) -> void:
	var size: Vector2 = get_viewport_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < size.x * 0.43 and event.position.y > size.y * 0.48 and _stick_id == -1:
				_stick_id = event.index
				_stick_origin = event.position
				_set_stick(event.position)
				accept_event()
			elif _inside_sprint(event.position, size) and _sprint_id == -1:
				_sprint_id = event.index
				sprint_changed.emit(true)
				accept_event()
			elif _inside_camera_button(event.position, size):
				camera_toggle_requested.emit()
				accept_event()
			elif _inside_flight_button(event.position, size) and _flight_id == -1:
				_flight_id = event.index
				flight_toggle_requested.emit()
				accept_event()
			elif _inside_up_button(event.position, size) and _up_id == -1:
				_up_id = event.index
				_update_flight_vertical()
				accept_event()
			elif _inside_down_button(event.position, size) and _down_id == -1:
				_down_id = event.index
				_update_flight_vertical()
				accept_event()
			elif event.position.x >= size.x * 0.38 and _look_id == -1:
				_look_id = event.index
				accept_event()
		else:
			if event.index == _stick_id:
				_stick_id = -1
				_stick_value = Vector2.ZERO
				movement_changed.emit(Vector2.ZERO)
				queue_redraw()
				accept_event()
			elif event.index == _sprint_id:
				_sprint_id = -1
				sprint_changed.emit(false)
				accept_event()
			elif event.index == _flight_id:
				_flight_id = -1
				accept_event()
			elif event.index == _up_id:
				_up_id = -1
				_update_flight_vertical()
				accept_event()
			elif event.index == _down_id:
				_down_id = -1
				_update_flight_vertical()
				accept_event()
			elif event.index == _look_id:
				_look_id = -1
				accept_event()
	elif event is InputEventScreenDrag:
		if event.index == _stick_id:
			_set_stick(event.position)
			accept_event()
		elif event.index == _look_id:
			camera_dragged.emit(event.relative)
			accept_event()

func _set_stick(position: Vector2) -> void:
	_stick_value = ((position - _stick_origin) / STICK_TRAVEL).limit_length(1.0)
	movement_changed.emit(_stick_value)
	queue_redraw()

func _update_flight_vertical() -> void:
	var value := 0.0
	if _up_id != -1:
		value += 1.0
	if _down_id != -1:
		value -= 1.0
	flight_vertical_changed.emit(value)

func _inside_sprint(p: Vector2, s: Vector2) -> bool:
	return p.distance_to(Vector2(s.x - 112.0, s.y - 132.0)) < SPRINT_RADIUS + 12.0

func _inside_camera_button(p: Vector2, s: Vector2) -> bool:
	return Rect2(s.x - 178.0, 22.0, 154.0, 72.0).has_point(p)

func _inside_flight_button(p: Vector2, s: Vector2) -> bool:
	return Rect2(s.x - 178.0, 105.0, 154.0, 70.0).has_point(p)

func _inside_up_button(p: Vector2, s: Vector2) -> bool:
	return Rect2(s.x - 178.0, 188.0, 72.0, 65.0).has_point(p)

func _inside_down_button(p: Vector2, s: Vector2) -> bool:
	return Rect2(s.x - 98.0, 188.0, 74.0, 65.0).has_point(p)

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
	draw_rect(camera_rect, Color(0.035, 0.045, 0.055, 0.78), true)
	draw_rect(camera_rect, Color(0.85, 0.88, 0.92, 0.55), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(s.x - 160.0, 67.0), "КАМЕРА", HORIZONTAL_ALIGNMENT_CENTER, 118.0, 19, Color.WHITE)

	var flight_rect := Rect2(s.x - 178.0, 105.0, 154.0, 70.0)
	var flight_color := Color(0.08, 0.48, 0.25, 0.92) if _flight_active else Color(0.035, 0.045, 0.055, 0.82)
	draw_rect(flight_rect, flight_color, true)
	draw_rect(flight_rect, Color(0.65, 1.0, 0.75, 0.75), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(s.x - 160.0, 148.0), "ПОЛЁТ", HORIZONTAL_ALIGNMENT_CENTER, 118.0, 20, Color.WHITE)

	var up_rect := Rect2(s.x - 178.0, 188.0, 72.0, 65.0)
	var down_rect := Rect2(s.x - 98.0, 188.0, 74.0, 65.0)
	draw_rect(up_rect, Color(0.035, 0.045, 0.055, 0.82), true)
	draw_rect(down_rect, Color(0.035, 0.045, 0.055, 0.82), true)
	draw_rect(up_rect, Color(0.85, 0.88, 0.92, 0.55), false, 2.0)
	draw_rect(down_rect, Color(0.85, 0.88, 0.92, 0.55), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(s.x - 167.0, 228.0), "ВВЕРХ", HORIZONTAL_ALIGNMENT_CENTER, 58.0, 14, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(s.x - 88.0, 228.0), "ВНИЗ", HORIZONTAL_ALIGNMENT_CENTER, 58.0, 14, Color.WHITE)

	draw_circle(Vector2(82.0, 82.0), 56.0, Color(0.02, 0.04, 0.05, 0.68))
	draw_circle(Vector2(82.0, 82.0), 43.0, Color(0.20, 0.28, 0.25, 0.92))
	for i in range(5):
		draw_line(Vector2(42.0 + i * 20.0, 42.0), Vector2(42.0 + i * 20.0, 122.0), Color(0.65, 0.70, 0.66, 0.35), 2.0)
	draw_line(Vector2(82.0, 42.0), Vector2(82.0, 122.0), Color(0.75, 0.78, 0.72, 0.45), 3.0)
	draw_line(Vector2(42.0, 82.0), Vector2(122.0, 82.0), Color(0.75, 0.78, 0.72, 0.45), 3.0)
	draw_circle(Vector2(82.0, 82.0), 5.0, Color(1.0, 0.25, 0.16))
