extends CharacterBody3D

const MOBILE_HUD = preload("res://scripts/player/mobile_hud.gd")

@export var walk_speed: float = 6.0
@export var sprint_speed: float = 10.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var touch_sensitivity: float = 0.006

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pivot: Node3D
var camera: Camera3D
var mobile_move := Vector2.ZERO
var mobile_sprint := false
var first_person := false
var body_mesh: MeshInstance3D
var _touch_look_id := -1
var _last_touch := Vector2.ZERO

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
	hud.movement_changed.connect(func(value: Vector2): mobile_move = value)
	hud.sprint_changed.connect(func(value: bool): mobile_sprint = value)
	hud.camera_toggle_requested.connect(_toggle_camera)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative.x, event.relative.y, mouse_sensitivity)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			var width := get_viewport().get_visible_rect().size.x
			var height := get_viewport().get_visible_rect().size.y
			if event.position.x > width * 0.43 and event.position.y > 95.0 and event.position.y < height - 155.0:
				_touch_look_id = event.index
				_last_touch = event.position
		else:
			if event.index == _touch_look_id:
				_touch_look_id = -1
	elif event is InputEventScreenDrag and event.index == _touch_look_id:
		var delta: Vector2 = event.position - _last_touch
		_last_touch = event.position
		_rotate_camera(delta.x, delta.y, touch_sensitivity)

func _rotate_camera(dx: float, dy: float, sensitivity: float) -> void:
	rotate_y(-dx * sensitivity)
	camera_pivot.rotate_x(-dy * sensitivity)
	camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(-65.0), deg_to_rad(50.0))

func _physics_process(delta: float) -> void:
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

func _toggle_camera() -> void:
	first_person = not first_person
	if first_person:
		camera.position = Vector3.ZERO
		camera_pivot.position = Vector3(0.0, 1.62, 0.0)
		body_mesh.visible = false
	else:
		camera_pivot.position = Vector3(0.0, 1.55, 0.0)
		camera.position = Vector3(0.0, 1.0, 5.0)
		body_mesh.visible = true

func _create_visual() -> void:
	body_mesh = MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.38
	mesh.height = 1.8
	body_mesh.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.16, 0.28, 0.62)
	body_mesh.material_override = material
	body_mesh.position.y = 0.9
	add_child(body_mesh)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)

func _create_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0.0, 1.55, 0.0)
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0.0, 1.0, 5.0)
	camera.current = true
	camera_pivot.add_child(camera)
	camera.look_at(Vector3(0.0, 1.2, 0.0))
