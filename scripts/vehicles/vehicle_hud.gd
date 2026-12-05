extends CanvasLayer
class_name VehicleHUD

signal controls_changed(throttle: float, steering: float)
signal exit_requested
signal paint_requested(color: Color)

var throttle := 0.0
var steering := 0.0
var _buttons: Dictionary = {}

func _ready() -> void:
	var panel := PanelContainer.new()
	panel.name = "DrivingPanel"
	panel.anchor_left = 1.0
	panel.anchor_top = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -300.0
	panel.offset_top = -205.0
	panel.offset_right = -16.0
	panel.offset_bottom = -16.0
	add_child(panel)
	var layout := VBoxContainer.new()
	panel.add_child(layout)
	var title := Label.new()
	title.text = "CROWN • ГАРАЖ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(title)
	var row := HBoxContainer.new()
	layout.add_child(row)
	_add_hold_button(row, "◀", "left", -1.0)
	_add_hold_button(row, "▶", "right", 1.0)
	_add_hold_button(row, "ГАЗ", "gas", 1.0)
	_add_hold_button(row, "ТОРМОЗ", "brake", -1.0)
	var colors := HBoxContainer.new()
	layout.add_child(colors)
	_add_paint_button(colors, Color(0.82, 0.035, 0.07), "КРАСНЫЙ")
	_add_paint_button(colors, Color(0.04, 0.12, 0.85), "СИНИЙ")
	_add_paint_button(colors, Color(0.04, 0.04, 0.045), "ЧЁРНЫЙ")
	var exit_button := Button.new()
	exit_button.text = "ВЫЙТИ ИЗ МАШИНЫ"
	exit_button.custom_minimum_size.y = 42.0
	exit_button.pressed.connect(func(): exit_requested.emit())
	layout.add_child(exit_button)

func _add_hold_button(parent: HBoxContainer, caption: String, key: String, value: float) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(62.0, 54.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.button_down.connect(func(): _set_control(key, value))
	button.button_up.connect(func(): _set_control(key, 0.0))
	parent.add_child(button)
	_buttons[key] = button

func _add_paint_button(parent: HBoxContainer, color: Color, caption: String) -> void:
	var button := Button.new()
	button.text = caption
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 38.0
	button.pressed.connect(func(): paint_requested.emit(color))
	parent.add_child(button)

func _set_control(key: String, value: float) -> void:
	if key == "gas":
		throttle = value
	elif key == "brake":
		throttle = value
	elif key == "left":
		steering = value
	elif key == "right":
		steering = value
	controls_changed.emit(throttle, steering)
