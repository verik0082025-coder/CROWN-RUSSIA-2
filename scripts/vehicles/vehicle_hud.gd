extends Control
class_name VehicleHUD

signal controls_changed(throttle: float, steering: float)
signal exit_requested
signal paint_requested(color: Color)
signal camera_toggle_requested
signal camera_dragged(delta: Vector2)
signal handbrake_changed(pressed: bool)

var _stick_id := -1
var _stick_value := Vector2.ZERO
var _gas_id := -1
var _brake_id := -1
var _look_id := -1
var _handbrake_id := -1
var current_speed := 0.0

func set_speedometer(value: float) -> void:
	current_speed = absf(value) * 3.6
	queue_redraw()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _input(event: InputEvent) -> void:
	var s := get_viewport_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < s.x * 0.46 and event.position.y > s.y * 0.48 and _stick_id == -1:
				_stick_id = event.index
				_update_stick(event.position, s)
				get_viewport().set_input_as_handled()
			elif _inside_gas(event.position, s) and _gas_id == -1:
				_gas_id = event.index
				_emit_controls()
				get_viewport().set_input_as_handled()
			elif _inside_brake(event.position, s) and _brake_id == -1:
				_brake_id = event.index
				_emit_controls()
				get_viewport().set_input_as_handled()
			elif _inside_handbrake(event.position, s) and _handbrake_id == -1:
				_handbrake_id = event.index
				handbrake_changed.emit(true)
				get_viewport().set_input_as_handled()
			elif _inside_exit(event.position, s):
				exit_requested.emit()
				get_viewport().set_input_as_handled()
			elif _inside_camera_button(event.position, s):
				camera_toggle_requested.emit()
				get_viewport().set_input_as_handled()
			elif _inside_paint(event.position, s):
				var color_index := clampi(int((event.position.x - s.x * 0.32) / (s.x * 0.12)), 0, 2)
				var colors := [Color(0.82, 0.035, 0.07), Color(0.04, 0.12, 0.85), Color(0.035, 0.035, 0.04)]
				paint_requested.emit(colors[color_index])
				get_viewport().set_input_as_handled()
			elif event.position.x > s.x * 0.30 and event.position.y > 140.0 and event.position.y < s.y * 0.64 and _look_id == -1:
				_look_id = event.index
				get_viewport().set_input_as_handled()
		else:
			if event.index == _handbrake_id:
				_handbrake_id = -1
				handbrake_changed.emit(false)
				get_viewport().set_input_as_handled()
			if event.index == _look_id:
				_look_id = -1
				get_viewport().set_input_as_handled()
			if event.index == _stick_id:
				_stick_id = -1
				_stick_value = Vector2.ZERO
				_emit_controls()
				queue_redraw()
				get_viewport().set_input_as_handled()
			if event.index == _gas_id:
				_gas_id = -1
				_emit_controls()
				get_viewport().set_input_as_handled()
			if event.index == _brake_id:
				_brake_id = -1
				_emit_controls()
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == _stick_id:
			_update_stick(event.position, s)
			get_viewport().set_input_as_handled()
		elif event.index == _look_id:
			camera_dragged.emit(event.relative)
			get_viewport().set_input_as_handled()

func _inside_gas(p: Vector2, s: Vector2) -> bool:
	return p.x > s.x * 0.78 and p.y > s.y * 0.48

func _inside_brake(p: Vector2, s: Vector2) -> bool:
	return p.x > s.x * 0.55 and p.x <= s.x * 0.78 and p.y > s.y * 0.48

func _inside_exit(p: Vector2, s: Vector2) -> bool:
	return Rect2(s.x * 0.72, 12.0, s.x * 0.26, 54.0).has_point(p)

func _inside_paint(p: Vector2, s: Vector2) -> bool:
	return Rect2(s.x * 0.32, 12.0, s.x * 0.36, 54.0).has_point(p)

func _inside_camera_button(p: Vector2, s: Vector2) -> bool:
	return Rect2(s.x * 0.72, 76.0, s.x * 0.26, 54.0).has_point(p)

func _inside_handbrake(p: Vector2, s: Vector2) -> bool:
	return p.distance_to(Vector2(s.x * 0.68, s.y * 0.59)) < 43.0

func _update_stick(p: Vector2, s: Vector2) -> void:
	var center := Vector2(s.x * 0.17, s.y * 0.78)
	_stick_value = ((p - center) / 74.0).limit_length(1.0)
	_emit_controls()
	queue_redraw()

func _emit_controls() -> void:
	var throttle := 1.0 if _gas_id != -1 else (-1.0 if _brake_id != -1 else 0.0)
	controls_changed.emit(throttle, _stick_value.x)

func _draw() -> void:
	var s := get_viewport_rect().size
	draw_string(ThemeDB.fallback_font, Vector2(s.x * 0.43, 104.0), "%03d KM/H" % int(current_speed), HORIZONTAL_ALIGNMENT_CENTER, s.x * 0.14, 25, Color(0.95, 0.96, 1.0))
	var center := Vector2(s.x * 0.17, s.y * 0.78)
	draw_circle(center, 78.0, Color(0.025, 0.035, 0.045, 0.48))
	draw_arc(center, 75.0, 0.0, TAU, 56, Color(0.85, 0.88, 0.92, 0.7), 3.0)
	draw_circle(center + _stick_value * 54.0, 34.0, Color(0.86, 0.89, 0.94, 0.82))
	draw_arc(center + _stick_value * 54.0, 32.0, 0.0, TAU, 40, Color.WHITE, 2.0)
	_draw_pedal(Vector2(s.x * 0.89, s.y * 0.77), "ГАЗ", Color(0.72, 0.07, 0.055), _gas_id != -1)
	_draw_pedal(Vector2(s.x * 0.68, s.y * 0.77), "ТОРМОЗ", Color(0.10, 0.23, 0.48), _brake_id != -1)
	_draw_pedal(Vector2(s.x * 0.68, s.y * 0.59), "РУЧНИК", Color(0.45, 0.28, 0.06), _handbrake_id != -1)
	draw_rect(Rect2(s.x * 0.32, 12.0, s.x * 0.36, 54.0), Color(0.025, 0.035, 0.05, 0.82), true)
	draw_rect(Rect2(s.x * 0.32, 12.0, s.x * 0.36, 54.0), Color(0.8, 0.85, 0.9, 0.7), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(s.x * 0.335, 46.0), "ЦВЕТ: КРАСНЫЙ / СИНИЙ / ЧЁРНЫЙ", HORIZONTAL_ALIGNMENT_LEFT, s.x * 0.33, 14, Color.WHITE)
	draw_rect(Rect2(s.x * 0.72, 12.0, s.x * 0.26, 54.0), Color(0.65, 0.06, 0.06, 0.86), true)
	draw_rect(Rect2(s.x * 0.72, 12.0, s.x * 0.26, 54.0), Color(1.0, 0.75, 0.75, 0.7), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(s.x * 0.77, 46.0), "ВЫЙТИ ИЗ АВТО", HORIZONTAL_ALIGNMENT_CENTER, s.x * 0.16, 16, Color.WHITE)
	draw_rect(Rect2(s.x * 0.72, 76.0, s.x * 0.26, 54.0), Color(0.035, 0.18, 0.34, 0.90), true)
	draw_rect(Rect2(s.x * 0.72, 76.0, s.x * 0.26, 54.0), Color(0.55, 0.82, 1.0, 0.8), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(s.x * 0.77, 111.0), "КАМЕРА 1/3", HORIZONTAL_ALIGNMENT_CENTER, s.x * 0.16, 16, Color.WHITE)

func _draw_pedal(center: Vector2, label: String, color: Color, pressed: bool) -> void:
	var fill := color.lightened(0.25) if pressed else color
	draw_circle(center, 58.0, Color(0.015, 0.02, 0.03, 0.55))
	draw_circle(center, 51.0, fill)
	draw_arc(center, 50.0, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.78), 3.0)
	draw_string(ThemeDB.fallback_font, center + Vector2(-43.0, 7.0), label, HORIZONTAL_ALIGNMENT_CENTER, 86.0, 17, Color.WHITE)
