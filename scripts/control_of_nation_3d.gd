extends Node3D

const PLAYER_SCENE = preload("res://scenes/player/player.tscn")
const COUNTRIES = [
	{"name":"Россия","flag":"🇷🇺","color":Color("#c94e5b"),"money":50000000,"troops":350000,"strength":90000,"pos":Vector3(0,0,0)},
	{"name":"Финляндия","flag":"🇫🇮","color":Color("#75aeca"),"money":5000000,"troops":50000,"strength":20000,"pos":Vector3(-34,0,-28)},
	{"name":"Швеция","flag":"🇸🇪","color":Color("#d4b54e"),"money":7000000,"troops":70000,"strength":25000,"pos":Vector3(-60,0,-12)},
	{"name":"Германия","flag":"🇩🇪","color":Color("#58a987"),"money":12000000,"troops":100000,"strength":35000,"pos":Vector3(-32,0,35)},
	{"name":"Польша","flag":"🇵🇱","color":Color("#d98c99"),"money":8000000,"troops":75000,"strength":28000,"pos":Vector3(-8,0,25)},
	{"name":"Франция","flag":"🇫🇷","color":Color("#718fd2"),"money":16000000,"troops":130000,"strength":45000,"pos":Vector3(-66,0,60)},
	{"name":"Украина","flag":"🇺🇦","color":Color("#d4c15c"),"money":9000000,"troops":90000,"strength":30000,"pos":Vector3(18,0,35)},
	{"name":"США","flag":"🇺🇸","color":Color("#6488bd"),"money":45000000,"troops":300000,"strength":80000,"pos":Vector3(75,0,-12)},
	{"name":"Канада","flag":"🇨🇦","color":Color("#bf707a"),"money":30000000,"troops":220000,"strength":65000,"pos":Vector3(65,0,-55)},
	{"name":"Бразилия","flag":"🇧🇷","color":Color("#68a85e"),"money":18000000,"troops":160000,"strength":50000,"pos":Vector3(95,0,75)},
	{"name":"Китай","flag":"🇨🇳","color":Color("#ca6262"),"money":55000000,"troops":400000,"strength":100000,"pos":Vector3(85,0,20)},
	{"name":"Индия","flag":"🇮🇳","color":Color("#d9945d"),"money":22000000,"troops":190000,"strength":55000,"pos":Vector3(55,0,65)}
]
const RECRUIT_COST := 200000
const RECRUIT_POWER := 20000
const RECRUIT_COUNT := 10000

var player: CharacterBody3D
var selected_country := ""
var target_country := ""
var money := 0
var soldiers := 0
var strength := 0
var authority := 0
var game_live := false
var hud: CanvasLayer
var top_label: Label
var info_label: Label
var message_label: Label
var regions: Dictionary = {}
var bot_clock := 0.0
var resource_clock := 0.0
var bots: Array[Dictionary] = []

func _ready() -> void:
	_build_environment()
	_build_selection()

func _process(delta: float) -> void:
	if not game_live: return
	resource_clock += delta
	while resource_clock >= 1.0:
		resource_clock -= 1.0
		authority += 1
		strength += 100
		money += 2500 + _owned_count() * 900
	bot_clock += delta
	if bot_clock >= 10.0:
		bot_clock = 0.0
		_bot_turn()
	_update_hud()

func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#47749b")
	sm.sky_horizon_color = Color("#eaa06a")
	sky.sky_material = sm
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75,0.72,0.68)
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-25,0)
	sun.light_energy = 1.25
	add_child(sun)

func _build_selection() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-330,-280)
	panel.size = Vector2(660,560)
	hud.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var title := Label.new()
	title.text = "CONTROL OF NATION • ВЫБЕРИ СТРАНУ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",25)
	box.add_child(title)
	var hint := Label.new()
	hint.text = "Выбери государство, чтобы начать одиночную войну против ботов."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620,450)
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	scroll.add_child(grid)
	for c in COUNTRIES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(295,66)
		b.text = "%s  %s\n$%s  •  %s солдат" % [c.flag,c.name,_fmt(c.money),_fmt(c.troops)]
		b.pressed.connect(_start_game.bind(c.name))
		grid.add_child(b)

func _start_game(name: String) -> void:
	selected_country = name
	for c in COUNTRIES:
		var data: Dictionary = c.duplicate()
		data["owner"] = c.name
		data["troops"] = int(c.troops)
		data["money"] = int(c.money)
		bots.append(data)
		_create_region(data)
		if c.name == name:
			money = int(c.money)
			soldiers = int(c.troops)
			strength = int(c.strength)
			player = PLAYER_SCENE.instantiate()
			player.position = c.pos + Vector3(0,0.2,0)
			add_child(player)
			player.walk_speed = 7.0
			player.sprint_speed = 12.0
			player.find_child("MobileHUD",true,false).visible = true
	game_live = true
	_build_hud()
	_update_hud()

func _create_region(c: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name = "Region_" + str(c.name)
	body.position = c.pos
	var mesh := MeshInstance3D.new()
	var shape_mesh := CylinderMesh.new()
	shape_mesh.top_radius = 17.0
	shape_mesh.bottom_radius = 19.0
	shape_mesh.height = 0.45
	mesh.mesh = shape_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c.color
	mat.roughness = 0.9
	mat.metallic = 0.05
	mesh.material_override = mat
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 19.0
	cs.height = 1.0
	collision.shape = cs
	body.add_child(collision)
	var label := Label3D.new()
	label.text = str(c.flag) + " " + str(c.name)
	label.position = Vector3(0,1.4,0)
	label.font_size = 32
	label.outline_size = 8
	body.add_child(label)
	add_child(body)
	regions[c.name] = body

func _build_hud() -> void:
	for child in hud.get_children(): child.queue_free()
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 62
	hud.add_child(top)
	top_label = Label.new()
	top_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_label.add_theme_font_size_override("font_size",18)
	top.add_child(top_label)
	var info := PanelContainer.new()
	info.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	info.position = Vector2(12,-110)
	info.size = Vector2(390,96)
	hud.add_child(info)
	info_label = Label.new()
	info.add_child(info_label)
	var actions := VBoxContainer.new()
	actions.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.position = Vector2(-310,-190)
	actions.size = Vector2(300,170)
	hud.add_child(actions)
	var recruit := Button.new()
	recruit.text = "НАНЯТЬ 10 000 • $200 000 + 20 000 СИЛЫ"
	recruit.custom_minimum_size.y = 58
	recruit.pressed.connect(_recruit)
	actions.add_child(recruit)
	var attack := Button.new()
	attack.text = "АТАКОВАТЬ ЦЕЛЬ"
	attack.custom_minimum_size.y = 58
	attack.pressed.connect(_attack)
	actions.add_child(attack)
	message_label = Label.new()
	message_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	message_label.offset_top = 68
	message_label.offset_bottom = 112
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(message_label)
	var back := Button.new()
	back.text = "ВЫЙТИ"
	back.position = Vector2(12,75)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/launcher.tscn"))
	hud.add_child(back)

func _unhandled_input(event: InputEvent) -> void:
	if not game_live: return
	if event is InputEventScreenTouch and event.pressed:
		_select_region_from_screen(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select_region_from_screen(event.position)

func _select_region_from_screen(point: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null: return
	var origin := camera.project_ray_origin(point)
	var direction := camera.project_ray_normal(point)
	var query := PhysicsRayQueryParameters3D.create(origin,origin + direction * 500.0)
	query.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty(): return
	var node: Node = hit.collider
	while node != null and not str(node.name).begins_with("Region_"):
		node = node.get_parent()
	if node != null:
		target_country = str(node.name).trim_prefix("Region_")
		var data := _country_data(target_country)
		info_label.text = "%s %s\nВладелец: %s\nАрмия: %s" % [data.flag,data.name,data.owner,_fmt(data.troops)]
		message_label.text = "Цель выбрана: " + target_country

func _attack() -> void:
	var target := _country_data(target_country)
	if target.is_empty() or target_country == selected_country or target.owner == selected_country:
		message_label.text = "Выбери вражескую территорию касанием."
		return
	var distance := player.global_position.distance_to(regions[target_country].global_position)
	if distance > 25.0:
		message_label.text = "Подойди к территории врага ближе, затем атакуй."
		return
	if soldiers < 10000:
		message_label.text = "Недостаточно солдат."
		return
	var committed := int(soldiers * 0.65)
	if committed > int(target.troops):
		target.owner = selected_country
		target.troops = maxi(5000,int(target.troops)*0.2)
		bots[_bot_index(target_country)] = target
		soldiers -= committed
		money += int(target.money)*0.15
		_set_region_owner(target_country,selected_country)
		message_label.text = "ПОБЕДА! Захвачена территория: " + target_country
	else:
		soldiers -= int(committed*0.55)
		target.troops = maxi(5000,int(target.troops)-int(committed*0.35))
		message_label.text = "Атака отбита. Потери армии."
	_update_hud()

func _recruit() -> void:
	if money < RECRUIT_COST or strength < RECRUIT_POWER:
		message_label.text = "Нужно $200 000 и 20 000 силы."
		return
	money -= RECRUIT_COST
	strength -= RECRUIT_POWER
	soldiers += RECRUIT_COUNT
	message_label.text = "Нанято 10 000 солдат."
	_update_hud()

func _bot_turn() -> void:
	for bot in bots:
		if bot.owner == selected_country: continue
		bot.money += 100000
		bot.strength += 500
		if bot.money >= RECRUIT_COST and bot.strength >= RECRUIT_POWER:
			bot.money -= RECRUIT_COST
			bot.strength -= RECRUIT_POWER
			bot.troops += RECRUIT_COUNT
		bots[_bot_index(bot.name)] = bot
		if bot.troops > 120000:
			for other in bots:
				if other.owner == bot.name or other.owner == selected_country: continue
				if bot.pos.distance_to(other.pos) < 70.0 and bot.troops > other.troops * 1.4:
					other.owner = bot.name
					other.troops = maxi(5000,int(other.troops)*0.2)
					bots[_bot_index(other.name)] = other
					_set_region_owner(other.name,bot.name)
					break

func _set_region_owner(region_name: String, owner: String) -> void:
	var data := _country_data(region_name)
	if data.is_empty(): return
	var idx := _bot_index(region_name)
	bots[idx] = data
	var mesh := regions[region_name].get_node("MeshInstance3D") as MeshInstance3D
	var owner_idx := _bot_index(owner)
	if owner_idx >= 0:
		mesh.material_override = StandardMaterial3D.new()
		mesh.material_override.albedo_color = bots[owner_idx].color

func _country_data(n: String) -> Dictionary:
	for b in bots:
		if b.name == n: return b
	return {}

func _bot_index(n: String) -> int:
	for i in range(bots.size()):
		if bots[i].name == n: return i
	return -1

func _owned_count() -> int:
	var count := 0
	for b in bots:
		if b.owner == selected_country: count += 1
	return count

func _update_hud() -> void:
	if not is_instance_valid(top_label): return
	top_label.text = "🌍 %s     💰 $%s     🪖 %s     ⚡ %s     🏛 %s" % [selected_country,_fmt(money),_fmt(soldiers),_fmt(strength),_fmt(authority)]
	if is_instance_valid(info_label) and target_country == "":
		info_label.text = "Бегай по миру джойстиком. Подойди к вражеской территории, нажми на неё и атакуй."
	if is_instance_valid(info_label) and target_country != "":
		var t := _country_data(target_country)
		info_label.text = "%s %s\nВладелец: %s • Армия: %s" % [t.flag,t.name,t.owner,_fmt(t.troops)]

func _fmt(v: int) -> String:
	if v >= 1000000: return "%.1f млн" % (float(v)/1000000.0)
	return str(v)
