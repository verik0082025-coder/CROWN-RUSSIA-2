extends Control

const MAP_RECT := Rect2(18.0, 112.0, 1244.0, 500.0)
const RECRUIT_SOLDIERS := 10000
const RECRUIT_MONEY := 200000
const RECRUIT_STRENGTH := 20000
const BOT_TICK := 8.0

var countries: Array[Dictionary] = []
var selected_country := ""
var target_country := ""
var game_started := false
var money := 0
var soldiers := 0
var strength := 0
var authority := 100
var game_day := 1
var game_month := 1
var game_year := 2028
var bot_timer := 0.0
var status_text := "Выбери страну, за которую будешь играть"
var hud_layer: CanvasLayer
var info_label: Label
var status_label: Label
var money_label: Label
var army_label: Label
var strength_label: Label
var authority_label: Label
var country_buttons: Array[Button] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_countries()
	_build_selection_ui()
	queue_redraw()

func _process(delta: float) -> void:
	if not game_started:
		return
	authority += int(floor(delta))
	# Accumulate fractional resource regeneration without losing sub-second time.
	strength += int(delta * 100.0)
	bot_timer += delta
	if bot_timer >= BOT_TICK:
		bot_timer = 0.0
		_bot_turn()
		_advance_date()
	_update_hud()
	queue_redraw()

func _build_countries() -> void:
	# Stylized, playable world map. Each polygon is a selectable sovereign territory.
	countries = [
		_country("Россия", "🇷🇺", Color("#d66d79"), 50000000, 350000, 90000, [1,2,3,4], [Vector2(0.58,0.12),Vector2(0.73,0.08),Vector2(0.90,0.16),Vector2(0.96,0.31),Vector2(0.87,0.43),Vector2(0.70,0.39),Vector2(0.62,0.30)]),
		_country("Финляндия", "🇫🇮", Color("#82b9d8"), 5000000, 50000, 20000, [0,2], [Vector2(0.57,0.10),Vector2(0.61,0.12),Vector2(0.62,0.23),Vector2(0.59,0.29),Vector2(0.55,0.22)]),
		_country("Швеция", "🇸🇪", Color("#e3c75e"), 7000000, 70000, 25000, [0,1,3], [Vector2(0.53,0.14),Vector2(0.56,0.12),Vector2(0.57,0.24),Vector2(0.55,0.32),Vector2(0.51,0.27)]),
		_country("Германия", "🇩🇪", Color("#6bb99a"), 12000000, 100000, 35000, [0,2,4,5,6], [Vector2(0.48,0.31),Vector2(0.52,0.29),Vector2(0.54,0.34),Vector2(0.52,0.40),Vector2(0.48,0.39),Vector2(0.46,0.35)]),
		_country("Польша", "🇵🇱", Color("#e7a5a9"), 8000000, 75000, 28000, [0,3,5], [Vector2(0.53,0.32),Vector2(0.58,0.31),Vector2(0.59,0.37),Vector2(0.55,0.41),Vector2(0.52,0.38)]),
		_country("Франция", "🇫🇷", Color("#7d9de0"), 16000000, 130000, 45000, [3,4,6,7], [Vector2(0.43,0.39),Vector2(0.48,0.38),Vector2(0.49,0.44),Vector2(0.46,0.49),Vector2(0.41,0.46)]),
		_country("Украина", "🇺🇦", Color("#e7d36b"), 9000000, 90000, 30000, [0,3,4,7], [Vector2(0.57,0.39),Vector2(0.64,0.37),Vector2(0.67,0.43),Vector2(0.62,0.48),Vector2(0.56,0.46)]),
		_country("Испания", "🇪🇸", Color("#dc985c"), 11000000, 95000, 32000, [5,6], [Vector2(0.38,0.49),Vector2(0.44,0.48),Vector2(0.46,0.53),Vector2(0.42,0.57),Vector2(0.37,0.54)]),
		_country("США", "🇺🇸", Color("#6d91c9"), 45000000, 300000, 80000, [9,10], [Vector2(0.13,0.30),Vector2(0.25,0.27),Vector2(0.32,0.34),Vector2(0.29,0.45),Vector2(0.20,0.48),Vector2(0.12,0.41)]),
		_country("Канада", "🇨🇦", Color("#cf7e83"), 30000000, 220000, 65000, [8], [Vector2(0.12,0.17),Vector2(0.26,0.13),Vector2(0.35,0.20),Vector2(0.32,0.29),Vector2(0.23,0.31),Vector2(0.13,0.27)]),
		_country("Мексика", "🇲🇽", Color("#71b88b"), 9000000, 85000, 28000, [8,11], [Vector2(0.22,0.48),Vector2(0.29,0.45),Vector2(0.33,0.51),Vector2(0.31,0.59),Vector2(0.27,0.56)]),
		_country("Бразилия", "🇧🇷", Color("#79b56b"), 18000000, 160000, 50000, [10,12], [Vector2(0.29,0.60),Vector2(0.37,0.57),Vector2(0.42,0.64),Vector2(0.39,0.76),Vector2(0.34,0.80),Vector2(0.29,0.71)]),
		_country("Аргентина", "🇦🇷", Color("#8ab9d6"), 7000000, 65000, 22000, [11], [Vector2(0.37,0.77),Vector2(0.41,0.75),Vector2(0.40,0.87),Vector2(0.37,0.94),Vector2(0.35,0.86)]),
		_country("Египет", "🇪🇬", Color("#d5b66b"), 6000000, 60000, 20000, [14,15], [Vector2(0.52,0.53),Vector2(0.57,0.52),Vector2(0.59,0.58),Vector2(0.54,0.61)]),
		_country("Турция", "🇹🇷", Color("#d36d70"), 9000000, 85000, 28000, [6,13,15,16], [Vector2(0.57,0.47),Vector2(0.64,0.47),Vector2(0.67,0.51),Vector2(0.61,0.55),Vector2(0.56,0.52)]),
		_country("Саудовская Аравия", "🇸🇦", Color("#77a66c"), 8000000, 70000, 25000, [13,14,16], [Vector2(0.58,0.57),Vector2(0.65,0.55),Vector2(0.68,0.63),Vector2(0.63,0.69),Vector2(0.57,0.65)]),
		_country("Индия", "🇮🇳", Color("#e0a36d"), 22000000, 190000, 55000, [14,15,17], [Vector2(0.68,0.50),Vector2(0.74,0.51),Vector2(0.77,0.61),Vector2(0.73,0.71),Vector2(0.69,0.64),Vector2(0.66,0.56)]),
		_country("Китай", "🇨🇳", Color("#d87878"), 55000000, 400000, 100000, [0,16], [Vector2(0.75,0.37),Vector2(0.86,0.37),Vector2(0.90,0.47),Vector2(0.85,0.57),Vector2(0.77,0.56),Vector2(0.73,0.48)]),
		_country("Япония", "🇯🇵", Color("#e7e7e7"), 14000000, 120000, 40000, [17], [Vector2(0.91,0.48),Vector2(0.93,0.51),Vector2(0.92,0.59),Vector2(0.90,0.56)])
	]

func _country(n: String, f: String, c: Color, cash: int, troops: int, might: int, links: Array, polygon: Array) -> Dictionary:
	return {"name":n,"flag":f,"color":c,"money":cash,"soldiers":troops,"strength":might,"neighbors":links,"poly":polygon,"owner":n,"is_player":false,"authority":100}

func _build_selection_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#101827")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var title := Label.new()
	title.text = "CONTROL OF NATION"
	title.position = Vector2(30, 24)
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color("#f1c96a"))
	add_child(title)
	var hint := Label.new()
	hint.text = "Выбери государство. Большие страны начинают с более сильной экономикой и армией."
	hint.position = Vector2(34, 86)
	hint.size = Vector2(1180, 40)
	hint.add_theme_font_size_override("font_size", 18)
	add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(28, 145)
	scroll.size = Vector2(1220, 480)
	add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
	for country in countries:
		var button := Button.new()
		button.custom_minimum_size = Vector2(380, 72)
		button.text = "%s  %s\n$%s  •  %s солдат" % [country.flag,country.name,_format_number(country.money),_format_number(country.soldiers)]
		button.add_theme_font_size_override("font_size", 19)
		button.pressed.connect(_start_game.bind(country.name))
		grid.add_child(button)

func _start_game(country_name: String) -> void:
	selected_country = country_name
	for country in countries:
		country.is_player = country.name == selected_country
		country.owner = country.name
		if country.is_player:
			money = country.money
			soldiers = country.soldiers
			strength = country.strength
			authority = 100
	game_started = true
	for child in get_children():
		child.queue_free()
	_build_game_ui()
	queue_redraw()

func _build_game_ui() -> void:
	var top := PanelContainer.new()
	top.position = Vector2(12, 10)
	top.size = Vector2(1256, 82)
	add_child(top)
	var row := HBoxContainer.new()
	top.add_child(row)
	money_label = _resource_label("💰 $0")
	army_label = _resource_label("🪖 0")
	strength_label = _resource_label("⚡ 0")
	authority_label = _resource_label("🏛 0")
	row.add_child(money_label)
	row.add_child(army_label)
	row.add_child(strength_label)
	row.add_child(authority_label)
	var date_label := _resource_label("День 1 • 2028")
	date_label.name = "DateLabel"
	row.add_child(date_label)
	var info_panel := PanelContainer.new()
	info_panel.position = Vector2(18, 620)
	info_panel.size = Vector2(790, 86)
	add_child(info_panel)
	info_label = Label.new()
	info_label.text = "Выбрана страна: " + selected_country
	info_label.add_theme_font_size_override("font_size", 18)
	info_panel.add_child(info_label)
	var actions := VBoxContainer.new()
	actions.position = Vector2(830, 610)
	actions.size = Vector2(430, 105)
	add_child(actions)
	var recruit := Button.new()
	recruit.text = "НАНЯТЬ 10 000 СОЛДАТ  •  $200 000 + 20 000 СИЛЫ"
	recruit.custom_minimum_size = Vector2(420, 46)
	recruit.pressed.connect(_recruit)
	actions.add_child(recruit)
	var attack := Button.new()
	attack.text = "АТАКОВАТЬ ВЫБРАННУЮ СТРАНУ"
	attack.custom_minimum_size = Vector2(420, 46)
	attack.pressed.connect(_attack_selected)
	actions.add_child(attack)
	status_label = Label.new()
	status_label.position = Vector2(18, 96)
	status_label.size = Vector2(1200, 28)
	status_label.add_theme_color_override("font_color", Color("#ffe28a"))
	status_label.add_theme_font_size_override("font_size", 18)
	add_child(status_label)
	_update_hud()

func _resource_label(text_value: String) -> Label:
	var label := Label.new()
	label.text = text_value
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 19)
	return label

func _update_hud() -> void:
	if not is_instance_valid(money_label):
		return
	money_label.text = "💰 $%s" % _format_number(money)
	army_label.text = "🪖 %s" % _format_number(soldiers)
	strength_label.text = "⚡ %s" % _format_number(strength)
	authority_label.text = "🏛 %s" % _format_number(authority)
	status_label.text = status_text
	if is_instance_valid(info_label):
		var target := _find_country(target_country)
		if target.is_empty():
			info_label.text = "Твоя страна: %s  •  Выбери соседнюю страну на карте для атаки" % selected_country
		else:
			info_label.text = "%s %s  •  Армия: %s  •  Владелец: %s" % [target.flag,target.name,_format_number(target.soldiers),target.owner]

func _draw() -> void:
	if not game_started:
		return
	var rect := Rect2(18, 118, size.x - 36, size.y - 220)
	draw_rect(rect, Color("#142b45"))
	# Ocean grid and latitude lines.
	for i in range(1, 8):
		var y := rect.position.y + rect.size.y * float(i) / 8.0
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(0.35,0.55,0.72,0.16), 1.0)
	for i in range(1, 12):
		var x := rect.position.x + rect.size.x * float(i) / 12.0
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Color(0.35,0.55,0.72,0.16), 1.0)
	for country in countries:
		var points := PackedVector2Array()
		for p in country.poly:
			points.append(rect.position + Vector2(p.x * rect.size.x, p.y * rect.size.y))
		var fill: Color = country.color
		if country.owner != country.name:
			fill = _owner_color(country.owner)
		draw_colored_polygon(points, fill)
		draw_polyline(points + PackedVector2Array([points[0]]), Color("#17202d"), 2.0, true)
		var center := Vector2.ZERO
		for p in points:
			center += p
		center /= float(points.size())
		var marker: String = str(country.flag) + " " + str(country.name)
		draw_string(ThemeDB.fallback_font, center + Vector2(-30, 4), marker, HORIZONTAL_ALIGNMENT_LEFT, 130, 12, Color("#10151d"))
		if country.name == selected_country:
			draw_arc(center, 20.0, 0.0, TAU, 32, Color("#fff1a8"), 3.0)

func _gui_input(event: InputEvent) -> void:
	if not game_started or not (event is InputEventMouseButton or event is InputEventScreenTouch):
		return
	var pressed := false
	var point := Vector2.ZERO
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = true
		point = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pressed = true
		point = event.position
	if not pressed:
		return
	var rect := Rect2(18, 118, size.x - 36, size.y - 220)
	if not rect.has_point(point):
		return
	var local := (point - rect.position) / rect.size
	var hit := ""
	for country in countries:
		if Geometry2D.is_point_in_polygon(local, PackedVector2Array(country.poly)):
			hit = country.name
			break
	if hit != "":
		var chosen := _find_country(hit)
		if chosen.is_empty():
			return
		if chosen.owner == selected_country:
			target_country = hit
		else:
			target_country = hit
		_update_hud()
		accept_event()

func _recruit() -> void:
	if money < RECRUIT_MONEY or strength < RECRUIT_STRENGTH:
		status_text = "Недостаточно денег или силы для найма."
		return
	money -= RECRUIT_MONEY
	strength -= RECRUIT_STRENGTH
	soldiers += RECRUIT_SOLDIERS
	status_text = "Нанято 10 000 солдат."
	_update_hud()

func _attack_selected() -> void:
	var target := _find_country(target_country)
	if target.is_empty() or target.owner == selected_country:
		status_text = "Сначала выбери вражескую страну на карте."
		return
	var my_index := _country_index(selected_country)
	var target_index := _country_index(target_country)
	if my_index < 0 or target_index < 0 or not countries[my_index].neighbors.has(target_index):
		status_text = "Можно атаковать только соседнюю страну."
		return
	if soldiers < 10000:
		status_text = "Нужно минимум 10 000 солдат для атаки."
		return
	var defense := int(target.soldiers)
	var committed := int(soldiers * 0.65)
	if committed > defense:
		target.owner = selected_country
		target.soldiers = maxi(5000, int(defense * 0.2))
		soldiers -= committed
		money += int(target.money * 0.15)
		status_text = "ПОБЕДА! %s захвачена. Получена часть её казны." % target.name
	else:
		soldiers -= int(committed * 0.55)
		target.soldiers = maxi(5000, defense - int(committed * 0.35))
		status_text = "Атака отбита! Армия понесла потери."
	_check_victory()
	_update_hud()
	queue_redraw()

func _bot_turn() -> void:
	for i in range(countries.size()):
		var bot: Dictionary = countries[i]
		if bot.owner != bot.name or bot.is_player:
			continue
		bot.money += 90000
		bot.strength += 500
		if int(bot.money) >= RECRUIT_MONEY and int(bot.strength) >= RECRUIT_STRENGTH:
			bot.money -= RECRUIT_MONEY
			bot.strength -= RECRUIT_STRENGTH
			bot.soldiers += RECRUIT_SOLDIERS
		if int(bot.soldiers) > 90000:
			var possible: Array = bot.neighbors
			possible.shuffle()
			for neighbor_index in possible:
				var enemy: Dictionary = countries[int(neighbor_index)]
				if enemy.owner == bot.name or enemy.owner == selected_country:
					continue
				if int(bot.soldiers * 0.6) > int(enemy.soldiers):
					enemy.owner = bot.name
					enemy.soldiers = maxi(5000, int(enemy.soldiers * 0.2))
					bot.soldiers -= int(bot.soldiers * 0.6)
					break
		countries[i] = bot

func _advance_date() -> void:
	game_day += 1
	if game_day > 30:
		game_day = 1
		game_month += 1
	if game_month > 12:
		game_month = 1
		game_year += 1
	var date := find_child("DateLabel", true, false)
	if date is Label:
		date.text = "📅 %02d.%02d.%d" % [game_day,game_month,game_year]

func _check_victory() -> void:
	var remaining := 0
	for country in countries:
		if country.owner != selected_country:
			remaining += 1
	if remaining == 0:
		status_text = "ПОБЕДА! Ты объединил весь мир под своим флагом."

func _owner_color(owner_name: String) -> Color:
	var index := _country_index(owner_name)
	if index >= 0:
		return countries[index].color
	return Color("#777777")

func _find_country(country_name: String) -> Dictionary:
	for country in countries:
		if country.name == country_name:
			return country
	return {}

func _country_index(country_name: String) -> int:
	for i in range(countries.size()):
		if countries[i].name == country_name:
			return i
	return -1

func _format_number(value: int) -> String:
	if value >= 1000000:
		return "%.1f млн" % (float(value) / 1000000.0)
	return "%s" % value
