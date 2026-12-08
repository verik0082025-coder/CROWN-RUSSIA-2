extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const VEHICLE_SCRIPT = preload("res://scripts/vehicles/vehicle_controller.gd")
const VEHICLE_HUD_SCRIPT = preload("res://scripts/vehicles/vehicle_hud.gd")

var demo_vehicle
var selected_vehicle_id := "bmw"
var vehicle_hud: Control
var world_environment: WorldEnvironment
var sun_light: DirectionalLight3D
var graphics_panel: PanelContainer
var graphics_far_distance := 350.0
var grass_locations: Array[Vector3] = []
var grass_field: MultiMeshInstance3D
var cloud_layer: MeshInstance3D
var grass_shader_material: ShaderMaterial
var cloud_shader_material: ShaderMaterial
var ocean_shader_material: ShaderMaterial
var river_shader_material: ShaderMaterial
var wet_road_shader_material: ShaderMaterial
var shader_environment: Environment
var grass_wind_enabled := true
var player_ref: CharacterBody3D
var tablet_panel: PanelContainer
var balance_label: Label
var balance_hud_label: Label
var player_balance := 250000
var owned_businesses: Dictionary = {}
var business_income_timer: Timer
var enter_vehicle_button: Button
var builder_active := false
var placed_objects: Array[Node3D] = []
var builder_kind := "road"

func _process(_delta: float) -> void:
	if is_instance_valid(vehicle_hud) and vehicle_hud.visible and is_instance_valid(demo_vehicle):
		vehicle_hud.set_speedometer(demo_vehicle.speed)

func _ready() -> void:
	# Finish the first frame before starting city generation. The old code
	# generated the entire city synchronously inside _ready(), blocking Android.
	_build_environment()
	_initialize_shader_materials()
	_create_cloud_layer()
	var player := PLAYER_SCENE.instantiate() as CharacterBody3D
	player.position = Vector3(0.0, 1.2, 8.0)
	add_child(player)
	player_ref = player
	_ensure_game_camera(player)
	_create_graphics_menu()
	_create_river(player)
	_create_tablet()
	_load_player_data()
	_update_balance_ui()
	_start_business_income()
	await get_tree().process_frame
	await _build_city()

func _ensure_game_camera(player: Node) -> void:
	var player_camera := player.find_child("Camera3D", true, false) as Camera3D
	if player_camera == null:
		# Emergency third-person camera: prevents a blank clear-colour screen
		# if the player controller fails before creating its own camera.
		var pivot := Node3D.new()
		pivot.name = "EmergencyCameraPivot"
		pivot.position = Vector3(0.0, 1.65, 0.0)
		player.add_child(pivot)
		player_camera = Camera3D.new()
		player_camera.name = "EmergencyCamera3D"
		player_camera.position = Vector3(0.0, 0.65, 5.6)
		pivot.add_child(player_camera)
		player_camera.look_at(player_camera.global_position + Vector3(0.0, -0.8, -10.0))
	player_camera.near = 0.05
	player_camera.far = 800.0
	player_camera.current = true
	player_camera.make_current()

func _spawn_demo_vehicle(vehicle_id: String = "bmw") -> void:
	var selected_model := _load_vehicle_model(vehicle_id)
	if selected_model == null:
		return

	selected_vehicle_id = vehicle_id
	# Restore full-sized vehicle proportions: enlarge both imported car models by 25%.
	var model_scale := 1.8125 if vehicle_id == "bugatti" else 0.3125
	var spawn_position := Vector3(player_ref.global_position.x + 4.0, 0.02, player_ref.global_position.z + 2.0)

	if demo_vehicle != null and is_instance_valid(demo_vehicle):
		demo_vehicle.global_position = spawn_position
		demo_vehicle.velocity = Vector3.ZERO
		demo_vehicle.speed = 0.0
		demo_vehicle.set_model(selected_model, model_scale, vehicle_id == "bmw")
		_configure_vehicle_for_id(vehicle_id)
		return

	demo_vehicle = VEHICLE_SCRIPT.new()
	demo_vehicle.name = "CrownDemoVehicle"
	demo_vehicle.position = spawn_position
	add_child(demo_vehicle)
	demo_vehicle.set_model(selected_model, model_scale, vehicle_id == "bmw")
	_configure_vehicle_for_id(vehicle_id)

	vehicle_hud = VEHICLE_HUD_SCRIPT.new()
	var vehicle_layer := CanvasLayer.new()
	vehicle_layer.name = "VehicleControlsLayer"
	add_child(vehicle_layer)
	vehicle_layer.add_child(vehicle_hud)
	vehicle_hud.visible = false
	vehicle_hud.set_process_input(false)
	vehicle_hud.controls_changed.connect(_on_vehicle_controls)
	vehicle_hud.exit_requested.connect(_exit_vehicle)
	vehicle_hud.paint_requested.connect(_on_vehicle_paint)
	vehicle_hud.camera_toggle_requested.connect(_toggle_vehicle_camera)
	vehicle_hud.camera_dragged.connect(_drag_vehicle_camera)
	vehicle_hud.handbrake_changed.connect(_set_vehicle_handbrake)
	var enter_button := Button.new()
	enter_vehicle_button = enter_button
	enter_button.text = "СЕСТЬ В АВТО"
	enter_button.custom_minimum_size = Vector2(150.0, 48.0)
	enter_button.anchor_left = 1.0
	enter_button.anchor_right = 1.0
	enter_button.anchor_top = 1.0
	enter_button.anchor_bottom = 1.0
	enter_button.offset_left = -174.0
	enter_button.offset_right = -16.0
	enter_button.offset_top = -270.0
	enter_button.offset_bottom = -218.0
	var enter_layer := CanvasLayer.new()
	enter_layer.name = "VehicleEnterLayer"
	add_child(enter_layer)
	enter_layer.add_child(enter_button)
	enter_button.pressed.connect(_enter_vehicle)


func _configure_vehicle_for_id(vehicle_id: String) -> void:
	demo_vehicle.set_vehicle_profile(vehicle_id)
	if vehicle_id == "bugatti":
		demo_vehicle.max_speed = 90.0
		demo_vehicle.acceleration = 42.0
		demo_vehicle.reverse_speed = 19.0
		demo_vehicle.steering_speed = 1.62
		demo_vehicle.drag = 4.0
	else:
		demo_vehicle.max_speed = 56.0
		demo_vehicle.acceleration = 30.0
		demo_vehicle.reverse_speed = 15.0
		demo_vehicle.steering_speed = 1.95
		demo_vehicle.drag = 5.0

	if is_instance_valid(demo_vehicle.body_collision):
		var collision_shape: Shape3D = demo_vehicle.body_collision.shape
		if collision_shape is BoxShape3D:
			collision_shape.size = Vector3(2.22, 1.0, 4.65) if vehicle_id == "bugatti" else Vector3(2.05, 1.0, 4.55)


func _load_vehicle_model(vehicle_id: String) -> Node3D:
	var model_path := "res://mods/vehicles/bmw_m5_cs_f90.glb"
	if vehicle_id == "bugatti":
		model_path = "res://mods/vehicles/bugatti_chiron.glb"
		if not ResourceLoader.exists(model_path):
			model_path = "res://mods/vehicles/free_bugatti_chiron.glb"
	if ResourceLoader.exists(model_path):
		var resource: Resource = load(model_path)
		if resource is PackedScene:
			return (resource as PackedScene).instantiate() as Node3D
		push_warning("CROWN: vehicle model resource is not a PackedScene: " + model_path)
		return null
	if vehicle_id == "bugatti":
		push_warning("CROWN: Bugatti model missing. Add mods/vehicles/bugatti_chiron.glb or mods/vehicles/free_bugatti_chiron.glb")
		return null
	var catalog: Array[Dictionary] = ModManager.get_vehicle_catalog()
	if not catalog.is_empty():
		return ModManager.load_vehicle_model(catalog[0])
	return null

func _enter_vehicle() -> void:
	if demo_vehicle == null:
		return
	if is_instance_valid(enter_vehicle_button):
		enter_vehicle_button.visible = false
	demo_vehicle.set_active(true)
	vehicle_hud.visible = true
	vehicle_hud.set_process_input(true)
	for child in get_children():
		if child is CharacterBody3D and child != demo_vehicle:
			child.set_physics_process(false)
			var player_camera := child.find_child("Camera3D", true, false)
			if player_camera is Camera3D:
				player_camera.current = false
			var player_hud := child.find_child("MobileHUD", true, false)
			if player_hud is Control:
				player_hud.visible = false
				player_hud.set_process_input(false)

func _exit_vehicle() -> void:
	if demo_vehicle == null:
		return
	if is_instance_valid(enter_vehicle_button):
		enter_vehicle_button.visible = true
	demo_vehicle.set_active(false)
	vehicle_hud.visible = false
	vehicle_hud.set_process_input(false)
	for child in get_children():
		if child is CharacterBody3D and child != demo_vehicle:
			child.global_position = Vector3(demo_vehicle.global_position.x + 3.0, 1.2, demo_vehicle.global_position.z)
			child.set_physics_process(true)
			var player_camera := child.find_child("Camera3D", true, false)
			if player_camera is Camera3D:
				player_camera.current = true
			var player_hud := child.find_child("MobileHUD", true, false)
			if player_hud is Control:
				player_hud.visible = true
				player_hud.set_process_input(true)

func _on_vehicle_controls(throttle: float, steering: float) -> void:
	if demo_vehicle != null:
		demo_vehicle.set_controls(throttle, steering)

func _on_vehicle_paint(color: Color) -> void:
	if demo_vehicle != null:
		demo_vehicle.set_paint(color)

func _toggle_vehicle_camera() -> void:
	if demo_vehicle != null:
		demo_vehicle.toggle_camera()

func _drag_vehicle_camera(delta: Vector2) -> void:
	if demo_vehicle != null:
		demo_vehicle.drag_camera(delta)

func _set_vehicle_handbrake(pressed: bool) -> void:
	if demo_vehicle != null:
		demo_vehicle.set_handbrake(pressed)

func _unhandled_input(event: InputEvent) -> void:
	if not builder_active:
		return
	var screen_position := Vector2.ZERO
	var pressed := false
	if event is InputEventScreenTouch and event.pressed:
		screen_position = event.position
		pressed = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		screen_position = event.position
		pressed = true
	if pressed and screen_position.y > 130.0:
		_place_builder_object(screen_position)
		get_viewport().set_input_as_handled()

func _open_builder() -> void:
	builder_active = true
	var box := _clear_tablet()
	var title := Label.new()
	title.text = "РЕЖИМ СТРОИТЕЛЬСТВА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	_add_tablet_button(box, "ДОРОГА", func():
		builder_kind = "road"
		tablet_panel.visible = false
	)
	_add_tablet_button(box, "ДОМ", func():
		builder_kind = "house"
		tablet_panel.visible = false
	)
	_add_tablet_button(box, "УДАЛИТЬ ПОСЛЕДНЕЕ", _remove_last_built)
	_add_tablet_button(box, "ВЫЙТИ ИЗ СТРОЙКИ", func():
		builder_active = false
		_build_tablet_home()
	)
	var hint := Label.new()
	hint.text = "Выбери объект и нажми на свободное место карты"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)

func _place_builder_object(screen_position: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	if absf(direction.y) < 0.001:
		return
	var distance := -origin.y / direction.y
	if distance < 0.0 or distance > 250.0:
		return
	var hit := origin + direction * distance
	var snapped := Vector3(round(hit.x / 2.0) * 2.0, 0.0, round(hit.z / 2.0) * 2.0)
	var item := StaticBody3D.new()
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var material := StandardMaterial3D.new()
	if builder_kind == "road":
		mesh.size = Vector3(12.0, 0.14, 12.0)
		material.albedo_color = Color(0.075, 0.082, 0.09)
		item.name = "PlayerBuiltRoad"
		item.position = snapped + Vector3(0.0, 0.08, 0.0)
	else:
		mesh.size = Vector3(8.0, 8.0, 8.0)
		material.albedo_color = Color(0.58, 0.52, 0.43)
		item.name = "PlayerBuiltHouse"
		item.position = snapped + Vector3(0.0, 4.0, 0.0)
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	item.add_child(mesh_instance)
	if builder_kind == "house":
		var window_material := StandardMaterial3D.new()
		window_material.albedo_color = Color(1.0, 0.72, 0.34)
		window_material.emission_enabled = true
		window_material.emission = Color(1.0, 0.48, 0.12)
		for wx in [-2.0, 2.0]:
			var window := MeshInstance3D.new()
			var window_mesh := BoxMesh.new()
			window_mesh.size = Vector3(1.35, 1.4, 0.12)
			window.mesh = window_mesh
			window.material_override = window_material
			window.position = Vector3(wx, 1.5, -4.06)
			item.add_child(window)
		var door := MeshInstance3D.new()
		var door_mesh := BoxMesh.new()
		door_mesh.size = Vector3(1.25, 2.8, 0.14)
		door.mesh = door_mesh
		var door_material := StandardMaterial3D.new()
		door_material.albedo_color = Color(0.20, 0.11, 0.07)
		door.material_override = door_material
		door.position = Vector3(0.0, -2.55, -4.08)
		item.add_child(door)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collision.shape = shape
	item.add_child(collision)
	add_child(item)
	placed_objects.append(item)

func _remove_last_built() -> void:
	if placed_objects.is_empty():
		return
	var item: Node3D = placed_objects.pop_back()
	if is_instance_valid(item):
		item.queue_free()


func _create_tablet() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var open := Button.new()
	open.text = "ПЛАНШЕТ"
	open.anchor_left = 0.0
	open.anchor_right = 0.0
	open.offset_left = 150.0
	open.offset_right = 310.0
	open.offset_top = 18.0
	open.offset_bottom = 68.0
	layer.add_child(open)
	balance_hud_label = Label.new()
	balance_hud_label.anchor_left = 0.5
	balance_hud_label.anchor_right = 0.5
	balance_hud_label.offset_left = -115.0
	balance_hud_label.offset_right = 115.0
	balance_hud_label.offset_top = 18.0
	balance_hud_label.offset_bottom = 54.0
	balance_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	balance_hud_label.add_theme_font_size_override("font_size", 21)
	layer.add_child(balance_hud_label)
	tablet_panel = PanelContainer.new()
	tablet_panel.anchor_left = 0.5
	tablet_panel.anchor_right = 0.5
	tablet_panel.anchor_top = 0.5
	tablet_panel.anchor_bottom = 0.5
	tablet_panel.offset_left = -230.0
	tablet_panel.offset_right = 230.0
	tablet_panel.offset_top = -190.0
	tablet_panel.offset_bottom = 190.0
	tablet_panel.visible = false
	layer.add_child(tablet_panel)
	open.pressed.connect(_toggle_tablet)
	_build_tablet_home()

func _toggle_tablet() -> void:
	tablet_panel.visible = not tablet_panel.visible
	if is_instance_valid(player_ref):
		var hud := player_ref.find_child("MobileHUD", true, false)
		if hud is Control:
			hud.set_process_input(not tablet_panel.visible)
			hud.visible = not tablet_panel.visible

func _clear_tablet() -> VBoxContainer:
	for child in tablet_panel.get_children():
		child.queue_free()
	var box := VBoxContainer.new()
	tablet_panel.add_child(box)
	return box

func _build_tablet_home() -> void:
	var box := _clear_tablet()
	var title := Label.new()
	title.text = "CROWN OS  •  ПЛАНШЕТ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	box.add_child(title)
	balance_label = Label.new()
	balance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(balance_label)
	_add_tablet_button(box, "ГАРАЖ • BMW M5 CS", func(): _tablet_select_vehicle("bmw"))
	_add_tablet_button(box, "ГАРАЖ • BUGATTI CHIRON", func(): _tablet_select_vehicle("bugatti"))
	_add_tablet_button(box, "БИЗНЕСЫ", _open_businesses)
	_add_tablet_button(box, "СТРОИТЕЛЬСТВО", _open_builder)
	_add_tablet_button(box, "ПРОФИЛЬ", _open_profile)
	_add_tablet_button(box, "ЗАКРЫТЬ", func(): tablet_panel.visible = false)
	_update_balance_ui()

func _add_tablet_button(parent: VBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0.0, 48.0)
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(action)
	parent.add_child(button)

func _tablet_select_vehicle(vehicle_id: String) -> void:
	tablet_panel.visible = false
	_spawn_demo_vehicle(vehicle_id)

func _open_businesses() -> void:
	var box := _clear_tablet()
	var title := Label.new()
	title.text = "БИЗНЕСЫ ГОРОДА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_add_business_button(box, "АЗС", 80000, 1200)
	_add_business_button(box, "МАГАЗИН", 120000, 1800)
	_add_business_button(box, "АВТОМОЙКА", 160000, 2600)
	_add_tablet_button(box, "НАЗАД", _build_tablet_home)

func _add_business_button(parent: VBoxContainer, name: String, price: int, income: int) -> void:
	var button := Button.new()
	var owned := bool(owned_businesses.get(name, false))
	if owned:
		button.text = name + " • КУПЛЕНО"
	else:
		button.text = "%s • КУПИТЬ за $%d (+$%d/мин)" % [name, price, income]
	button.disabled = owned
	button.custom_minimum_size = Vector2(0.0, 50.0)
	button.pressed.connect(func(): _buy_business(name, price))
	parent.add_child(button)

func _buy_business(name: String, price: int) -> void:
	if player_balance < price:
		return
	player_balance -= price
	owned_businesses[name] = true
	_save_player_data()
	_open_businesses()
	_update_balance_ui()

func _open_profile() -> void:
	var box := _clear_tablet()
	var label := Label.new()
	label.text = "ПАСПОРТ CROWN\nУровень: 1\nРепутация: 0\nБаланс: $%d" % player_balance
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	box.add_child(label)
	_add_tablet_button(box, "НАЗАД", _build_tablet_home)

func _start_business_income() -> void:
	business_income_timer = Timer.new()
	business_income_timer.wait_time = 60.0
	business_income_timer.autostart = true
	business_income_timer.timeout.connect(_collect_business_income)
	add_child(business_income_timer)

func _collect_business_income() -> void:
	var income := 0
	if owned_businesses.get("АЗС", false):
		income += 1200
	if owned_businesses.get("МАГАЗИН", false):
		income += 1800
	if owned_businesses.get("АВТОМОЙКА", false):
		income += 2600
	if income > 0:
		player_balance += income
		_save_player_data()
		_update_balance_ui()

func _update_balance_ui() -> void:
	if is_instance_valid(balance_label):
		balance_label.text = "БАЛАНС: $%d" % player_balance
	if is_instance_valid(balance_hud_label):
		balance_hud_label.text = "$%d" % player_balance

func _save_player_data() -> void:
	var save := ConfigFile.new()
	save.set_value("player", "balance", player_balance)
	save.set_value("player", "businesses", owned_businesses)
	save.save("user://crown_save.cfg")

func _load_player_data() -> void:
	var save := ConfigFile.new()
	if save.load("user://crown_save.cfg") == OK:
		player_balance = int(save.get_value("player", "balance", player_balance))
		owned_businesses = save.get_value("player", "businesses", {})

func _create_river(player: CharacterBody3D) -> void:
	_add_box("RiverBed", Vector3(20.0, 0.35, 230.0), Vector3(130.0, -0.22, 0.0), Color(0.10, 0.18, 0.19), false)
	var water := MeshInstance3D.new()
	water.name = "RiverWater"
	var plane := PlaneMesh.new()
	plane.size = Vector2(19.0, 228.0)
	water.mesh = plane
	water.material_override = river_shader_material
	water.position = Vector3(130.0, 0.12, 0.0)
	add_child(water)
	var river := Area3D.new()
	river.position = Vector3(130.0, 0.0, 0.0)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(19.0, 3.0, 228.0)
	collision.shape = shape
	river.add_child(collision)
	add_child(river)
	river.body_entered.connect(func(body: Node3D):
		if body == player:
			player.call("set_swimming", true))
	river.body_exited.connect(func(body: Node3D):
		if body == player:
			player.call("set_swimming", false))

func _build_environment() -> void:
	world_environment = WorldEnvironment.new()
	var environment := Environment.new()
	shader_environment = environment
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.30, 0.30, 0.48)
	sky_material.sky_horizon_color = Color(0.98, 0.48, 0.24)
	sky_material.ground_bottom_color = Color(0.12, 0.10, 0.13)
	sky_material.ground_horizon_color = Color(0.48, 0.28, 0.22)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.78, 0.67, 0.62)
	environment.ambient_light_energy = 0.85
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	add_child(world_environment)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-12.0, -28.0, 0.0)
	sun_light.light_color = Color(1.0, 0.70, 0.48)
	sun_light.light_energy = 1.35
	sun_light.shadow_enabled = true
	add_child(sun_light)

func _build_city() -> void:
	# Island ground, sandy shoreline and ocean beyond the city limits.
	# Ground top is aligned with road top (Y=0.10), removing the 15 cm collision step.
	_add_box("Ground", Vector3(360.0, 1.0, 360.0), Vector3(0.0, -0.40, 0.0), Color(0.16, 0.24, 0.18))
	_add_box("SandyShore", Vector3(420.0, 0.12, 420.0), Vector3(0.0, -0.49, 0.0), Color(0.62, 0.48, 0.31), false)
	var ocean := MeshInstance3D.new()
	ocean.name = "Ocean"
	var ocean_mesh := PlaneMesh.new()
	ocean_mesh.size = Vector2(1800.0, 1800.0)
	ocean.mesh = ocean_mesh
	ocean.material_override = ocean_shader_material
	ocean.position.y = -0.46
	add_child(ocean)
	# Let Android render the sky/player before creating hundreds of city nodes.
	await get_tree().process_frame
	# A connected street grid: intersections every 36 metres.
	for road_index in range(-4, 5):
		var coordinate := float(road_index * 36)
		_add_box("Road_NS_%d" % road_index, Vector3(13.0, 0.12, 360.0), Vector3(coordinate, 0.04, 0.0), Color(0.075, 0.082, 0.09), true)
		_add_box("Road_EW_%d" % road_index, Vector3(360.0, 0.12, 13.0), Vector3(0.0, 0.045, coordinate), Color(0.075, 0.082, 0.09), true)
		_add_box("Walk_NS_L_%d" % road_index, Vector3(2.2, 0.20, 360.0), Vector3(coordinate - 7.6, 0.10, 0.0), Color(0.43, 0.43, 0.40), false)
		_add_box("Walk_NS_R_%d" % road_index, Vector3(2.2, 0.20, 360.0), Vector3(coordinate + 7.6, 0.10, 0.0), Color(0.43, 0.43, 0.40), false)
		_add_box("Walk_EW_L_%d" % road_index, Vector3(360.0, 0.20, 2.2), Vector3(0.0, 0.10, coordinate - 7.6), Color(0.43, 0.43, 0.40), false)
		_add_box("Walk_EW_R_%d" % road_index, Vector3(260.0, 0.20, 2.2), Vector3(0.0, 0.10, coordinate + 7.6), Color(0.43, 0.43, 0.40), false)
		# Spread road creation over frames instead of freezing the first screen.
		await get_tree().process_frame

	# City blocks with varied building footprints and heights.
	var palette := [
		Color(0.48, 0.53, 0.59), Color(0.62, 0.55, 0.47),
		Color(0.54, 0.58, 0.55), Color(0.45, 0.49, 0.57),
		Color(0.68, 0.61, 0.50), Color(0.51, 0.47, 0.46)
	]
	var building_id := 0
	for gx in range(-4, 3):
		for gz in range(-4, 3):
			var block_x := float(gx * 36 + 18)
			var block_z := float(gz * 36 + 18)
			for slot in range(3):
				var sx := -5.0 if slot == 0 else (5.0 if slot == 1 else 0.0)
				var sz := 0.0 if slot == 2 else (-5.0 if slot == 0 else 5.0)
				var width := 10.0 if slot == 2 else 8.0
				var depth := 10.0 if slot == 2 else 8.0
				var height := float(10 + ((gx * 7 + gz * 11 + slot * 5 + 60) % 5) * 5)
				var pos := Vector3(block_x + sx, height * 0.5, block_z + sz)
				_add_building("Building_%03d" % building_id, Vector3(width, height, depth), pos, palette[building_id % palette.size()], building_id)
				building_id += 1
			_add_tree(Vector3(block_x - 11.0, 0.0, block_z - 10.0))
			_add_tree(Vector3(block_x + 11.0, 0.0, block_z + 10.0))
			# Each block contains several buildings and window instances.
			await get_tree().process_frame

	# Dashed lane separators on the main avenues.
	for mark in range(-12, 13):
		var p := float(mark * 10)
		_add_box("LaneMarkA_%d" % mark, Vector3(0.22, 0.025, 4.0), Vector3(0.0, 0.13, p), Color(0.90, 0.84, 0.67), false)
		_add_box("LaneMarkB_%d" % mark, Vector3(4.0, 0.025, 0.22), Vector3(p, 0.13, 0.0), Color(0.90, 0.84, 0.67), false)
		if mark % 4 == 0:
			await get_tree().process_frame
	_create_grass_field()


func _add_building(node_name: String, dimensions: Vector3, at: Vector3, wall_color: Color, seed_value: int) -> void:
	_add_box(node_name, dimensions, at, wall_color)
	# One MultiMesh per building keeps window detail inexpensive on mobile.
	var window_mesh := BoxMesh.new()
	window_mesh.size = Vector3.ONE
	var transforms: Array[Transform3D] = []
	var lit_colors: Array[Color] = []
	var floors := maxi(2, int(dimensions.y / 4.0))
	var columns := maxi(2, int(dimensions.x / 2.4))
	for floor_index in range(floors):
		for column in range(columns):
			var x := -dimensions.x * 0.5 + (float(column) + 0.5) * dimensions.x / float(columns)
			var y := -dimensions.y * 0.5 + 2.0 + float(floor_index) * (dimensions.y - 2.5) / float(floors)
			var z_front := -dimensions.z * 0.5 - 0.045
			var z_back := dimensions.z * 0.5 + 0.045
			transforms.append(Transform3D(Basis().scaled(Vector3(0.95, 1.25, 0.07)), Vector3(x, y, z_front)))
			transforms.append(Transform3D(Basis().scaled(Vector3(0.95, 1.25, 0.07)), Vector3(x, y, z_back)))
			var lit := ((seed_value * 13 + floor_index * 7 + column * 3) % 11) < 4
			var tint := Color(1.0, 0.73, 0.36) if lit else Color(0.035, 0.095, 0.13)
			lit_colors.append(tint)
			lit_colors.append(tint)
	for floor_index in range(floors):
		for column in range(columns):
			var z := -dimensions.z * 0.5 + (float(column) + 0.5) * dimensions.z / float(columns)
			var y := -dimensions.y * 0.5 + 2.0 + float(floor_index) * (dimensions.y - 2.5) / float(floors)
			var x_left := -dimensions.x * 0.5 - 0.045
			var x_right := dimensions.x * 0.5 + 0.045
			transforms.append(Transform3D(Basis().scaled(Vector3(0.07, 1.25, 0.95)), Vector3(x_left, y, z)))
			transforms.append(Transform3D(Basis().scaled(Vector3(0.07, 1.25, 0.95)), Vector3(x_right, y, z)))
			var lit := ((seed_value * 17 + floor_index * 5 + column * 9) % 13) < 4
			var tint := Color(1.0, 0.76, 0.42) if lit else Color(0.035, 0.095, 0.13)
			lit_colors.append(tint)
			lit_colors.append(tint)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = window_mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
		multimesh.set_instance_color(i, lit_colors[i])
	var windows := MultiMeshInstance3D.new()
	windows.name = "FacadeWindows"
	windows.multimesh = multimesh
	var glass_material := StandardMaterial3D.new()
	glass_material.vertex_color_use_as_albedo = true
	glass_material.roughness = 0.28
	glass_material.metallic = 0.18
	windows.material_override = glass_material
	windows.position = at
	add_child(windows)

func _initialize_shader_materials() -> void:
	grass_shader_material = ShaderMaterial.new()
	grass_shader_material.shader = load("res://shaders/grass_wind.gdshader") as Shader
	cloud_shader_material = ShaderMaterial.new()
	cloud_shader_material.shader = load("res://shaders/soft_clouds.gdshader") as Shader
	ocean_shader_material = ShaderMaterial.new()
	ocean_shader_material.shader = load("res://shaders/animated_water.gdshader") as Shader
	ocean_shader_material.set_shader_parameter("water_color", Color(0.025, 0.20, 0.29, 0.94))
	river_shader_material = ShaderMaterial.new()
	river_shader_material.shader = load("res://shaders/animated_water.gdshader") as Shader
	river_shader_material.set_shader_parameter("water_color", Color(0.025, 0.30, 0.42, 0.88))
	wet_road_shader_material = ShaderMaterial.new()
	wet_road_shader_material.shader = load("res://shaders/wet_asphalt.gdshader") as Shader
	wet_road_shader_material.set_shader_parameter("effect_strength", 0.0)


func _create_cloud_layer() -> void:
	cloud_layer = MeshInstance3D.new()
	cloud_layer.name = "AnimatedCloudLayer"
	var cloud_mesh := PlaneMesh.new()
	cloud_mesh.size = Vector2(1200.0, 1200.0)
	cloud_layer.mesh = cloud_mesh
	cloud_layer.material_override = cloud_shader_material
	cloud_layer.position = Vector3(0.0, 78.0, 0.0)
	cloud_layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud_layer)


func _create_grass_field() -> void:
	if grass_locations.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 827361
	var blade_mesh := QuadMesh.new()
	blade_mesh.size = Vector2(0.22, 0.92)
	var transforms: Array[Transform3D] = []
	for patch in grass_locations:
		for blade_index in range(12):
			var angle := rng.randf_range(0.0, TAU)
			var radius := rng.randf_range(0.25, 2.0)
			var scale_height := rng.randf_range(0.72, 1.22)
			var offset := Vector3(cos(angle) * radius, 0.46 * scale_height, sin(angle) * radius)
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(1.0, scale_height, 1.0))
			transforms.append(Transform3D(basis, patch + offset))
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = blade_mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
	grass_field = MultiMeshInstance3D.new()
	grass_field.name = "WindAnimatedGrass"
	grass_field.multimesh = multimesh
	grass_field.material_override = grass_shader_material
	grass_field.visible = grass_wind_enabled
	grass_field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass_field)


func _create_graphics_menu() -> void:
	var layer := CanvasLayer.new()
	layer.name = "GraphicsSettingsLayer"
	add_child(layer)
	var open_button := Button.new()
	open_button.text = "ГРАФИКА"
	open_button.anchor_left = 1.0
	open_button.anchor_right = 1.0
	open_button.offset_left = -300.0
	open_button.offset_right = -184.0
	open_button.offset_top = 16.0
	open_button.offset_bottom = 58.0
	layer.add_child(open_button)
	graphics_panel = PanelContainer.new()
	graphics_panel.anchor_left = 1.0
	graphics_panel.anchor_right = 1.0
	graphics_panel.offset_left = -340.0
	graphics_panel.offset_right = -16.0
	graphics_panel.offset_top = 66.0
	graphics_panel.offset_bottom = 535.0
	graphics_panel.visible = false
	layer.add_child(graphics_panel)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	graphics_panel.add_child(scroll)
	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(layout)
	var title := Label.new()
	title.text = "НАСТРОЙКИ ГРАФИКИ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(title)
	var quality_label := Label.new()
	quality_label.text = "КАЧЕСТВО"
	layout.add_child(quality_label)
	var preset := OptionButton.new()
	preset.add_item("Низкая", 0)
	preset.add_item("Средняя", 1)
	preset.add_item("Высокая", 2)
	preset.add_item("Ультра", 3)
	preset.selected = 1
	preset.item_selected.connect(_apply_graphics_preset)
	layout.add_child(preset)
	var shader_title := Label.new()
	shader_title.text = "ШЕЙДЕРЫ И ЭФФЕКТЫ"
	shader_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(shader_title)
	_add_shader_toggle(layout, "Трава колышется на ветру", "grass", true)
	_add_shader_toggle(layout, "Движущиеся облака", "clouds", true)
	_add_shader_toggle(layout, "Волны и рябь на воде", "water", true)
	_add_shader_toggle(layout, "Мокрый асфальт и блики", "wet_roads", false)
	_add_shader_toggle(layout, "Свечение солнца и окон", "glow", false)
	_add_shader_toggle(layout, "Атмосферная дымка", "fog", false)
	open_button.pressed.connect(func(): graphics_panel.visible = not graphics_panel.visible)
	_apply_graphics_preset(1)


func _add_shader_toggle(parent: VBoxContainer, caption: String, effect_name: String, default_value: bool) -> void:
	var toggle := CheckBox.new()
	toggle.text = caption
	toggle.button_pressed = default_value
	toggle.toggled.connect(_set_shader_effect.bind(effect_name))
	parent.add_child(toggle)
	_set_shader_effect(default_value, effect_name)


func _set_shader_effect(enabled: bool, effect_name: String) -> void:
	match effect_name:
		"grass":
			grass_wind_enabled = enabled
			if is_instance_valid(grass_field):
				grass_field.visible = enabled
		"clouds":
			if is_instance_valid(cloud_layer):
				cloud_layer.visible = enabled
		"water":
			if is_instance_valid(ocean_shader_material):
				ocean_shader_material.set_shader_parameter("effect_strength", 1.0 if enabled else 0.0)
			if is_instance_valid(river_shader_material):
				river_shader_material.set_shader_parameter("effect_strength", 1.0 if enabled else 0.0)
		"wet_roads":
			if is_instance_valid(wet_road_shader_material):
				wet_road_shader_material.set_shader_parameter("effect_strength", 1.0 if enabled else 0.0)
		"glow":
			if is_instance_valid(shader_environment):
				shader_environment.glow_enabled = enabled
				shader_environment.glow_intensity = 0.62
				shader_environment.glow_bloom = 0.10
		"fog":
			if is_instance_valid(shader_environment):
				shader_environment.fog_enabled = enabled
				shader_environment.fog_density = 0.0014
				shader_environment.fog_light_color = Color(0.88, 0.58, 0.43)


func _apply_graphics_preset(index: int) -> void:
	var shadow_enabled := index >= 1
	sun_light.shadow_enabled = shadow_enabled
	sun_light.directional_shadow_max_distance = [45.0, 90.0, 150.0, 220.0][index]
	shader_environment.ambient_light_energy = [0.55, 0.8, 1.0, 1.2][index]
	graphics_far_distance = [180.0, 350.0, 550.0, 800.0][index]
	for node in get_tree().root.find_children("*", "Camera3D", true, false):
		if node is Camera3D:
			node.far = graphics_far_distance


func _add_tree(at: Vector3) -> void:
	grass_locations.append(at)
	var trunk := _make_cylinder(0.35, 3.0, Color(0.28, 0.18, 0.12))
	trunk.position = at + Vector3(0.0, 1.5, 0.0)
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 2.0
	crown_mesh.height = 4.0
	crown.mesh = crown_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.30, 0.17)
	crown.material_override = material
	crown.position = at + Vector3(0.0, 4.0, 0.0)
	add_child(crown)

func _make_cylinder(radius: float, height: float, color: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	item.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	item.material_override = material
	return item

func _add_box(node_name: String, box_size: Vector3, box_position: Vector3, color: Color, solid: bool = true) -> void:
	var parent: Node3D
	if solid:
		var body := StaticBody3D.new()
		parent = body
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box_size
		collision.shape = shape
		body.add_child(collision)
	else:
		parent = Node3D.new()
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh_instance.mesh = mesh
	if node_name.begins_with("Road_"):
		mesh_instance.material_override = wet_road_shader_material
	else:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	parent.name = node_name
	parent.position = box_position
	add_child(parent)
