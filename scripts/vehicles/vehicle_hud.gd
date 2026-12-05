extends CanvasLayer
class_name VehicleHUD

signal controls_changed(throttle: float, steering: float)
signal exit_requested
signal paint_requested(color: Color)

var throttle := 0.0
var steering := 0.0
var _held := {"gas": false, "reverse": false, "left": false, "right": false}

func _ready() -> void:
	var root := Control.new()
	root.name = "DrivingControls"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)

	# Large thumb controls: steering on the left, accelerator/reverse on the right.
	_add_hold_button(root, "◀", "left", false, 30.0, 138.0)
	_add_hold_button(root, "▶", "right", false, 150.0, 258.0)
	_add_hold_button(root, "ГАЗ", "gas", true, -258.0, -150.0)
	_add_hold_button(root, "НАЗАД", "reverse", true, -138.0, -30.0)

	var garage := HBoxContainer.new()
	garage.anchor_left = 0.5
	garage.anchor_right = 0.5
	garage.anchor_top = 0.0
	garage.anchor_bottom = 0.0
	garage.offset_left = -190.0
	garage.offset_right = 190.0
	garage.offset_top = 16.0
	garage.offset_bottom = 62.0
	garage.add_theme_constant_override("separation", 8)
	root.add_child(garage)
	_add_paint_button(garage, Color(0.82, 0.035, 0.07), "КРАСНЫЙ")
	_add_paint_button(garage, Color(0.04, 0.12, 0.85), "СИНИЙ")
	_add_paint_button(garage, Color(0.04, 0.04, 0.045), "ЧЁРНЫЙ")

	var exit_button := Button.new()
	exit_button.text = "ВЫЙТИ ИЗ АВТО"
	exit_button.custom_minimum_size = Vector2(150.0, 42.0)
	exit_button.anchor_left = 0.5
	exit_button.anchor_right = 0.5
	exit_button.anchor_top = 0.0
	exit_button.anchor_bottom = 0.0
	exit_button.offset_left = -75.0
	exit_button.offset_right = 75.0
	exit_button.offset_top = 70.0
	exit_button.offset_bottom = 112.0
	exit_button.pressed.connect(func(): exit_requested.emit())
	root.add_child(exit_button)

func _add_hold_button(parent: Control, caption: String, key: String, right_side: bool, left_offset: float, right_offset: float) -> void:
	var button := Button.new()
	button.text = caption
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.custom_minimum_size = Vector2(108.0, 104.0)
	button.offset_top = -132.0
	button.offset_bottom = -28.0
	if right_side:
		button.anchor_left = 1.0
		button.anchor_right = 1.0
	else:
		button.anchor_left = 0.0
		button.anchor_right = 0.0
	button.offset_left = left_offset
	button.offset_right = right_offset
	button.add_theme_font_size_override("font_size", 25 if caption.length() <= 2 else 19)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.055, 0.065, 0.08, 0.88)
	normal.border_color = Color(0.85, 0.88, 0.94, 0.85)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(20)
	button.add_theme_stylebox_override("normal", normal)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.72, 0.10, 0.08, 0.96)
	button.add_theme_stylebox_override("pressed", pressed)
	button.button_down.connect(func(): _set_control(key, true))
	button.button_up.connect(func(): _set_control(key, false))
	parent.add_child(button)

func _add_paint_button(parent: HBoxContainer, color: Color, caption: String) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(116.0, 42.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(func(): paint_requested.emit(color))
	parent.add_child(button)

func _set_control(key: String, pressed: bool) -> void:
	_held[key] = pressed
	throttle = (1.0 if _held["gas"] else 0.0) - (1.0 if _held["reverse"] else 0.0)
	steering = (1.0 if _held["right"] else 0.0) - (1.0 if _held["left"] else 0.0)
	controls_changed.emit(throttle, steering)
