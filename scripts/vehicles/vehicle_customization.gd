extends RefCounted
class_name VehicleCustomization

var paint_color: Color = Color.WHITE
var wheel_style: String = "default"
var window_tint: float = 0.0
var engine_stage: int = 0
var suspension_height: float = 0.0
var turbo_enabled: bool = false

func to_dictionary() -> Dictionary:
	return {
		"paint_color": paint_color.to_html(true),
		"wheel_style": wheel_style,
		"window_tint": window_tint,
		"engine_stage": engine_stage,
		"suspension_height": suspension_height,
		"turbo_enabled": turbo_enabled
	}

func from_dictionary(data: Dictionary) -> void:
	paint_color = Color.from_string(str(data.get("paint_color", "#ffffff")), Color.WHITE)
	wheel_style = str(data.get("wheel_style", "default"))
	window_tint = clampf(float(data.get("window_tint", 0.0)), 0.0, 1.0)
	engine_stage = clampi(int(data.get("engine_stage", 0)), 0, 5)
	suspension_height = clampf(float(data.get("suspension_height", 0.0)), -0.2, 0.5)
	turbo_enabled = bool(data.get("turbo_enabled", false))
