extends Control

const GAME_SCENE := "res://scenes/main.tscn"

var _modal: Panel
var _modal_title: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_create_interface()
	queue_redraw()

func _draw() -> void:
	var s := size
	if s.x <= 0.0 or s.y <= 0.0:
		s = get_viewport_rect().size
	# Sunset sky.
	for i in range(24):
		var t := float(i) / 23.0
		var color := Color(0.20, 0.055, 0.25).lerp(Color(1.0, 0.25, 0.055), t)
		draw_rect(Rect2(0.0, s.y * t, s.x, s.y / 24.0 + 2.0), color)
	# Glowing sun and water.
	draw_circle(Vector2(s.x * 0.22, s.y * 0.59), minf(s.x, s.y) * 0.105, Color(1.0, 0.78, 0.38, 0.98))
	draw_rect(Rect2(0.0, s.y * 0.63, s.x, s.y * 0.37), Color(0.12, 0.055, 0.16, 0.55))
	for i in range(16):
		var y := s.y * 0.66 + float(i) * s.y * 0.021
		draw_line(Vector2(0.0, y), Vector2(s.x * (0.18 + float(i % 4) * 0.035), y), Color(1.0, 0.48, 0.20, 0.42), 2.0)
	# Distant city skyline.
	for i in range(15):
		var x := s.x * (0.49 + float(i) * 0.037)
		var h := s.y * (0.13 + float((i * 7) % 9) * 0.025)
		var w := s.x * 0.027
		draw_rect(Rect2(x, s.y * 0.64 - h, w, h), Color(0.10, 0.055, 0.15, 0.88))
		for wy in range(3, 10):
			var yy := s.y * 0.64 - h + float(wy) * 10.0
			if yy < s.y * 0.64:
				draw_rect(Rect2(x + 5.0, yy, 3.0, 4.0), Color(1.0, 0.63, 0.28, 0.75))
	# Pier, supports and Ferris wheel.
	var pier_y := s.y * 0.68
	draw_line(Vector2(0.0, pier_y), Vector2(s.x * 0.48, pier_y), Color(0.10, 0.045, 0.09), 8.0)
	for i in range(12):
		var x := s.x * float(i) * 0.04
		draw_line(Vector2(x, pier_y), Vector2(x, pier_y + s.y * 0.12), Color(0.10, 0.045, 0.09), 5.0)
	var wheel_center := Vector2(s.x * 0.12, s.y * 0.53)
	var wheel_r := minf(s.x, s.y) * 0.10
	draw_arc(wheel_center, wheel_r, 0.0, TAU, 64, Color(0.13, 0.045, 0.10), 4.0)
	for i in range(12):
		var a := TAU * float(i) / 12.0
		draw_line(wheel_center, wheel_center + Vector2(cos(a), sin(a)) * wheel_r, Color(0.13, 0.045, 0.10), 2.0)
	# Palm silhouettes at the edges.
	for side in [-1.0, 1.0]:
		var base := Vector2(s.x * (0.025 if side < 0.0 else 0.96), s.y * 0.70)
		draw_line(base, base + Vector2(-side * 14.0, -s.y * 0.42), Color(0.055, 0.025, 0.07), 13.0)
		var crown := base + Vector2(-side * 14.0, -s.y * 0.42)
		for j in range(7):
			var a := PI * (0.12 + float(j) * 0.125) + (PI if side > 0.0 else 0.0)
			var tip := crown + Vector2(cos(a) * s.x * 0.13, sin(a) * s.y * 0.12)
			draw_line(crown, tip, Color(0.055, 0.025, 0.07), 7.0)
	# Dark glossy foreground.
	draw_rect(Rect2(0.0, s.y * 0.82, s.x, s.y * 0.18), Color(0.035, 0.025, 0.055, 0.74))
	for i in range(10):
		var x := s.x * float(i) / 10.0
		draw_line(Vector2(x, s.y * 0.91), Vector2(x + s.x * 0.07, s.y), Color(1.0, 0.30, 0.16, 0.13), 3.0)

func _create_interface() -> void:
	var title := Label.new()
	title.text = "♛  CROWN"
	title.position = Vector2(32.0, 30.0)
	title.size = Vector2(650.0, 150.0)
	title.add_theme_font_size_override("font_size", 86)
	title.add_theme_color_override("font_color", Color(1.0, 0.97, 0.94))
	title.add_theme_color_override("font_shadow_color", Color(0.12, 0.015, 0.10, 0.9))
	title.add_theme_constant_override("shadow_offset_x", 5)
	title.add_theme_constant_override("shadow_offset_y", 7)
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "RUSSIA 2"
	subtitle.position = Vector2(175.0, 142.0)
	subtitle.size = Vector2(450.0, 78.0)
	subtitle.add_theme_font_size_override("font_size", 54)
	subtitle.add_theme_color_override("font_color", Color(0.78, 0.20, 1.0))
	add_child(subtitle)

	var version := Label.new()
	version.text = "Crown Russia 2  |  v0.1\nДобро пожаловать на наш проект!"
	version.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	version.position = Vector2(24.0, -76.0)
	version.size = Vector2(420.0, 62.0)
	version.add_theme_font_size_override("font_size", 17)
	version.add_theme_color_override("font_color", Color(1.0, 0.94, 0.92))
	add_child(version)

	var play := Button.new()
	play.text = "▶  Играть"
	play.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	play.position = Vector2(-300.0, -112.0)
	play.size = Vector2(270.0, 82.0)
	play.add_theme_font_size_override("font_size", 31)
	_style_button(play, Color(0.86, 0.025, 0.07), Color(1.0, 0.25, 0.32))
	play.pressed.connect(_on_play_pressed)
	add_child(play)

	var nation := Button.new()
	nation.text = "🌍  CONTROL OF NATION"
	nation.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	nation.position = Vector2(-330.0, -198.0)
	nation.size = Vector2(300.0, 68.0)
	nation.add_theme_font_size_override("font_size", 22)
	_style_button(nation, Color(0.055, 0.20, 0.32), Color(0.95, 0.72, 0.25))
	nation.pressed.connect(_on_nation_pressed)
	add_child(nation)

	var settings := Button.new()
	settings.text = "⚙"
	settings.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	settings.position = Vector2(-205.0, 20.0)
	settings.size = Vector2(58.0, 58.0)
	settings.add_theme_font_size_override("font_size", 29)
	_style_button(settings, Color(0.055, 0.035, 0.09, 0.92), Color(0.55, 0.20, 0.95))
	settings.pressed.connect(func(): _show_modal("Настройки", "Настройки управления и графики появятся здесь."))
	add_child(settings)

	var stats := Button.new()
	stats.text = "▥"
	stats.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	stats.position = Vector2(-135.0, 20.0)
	stats.size = Vector2(58.0, 58.0)
	stats.add_theme_font_size_override("font_size", 29)
	_style_button(stats, Color(0.055, 0.035, 0.09, 0.92), Color(0.55, 0.20, 0.95))
	stats.pressed.connect(func(): _show_modal("Статистика", "CROWN RUSSIA 2\nВерсия 0.1\nИгровой мир: 3D"))
	add_child(stats)

	var exit := Button.new()
	exit.text = "↪"
	exit.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	exit.position = Vector2(-65.0, 20.0)
	exit.size = Vector2(58.0, 58.0)
	exit.add_theme_font_size_override("font_size", 29)
	_style_button(exit, Color(0.055, 0.035, 0.09, 0.92), Color(0.55, 0.20, 0.95))
	exit.pressed.connect(func(): get_tree().quit())
	add_child(exit)

func _style_button(button: Button, fill: Color, outline: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = fill
	normal.border_color = outline
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(18)
	normal.shadow_color = Color(1.0, 0.02, 0.12, 0.45)
	normal.shadow_size = 12
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lightened(0.16)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)

func _on_play_pressed() -> void:
	var result := get_tree().change_scene_to_file(GAME_SCENE)
	if result != OK:
		_show_modal("Ошибка запуска", "Не удалось открыть игровой мир. Код: %s" % result)


func _on_nation_pressed() -> void:
	var result := get_tree().change_scene_to_file("res://scenes/control_of_nation_3d.tscn")
	if result != OK:
		_show_modal("Ошибка запуска", "Не удалось открыть CONTROL OF NATION. Код: %s" % result)

func _show_modal(heading: String, message: String) -> void:
	if is_instance_valid(_modal):
		_modal.queue_free()
	_modal = Panel.new()
	_modal.set_anchors_preset(Control.PRESET_CENTER)
	_modal.position = Vector2(-220.0, -115.0)
	_modal.size = Vector2(440.0, 230.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.035, 0.09, 0.97)
	style.border_color = Color(0.65, 0.20, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	_modal.add_theme_stylebox_override("panel", style)
	add_child(_modal)
	_modal_title = Label.new()
	_modal_title.text = heading
	_modal_title.position = Vector2(24.0, 18.0)
	_modal_title.size = Vector2(390.0, 45.0)
	_modal_title.add_theme_font_size_override("font_size", 27)
	_modal.add_child(_modal_title)
	var body := Label.new()
	body.text = message
	body.position = Vector2(24.0, 75.0)
	body.size = Vector2(390.0, 75.0)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 18)
	_modal.add_child(body)
	var close := Button.new()
	close.text = "Закрыть"
	close.position = Vector2(260.0, 165.0)
	close.size = Vector2(150.0, 44.0)
	_style_button(close, Color(0.55, 0.06, 0.72), Color(0.85, 0.35, 1.0))
	close.pressed.connect(func(): _modal.queue_free())
	_modal.add_child(close)
