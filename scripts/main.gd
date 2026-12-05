extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

func _ready() -> void:
	_build_environment()
	_build_test_ground()
	var player := PLAYER_SCENE.instantiate()
	player.position = Vector3(0.0, 1.2, 6.0)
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

func _build_test_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "PrototypeGround"
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(100.0, 1.0, 100.0)
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.20, 0.28, 0.22)
	mesh_instance.material_override = material
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collision.shape = shape
	body.add_child(collision)
	body.position.y = -0.5
	add_child(body)
