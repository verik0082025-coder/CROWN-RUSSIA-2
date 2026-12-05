extends CharacterBody3D
class_name CrownVehicle

@export var acceleration: float = 24.0
@export var max_speed: float = 38.0
@export var reverse_speed: float = 13.0
@export var steering_speed: float = 1.95
@export var drag: float = 5.0

var throttle_input := 0.0
var steering_input := 0.0
var active := false
var speed := 0.0
var paint_color := Color(0.78, 0.04, 0.08)
var visual_root: Node3D
var follow_camera: Camera3D
var wheels: Array[Node3D] = []
var body_collision: CollisionShape3D

func _ready() -> void:
	_ensure_body_collision()
	_build_fallback_car()
	_build_camera()
	set_physics_process(true)

func _ensure_body_collision() -> void:
	body_collision = CollisionShape3D.new()
	body_collision.name = "VehicleCollision"
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.05, 1.0, 4.55)
	body_collision.shape = shape
	body_collision.position = Vector3(0.0, 0.58, 0.0)
	add_child(body_collision)

func set_model(model: Node3D) -> void:
	if model == null:
		return
	if visual_root != null:
		visual_root.queue_free()
	wheels.clear()
	visual_root = Node3D.new()
	visual_root.name = "VehicleVisual"
	add_child(visual_root)

	# Imported BMW geometry is rotated to face the vehicle's -Z forward axis.
	model.rotation = Vector3(0.0, PI * 0.5, 0.0)
	model.scale = Vector3.ONE * 0.25
	visual_root.add_child(model)

	# Recenter the imported mesh and put its lowest point just above the road.
	var bounds := _get_model_bounds(model, visual_root)
	if bounds.size.length() > 0.01:
		model.position -= Vector3(bounds.get_center().x, bounds.position.y - 0.08, bounds.get_center().z)

func _get_model_bounds(root: Node, relative_to: Node3D) -> AABB:
	var combined := AABB()
	var has_bounds := false
	for node in root.find_children("*", "VisualInstance3D", true, false):
		var visual := node as VisualInstance3D
		if visual == null:
			continue
		var local_box := visual.get_aabb()
		var transform := relative_to.global_transform.affine_inverse() * visual.global_transform
		for x in [local_box.position.x, local_box.end.x]:
			for y in [local_box.position.y, local_box.end.y]:
				for z in [local_box.position.z, local_box.end.z]:
					var point := transform * Vector3(x, y, z)
					if not has_bounds:
						combined = AABB(point, Vector3.ZERO)
						has_bounds = true
					else:
						combined = combined.expand(point)
	return combined

func set_paint(color: Color) -> void:
	paint_color = color
	if visual_root == null:
		return
	for node in visual_root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node != null and mesh_node.name.to_lower().contains("body"):
			var material := StandardMaterial3D.new()
			material.albedo_color = paint_color
			material.metallic = 0.35
			material.roughness = 0.32
			mesh_node.material_override = material

func set_controls(throttle: float, steering: float) -> void:
	throttle_input = clampf(throttle, -1.0, 1.0)
	steering_input = clampf(steering, -1.0, 1.0)

func set_active(value: bool) -> void:
	active = value
	if follow_camera != null:
		follow_camera.current = value
	if not value:
		set_controls(0.0, 0.0)

func _physics_process(delta: float) -> void:
	if not active:
		return
	var keyboard_throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	var keyboard_steering := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var throttle := throttle_input if absf(throttle_input) > 0.01 else keyboard_throttle
	var steering := steering_input if absf(steering_input) > 0.01 else keyboard_steering
	if throttle > 0.01:
		speed = move_toward(speed, max_speed, acceleration * delta)
	elif throttle < -0.01:
		if speed > 0.5:
			speed = move_toward(speed, 0.0, acceleration * 2.4 * delta)
		else:
			speed = move_toward(speed, -reverse_speed, acceleration * delta)
	else:
		speed = move_toward(speed, 0.0, drag * delta)
	if absf(speed) > 0.15:
		rotate_y(-steering * steering_speed * delta * clampf(absf(speed) / 8.0, 0.25, 1.0) * signf(speed))
	velocity = -global_transform.basis.z * speed
	velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") * delta
	move_and_slide()
	for wheel in wheels:
		if is_instance_valid(wheel):
			wheel.rotate_x(-speed * delta / 0.34)

func _build_camera() -> void:
	follow_camera = Camera3D.new()
	follow_camera.name = "VehicleCamera"
	follow_camera.position = Vector3(0.0, 3.2, 7.5)
	follow_camera.rotation_degrees = Vector3(-14.0, 0.0, 0.0)
	follow_camera.current = false
	add_child(follow_camera)

func _build_fallback_car() -> void:
	visual_root = Node3D.new()
	visual_root.name = "VehicleVisual"
	add_child(visual_root)
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = paint_color
	body_material.metallic = 0.35
	body_material.roughness = 0.32
	_add_box(visual_root, "CarBody", Vector3(2.0, 0.62, 4.1), Vector3(0.0, 0.95, 0.0), body_material)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.035, 0.075, 0.10, 0.82)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_box(visual_root, "Cabin", Vector3(1.58, 0.78, 1.85), Vector3(0.0, 1.58, -0.18), glass)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.025, 0.027, 0.03)
	for x in [-0.98, 0.98]:
		for z in [-1.35, 1.35]:
			var wheel := MeshInstance3D.new()
			wheel.name = "Wheel"
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.34
			mesh.bottom_radius = 0.34
			mesh.height = 0.22
			wheel.mesh = mesh
			wheel.material_override = dark
			wheel.rotation_degrees.z = 90.0
			wheel.position = Vector3(x, 0.48, z)
			visual_root.add_child(wheel)
			wheels.append(wheel)

func _add_box(parent: Node3D, node_name: String, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.material_override = material
	mesh_node.position = at
	parent.add_child(mesh_node)
