extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const VEHICLE_SCRIPT = preload("res://scripts/vehicles/vehicle_controller.gd")
const VEHICLE_HUD_SCRIPT = preload("res://scripts/vehicles/vehicle_hud.gd")

var demo_vehicle: CharacterBody3D
var vehicle_hud: CanvasLayer
var world_environment: WorldEnvironment
var sun_light: DirectionalLight3D
var graphics_panel: PanelContainer
var graphics_far_distance := 350.0

func _ready() -> void:
	_build_environment()
	_build_city()
	_create_graphics_menu()
	var player := PLAYER_SCENE.instantiate()
	player.position = Vector3(0.0, 1.2, 8.0)
	add_child(player)
	_spawn_demo_vehicle()

func _spawn_demo_vehicle() -> void:
	demo_vehicle = VEHICLE_SCRIPT.new()
	demo_vehicle.name = "CrownDemoVehicle"
	demo_vehicle.position = Vector3(7.0, 0.35, 8.0)
	add_child(demo_vehicle)
	# Prefer the bundled BMW M5 CS model; fall back to an installed vehicle mod.
	var bmw_path := "res://mods/vehicles/bmw_m5_cs_f90.glb"
	var bmw_resource: Resource = load(bmw_path) if ResourceLoader.exists(bmw_path) else null
	var bmw_model: Node3D = bmw_resource.instantiate() if bmw_resource is PackedScene else null
	if bmw_model != null:
		demo_vehicle.set_model(bmw_model)
	else:
		var catalog: Array[Dictionary] = ModManager.get_vehicle_catalog()
		if not catalog.is_empty():
			var model := ModManager.load_vehicle_model(catalog[0])
			if model != null:
				demo_vehicle.set_model(model)
	vehicle_hud = VEHICLE_HUD_SCRIPT.new()
	add_child(vehicle_hud)
	vehicle_hud.visible = false
	vehicle_hud.controls_changed.connect(_on_vehicle_controls)
	vehicle_hud.exit_requested.connect(_exit_vehicle)
	vehicle_hud.paint_requested.connect(_on_vehicle_paint)
	var enter_button := Button.new()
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

func _enter_vehicle() -> void:
	if demo_vehicle == null:
		return
	demo_vehicle.set_active(true)
	vehicle_hud.visible = true
	for child in get_children():
		if child is CharacterBody3D and child != demo_vehicle:
			child.set_physics_process(false)
			var player_camera := child.find_child("Camera3D", true, false)
			if player_camera is Camera3D:
				player_camera.current = false
			var player_hud := child.find_child("MobileHUD", true, false)
			if player_hud is Control:
				player_hud.visible = false

func _exit_vehicle() -> void:
	if demo_vehicle == null:
		return
	demo_vehicle.set_active(false)
	vehicle_hud.visible = false
	for child in get_children():
		if child is CharacterBody3D and child != demo_vehicle:
			child.set_physics_process(true)
			var player_camera := child.find_child("Camera3D", true, false)
			if player_camera is Camera3D:
				player_camera.current = true
			var player_hud := child.find_child("MobileHUD", true, false)
			if player_hud is Control:
				player_hud.visible = true

func _on_vehicle_controls(throttle: float, steering: float) -> void:
	if demo_vehicle != null:
		demo_vehicle.set_controls(throttle, steering)

func _on_vehicle_paint(color: Color) -> void:
	if demo_vehicle != null:
		demo_vehicle.set_paint(color)

func _build_environment() -> void:
	world_environment = WorldEnvironment.new()
	var environment := Environment.new()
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
	_add_box("Ground", Vector3(260.0, 1.0, 260.0), Vector3(0.0, -0.55, 0.0), Color(0.16, 0.24, 0.18))
	_add_box("SandyShore", Vector3(315.0, 0.12, 315.0), Vector3(0.0, -0.49, 0.0), Color(0.62, 0.48, 0.31), false)
	var ocean := MeshInstance3D.new()
	ocean.name = "Ocean"
	var ocean_mesh := PlaneMesh.new()
	ocean_mesh.size = Vector2(1800.0, 1800.0)
	ocean.mesh = ocean_mesh
	var ocean_material := StandardMaterial3D.new()
	ocean_material.albedo_color = Color(0.025, 0.20, 0.29)
	ocean_material.metallic = 0.28
	ocean_material.roughness = 0.22
	ocean_material.uv1_scale = Vector3(24.0, 24.0, 1.0)
	ocean.material_override = ocean_material
	ocean.position.y = -0.46
	add_child(ocean)
	# A connected street grid: intersections every 36 metres.
	for road_index in range(-3, 4):
		var coordinate := float(road_index * 36)
		_add_box("Road_NS_%d" % road_index, Vector3(13.0, 0.12, 260.0), Vector3(coordinate, 0.04, 0.0), Color(0.075, 0.082, 0.09), false)
		_add_box("Road_EW_%d" % road_index, Vector3(260.0, 0.12, 13.0), Vector3(0.0, 0.045, coordinate), Color(0.075, 0.082, 0.09), false)
		_add_box("Walk_NS_L_%d" % road_index, Vector3(2.2, 0.20, 260.0), Vector3(coordinate - 7.6, 0.10, 0.0), Color(0.43, 0.43, 0.40), false)
		_add_box("Walk_NS_R_%d" % road_index, Vector3(2.2, 0.20, 260.0), Vector3(coordinate + 7.6, 0.10, 0.0), Color(0.43, 0.43, 0.40), false)
		_add_box("Walk_EW_L_%d" % road_index, Vector3(260.0, 0.20, 2.2), Vector3(0.0, 0.10, coordinate - 7.6), Color(0.43, 0.43, 0.40), false)
		_add_box("Walk_EW_R_%d" % road_index, Vector3(260.0, 0.20, 2.2), Vector3(0.0, 0.10, coordinate + 7.6), Color(0.43, 0.43, 0.40), false)

	# City blocks with varied building footprints and heights.
	var palette := [
		Color(0.48, 0.53, 0.59), Color(0.62, 0.55, 0.47),
		Color(0.54, 0.58, 0.55), Color(0.45, 0.49, 0.57),
		Color(0.68, 0.61, 0.50), Color(0.51, 0.47, 0.46)
	]
	var building_id := 0
	for gx in range(-3, 3):
		for gz in range(-3, 3):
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

	# Dashed lane separators on the main avenues.
	for mark in range(-12, 13):
		var p := float(mark * 10)
		_add_box("LaneMarkA_%d" % mark, Vector3(0.22, 0.025, 4.0), Vector3(0.0, 0.13, p), Color(0.90, 0.84, 0.67), false)
		_add_box("LaneMarkB_%d" % mark, Vector3(4.0, 0.025, 0.22), Vector3(p, 0.13, 0.0), Color(0.90, 0.84, 0.67), false)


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
	graphics_panel.offset_left = -250.0
	graphics_panel.offset_right = -16.0
	graphics_panel.offset_top = 66.0
	graphics_panel.offset_bottom = 220.0
	graphics_panel.visible = false
	layer.add_child(graphics_panel)
	var layout := VBoxContainer.new()
	graphics_panel.add_child(layout)
	var title := Label.new()
	title.text = "НАСТРОЙКИ ГРАФИКИ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(title)
	var preset := OptionButton.new()
	preset.add_item("Низкая", 0)
	preset.add_item("Средняя", 1)
	preset.add_item("Высокая", 2)
	preset.add_item("Ультра", 3)
	preset.selected = 1
	preset.item_selected.connect(_apply_graphics_preset)
	layout.add_child(preset)
	open_button.pressed.connect(func(): graphics_panel.visible = not graphics_panel.visible)
	_apply_graphics_preset(1)

func _apply_graphics_preset(index: int) -> void:
	var shadow_enabled := index >= 1
	sun_light.shadow_enabled = shadow_enabled
	sun_light.directional_shadow_max_distance = [45.0, 90.0, 150.0, 220.0][index]
	world_environment.environment.ambient_light_energy = [0.55, 0.8, 1.0, 1.2][index]
	graphics_far_distance = [180.0, 350.0, 550.0, 800.0][index]
	for node in get_tree().root.find_children("*", "Camera3D", true, false):
		if node is Camera3D:
			node.far = graphics_far_distance

func _add_tree(at: Vector3) -> void:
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
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	parent.name = node_name
	parent.position = box_position
	add_child(parent)
