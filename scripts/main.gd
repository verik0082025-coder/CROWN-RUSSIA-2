extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

func _ready() -> void:
	_build_environment()
	_build_city()
	var player := PLAYER_SCENE.instantiate()
	player.position = Vector3(0.0, 1.2, 8.0)
	add_child(player)

func _build_environment() -> void:
	var world_environment := WorldEnvironment.new()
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

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-12.0, -28.0, 0.0)
	sun.light_color = Color(1.0, 0.70, 0.48)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)

func _build_city() -> void:
	_add_box("Ground", Vector3(260.0, 1.0, 260.0), Vector3(0.0, -0.55, 0.0), Color(0.16, 0.24, 0.18))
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
				_add_box("Building_%03d" % building_id, Vector3(width, height, depth), pos, palette[building_id % palette.size()])
				building_id += 1
			_add_tree(Vector3(block_x - 11.0, 0.0, block_z - 10.0))
			_add_tree(Vector3(block_x + 11.0, 0.0, block_z + 10.0))

	# Dashed lane separators on the main avenues.
	for mark in range(-12, 13):
		var p := float(mark * 10)
		_add_box("LaneMarkA_%d" % mark, Vector3(0.22, 0.025, 4.0), Vector3(0.0, 0.13, p), Color(0.90, 0.84, 0.67), false)
		_add_box("LaneMarkB_%d" % mark, Vector3(4.0, 0.025, 0.22), Vector3(p, 0.13, 0.0), Color(0.90, 0.84, 0.67), false)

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
