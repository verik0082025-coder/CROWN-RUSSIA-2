extends Control

signal movement_changed(value: Vector2)
signal sprint_changed(value: bool)
signal camera_toggle_requested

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
			if event.position.x < size.x * 0.43 and event.position.y > size.y * 0.55 and _stick_id == -1:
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
	_stick_value = ((position - _stick_origin) / 72.0).limit_length(1.0)
	movement_changed.emit(_stick_value)
	queue_redraw()

func _inside_sprint(p: Vector2, s: Vector2) -> bool:
	return p.distance_to(Vector2(s.x - 92.0, s.y - 100.0)) < 58.0

func _inside_camera_button(p: Vector2, s: Vector2) -> bool:
	return Rect2(s.x - 150.0, 24.0, 126.0, 62.0).has_point(p)

func _draw() -> void:
	var s := get_viewport_rect().size
	var center := _stick_origin if _stick_id != -1 else Vector2(112.0, s.y - 112.0)
	draw_circle(center, 68.0, Color(0.05, 0.07, 0.09, 0.30))
	draw_circle(center + _stick_value * 42.0, 27.0, Color(0.85, 0.88, 0.92, 0.68))
	draw_circle(Vector2(s.x - 92.0, s.y - 100.0), 52.0, Color(0.72, 0.12, 0.10, 0.78))
	draw_string(ThemeDB.fallback_font, Vector2(s.x - 117.0, s.y - 94.0), "БЕГ", HORIZONTAL_ALIGNMENT_CENTER, 50.0, 18, Color.WHITE)
	draw_rect(Rect2(s.x - 150.0, 24.0, 126.0, 62.0), Color(0.05, 0.07, 0.09, 0.62), true, 12.0)
	draw_string(ThemeDB.fallback_font, Vector2(s.x - 138.0, 63.0), "КАМЕРА", HORIZONTAL_ALIGNMENT_LEFT, 110.0, 17, Color.WHITE)
	draw_circle(Vector2(82.0, 82.0), 56.0, Color(0.02, 0.04, 0.05, 0.68))
	draw_circle(Vector2(82.0, 82.0), 43.0, Color(0.20, 0.28, 0.25, 0.92))
	for i in range(5):
		draw_line(Vector2(42.0 + i * 20.0, 42.0), Vector2(42.0 + i * 20.0, 122.0), Color(0.65, 0.70, 0.66, 0.35), 2.0)
	draw_line(Vector2(82.0, 42.0), Vector2(82.0, 122.0), Color(0.75, 0.78, 0.72, 0.45), 3.0)
	draw_line(Vector2(42.0, 82.0), Vector2(122.0, 82.0), Color(0.75, 0.78, 0.72, 0.45), 3.0)
	draw_circle(Vector2(82.0, 82.0), 5.0, Color(1.0, 0.25, 0.16))
