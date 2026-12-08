extends CharacterBody3D

const MOBILE_HUD = preload("res://scripts/player/mobile_hud.gd")

@export var walk_speed: float = 6.0
@export var sprint_speed: float = 10.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var touch_sensitivity: float = 0.005

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pivot: Node3D
var camera: Camera3D
var mobile_move := Vector2.ZERO
var mobile_sprint := false
var mobile_flight_vertical := 0.0
var flight_active := false
var mobile_hud: Control
var first_person := false
var body_mesh: Node3D
var _touch_look_id := -1
var _last_touch := Vector2.ZERO
var _walk_phase := 0.0
var _left_leg: Node3D
var _right_leg: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var swimming := false

func _ready() -> void:
	_create_visual()
	_create_camera()
	_create_mobile_hud()
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _create_mobile_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MobileHUDLayer"
	add_child(layer)
	var hud := MOBILE_HUD.new()
	hud.name = "MobileHUD"
	layer.add_child(hud)
	mobile_hud = hud
	hud.movement_changed.connect(func(value: Vector2): mobile_move = value)
	hud.sprint_changed.connect(func(value: bool): mobile_sprint = value)
	hud.camera_toggle_requested.connect(_toggle_camera)
	hud.camera_dragged.connect(_on_camera_dragged)
	hud.flight_toggle_requested.connect(_toggle_flight)
	hud.flight_vertical_changed.connect(func(value: float): mobile_flight_vertical = value)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative.x, event.relative.y, mouse_sensitivity)

# Swipe anywhere on the open right half of the screen to rotate the camera.
func _on_camera_dragged(delta: Vector2) -> void:
	_rotate_camera(delta.x, delta.y, touch_sensitivity)

func _rotate_camera(dx: float, dy: float, sensitivity: float) -> void:
	rotate_y(-dx * sensitivity)
	if not first_person:
		camera_pivot.rotate_x(-dy * sensitivity)
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(-70.0), deg_to_rad(55.0))
	else:
		camera_pivot.rotation.x = 0.0

func set_swimming(value: bool) -> void:
	swimming = value
	if swimming:
		flight_active = false
		velocity.y = 0.0
		position.y = 0.55

func _physics_process(delta: float) -> void:
	if swimming:
		velocity.y = 0.0
		var swim_keyboard := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var swim_input := mobile_move if mobile_move.length() > 0.05 else swim_keyboard
		var swim_dir := (transform.basis * Vector3(swim_input.x, 0.0, swim_input.y)).normalized()
		velocity.x = swim_dir.x * 2.7
		velocity.z = swim_dir.z * 2.7
		move_and_slide()
		_animate_character(delta, swim_dir.length() > 0.1, false)
		return
	if flight_active:
		velocity.y = mobile_flight_vertical * 6.0
	else:
		if not is_on_floor():
			velocity.y -= gravity * delta
		elif Input.is_action_just_pressed("jump"):
			velocity.y = jump_velocity
	var keyboard := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var input_dir := mobile_move if mobile_move.length() > 0.05 else keyboard
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var sprinting := mobile_sprint or Input.is_action_pressed("sprint")
	var speed := sprint_speed if sprinting else walk_speed
	if direction.length() > 0.01:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * 5.0 * delta)
	move_and_slide()
	_animate_character(delta, direction.length() > 0.1, sprinting)

func _animate_character(delta: float, moving: bool, sprinting: bool) -> void:
	if first_person:
		return
	if moving and is_on_floor():
		_walk_phase += delta * (11.0 if sprinting else 7.0)
		var swing := sin(_walk_phase) * 0.48
		_left_leg.rotation.x = swing
		_right_leg.rotation.x = -swing
		_left_arm.rotation.x = -swing * 0.75
		_right_arm.rotation.x = swing * 0.75
	else:
		_left_leg.rotation.x = move_toward(_left_leg.rotation.x, 0.0, delta * 4.0)
		_right_leg.rotation.x = move_toward(_right_leg.rotation.x, 0.0, delta * 4.0)
		_left_arm.rotation.x = move_toward(_left_arm.rotation.x, 0.0, delta * 4.0)
		_right_arm.rotation.x = move_toward(_right_arm.rotation.x, 0.0, delta * 4.0)

func _toggle_flight() -> void:
	flight_active = not flight_active
	mobile_flight_vertical = 0.0
	velocity.y = 0.0
	if mobile_hud != null:
		mobile_hud.set_flight_active(flight_active)

func _toggle_camera() -> void:
	first_person = not first_person
	camera_pivot.rotation.x = 0.0
	if first_person:
		camera_pivot.position = Vector3(0.0, 1.62, 0.0)
		camera.position = Vector3(0.0, 0.0, 0.0)
		camera.rotation = Vector3.ZERO
		body_mesh.visible = false
	else:
		camera_pivot.position = Vector3(0.0, 1.55, 0.0)
		camera.position = Vector3(0.0, 0.55, 4.2)
		camera.rotation = Vector3.ZERO
		body_mesh.visible = true

func _create_visual() -> void:
	body_mesh = Node3D.new()
	body_mesh.name = "HumanCharacter"
	add_child(body_mesh)

	var shirt := _make_material(Color(0.10, 0.24, 0.62))
	var pants := _make_material(Color(0.075, 0.09, 0.13))
	var skin := _make_material(Color(0.78, 0.56, 0.40))
	var shoes := _make_material(Color(0.025, 0.028, 0.035))

	_add_capsule(body_mesh, "Torso", 0.30, 0.72, Vector3(0.0, 1.22, 0.0), shirt)
	_add_sphere(body_mesh, "Head", Vector3(0.0, 1.82, 0.0), Vector3(0.23, 0.25, 0.22), skin)
	_add_capsule(body_mesh, "Neck", 0.105, 0.18, Vector3(0.0, 1.61, 0.0), skin)

	_left_arm = _make_limb(body_mesh, "LeftArm", Vector3(-0.39, 1.39, 0.0), 0.115, 0.62, shirt)
	_right_arm = _make_limb(body_mesh, "RightArm", Vector3(0.39, 1.39, 0.0), 0.115, 0.62, shirt)
	_add_sphere(_left_arm, "Hand", Vector3(0.0, -0.36, 0.0), Vector3(0.105, 0.12, 0.11), skin)
	_add_sphere(_right_arm, "Hand", Vector3(0.0, -0.36, 0.0), Vector3(0.105, 0.12, 0.11), skin)

	_left_leg = _make_limb(body_mesh, "LeftLeg", Vector3(-0.16, 0.78, 0.0), 0.145, 0.78, pants)
	_right_leg = _make_limb(body_mesh, "RightLeg", Vector3(0.16, 0.78, 0.0), 0.145, 0.78, pants)
	_add_box_part(_left_leg, "Shoe", Vector3(0.22, 0.12, 0.34), Vector3(0.0, -0.39, -0.07), shoes)
	_add_box_part(_right_leg, "Shoe", Vector3(0.22, 0.12, 0.34), Vector3(0.0, -0.39, -0.07), shoes)

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)

func _make_limb(parent: Node3D, limb_name: String, at: Vector3, radius: float, height: float, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = limb_name
	pivot.position = at
	parent.add_child(pivot)
	_add_capsule(pivot, "Mesh", radius, height, Vector3(0.0, -height * 0.5, 0.0), material)
	return pivot

func _add_capsule(parent: Node3D, part_name: String, radius: float, height: float, at: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	part.mesh = mesh
	part.material_override = material
	part.position = at
	parent.add_child(part)

func _add_sphere(parent: Node3D, part_name: String, at: Vector3, dimensions: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	part.mesh = mesh
	part.scale = dimensions * 2.0
	part.position = at
	part.material_override = material
	parent.add_child(part)

func _add_box_part(parent: Node3D, part_name: String, dimensions: Vector3, at: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	part.mesh = mesh
	part.position = at
	part.material_override = material
	parent.add_child(part)

func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	return material

func _create_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0.0, 1.55, 0.0)
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0.0, 0.55, 4.2)
	camera_pivot.add_child(camera)
	camera.look_at(camera.global_position + Vector3(0.0, -0.8, -8.0))
	# Make the camera active only after it has entered the SceneTree.
	camera.current = true
	camera.make_current()
