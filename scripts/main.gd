extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

func _ready() -> void:
	_build_environment()
	_build_city_block()
	var player := PLAYER_SCENE.instantiate()
	player.position = Vector3(0.0, 1.2, 12.0)
	add_child(player)

func _build_environment() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.18, 0.48, 0.86)
	sky_material.sky_horizon_color = Color(0.62, 0.82, 0.98)
	sky_material.ground_bottom_color = Color(0.12, 0.14, 0.18)
	sky_material.ground_horizon_color = Color(0.48, 0.62, 0.72)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.79, 0.9)
	environment.ambient_light_energy = 0.8
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _build_city_block() -> void:
	_add_box("GrassBase", Vector3(120.0, 1.0, 120.0), Vector3(0.0, -0.5, 0.0), Color(0.20, 0.28, 0.22))
	_add_box("MainRoad", Vector3(14.0, 0.12, 120.0), Vector3(0.0, 0.08, 0.0), Color(0.075, 0.085, 0.10), false)
	_add_box("SidewalkLeft", Vector3(3.0, 0.22, 120.0), Vector3(-8.5, 0.12, 0.0), Color(0.48, 0.49, 0.48), false)
	_add_box("SidewalkRight", Vector3(3.0, 0.22, 120.0), Vector3(8.5, 0.12, 0.0), Color(0.48, 0.49, 0.48), false)
	for z in range(-50, 60, 10):
		_add_box("RoadMarking", Vector3(0.22, 0.025, 4.0), Vector3(0.0, 0.16, float(z)), Color(0.92, 0.88, 0.68), false)

	var building_data := [
		[Vector3(12.0, 15.0, 12.0), Vector3(-22.0, 7.5, -24.0), Color(0.55, 0.58, 0.62)],
		[Vector3(13.0, 22.0, 13.0), Vector3(23.0, 11.0, -25.0), Color(0.67, 0.61, 0.52)],
		[Vector3(15.0, 11.0, 14.0), Vector3(-24.0, 5.5, 18.0), Color(0.48, 0.54, 0.61)],
		[Vector3(12.0, 18.0, 12.0), Vector3(23.0, 9.0, 20.0), Color(0.62, 0.53, 0.48)],
		[Vector3(10.0, 9.0, 10.0), Vector3(-39.0, 4.5, -8.0), Color(0.58, 0.62, 0.58)],
		[Vector3(11.0, 13.0, 11.0), Vector3(39.0, 6.5, 8.0), Color(0.54, 0.57, 0.65)]
	]
	for index in range(building_data.size()):
		var item: Array = building_data[index]
		_add_box("CityBuilding_%02d" % index, item[0], item[1], item[2])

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
