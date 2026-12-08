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
var camera_pivot: Node3D
var first_person_camera := false
var camera_yaw := 0.0
var camera_pitch := -0.18
var drifting := false
var handbrake_input := false
var smoke_emitters: Array[GPUParticles3D] = []
var engine_player: AudioStreamPlayer3D
var engine_playback: AudioStreamGeneratorPlayback
var engine_phase := 0.0
var wheels: Array[Node3D] = []
var front_wheels: Array[Node3D] = []
var wheel_base_rotations: Array[Vector3] = []
var imported_wheel_flags: Array[bool] = []
var wheel_spin_angles: Array[float] = []
var wheel_shader_materials: Array[ShaderMaterial] = []
var bmw_wheel_spin_angle := 0.0
var body_collision: CollisionShape3D

func _ready() -> void:
	_ensure_body_collision()
	_build_fallback_car()
	_build_camera()
	_create_engine_audio()
	set_physics_process(true)

func _ensure_body_collision() -> void:
	body_collision = CollisionShape3D.new()
	body_collision.name = "VehicleCollision"
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.05, 1.0, 4.55)
	body_collision.shape = shape
	body_collision.position = Vector3(0.0, 0.58, 0.0)
	add_child(body_collision)

func set_model(model: Node3D, model_scale: float = 0.25) -> void:
	if model == null:
		return
	if visual_root != null:
		visual_root.queue_free()
	wheels.clear()
	front_wheels.clear()
	wheel_base_rotations.clear()
	imported_wheel_flags.clear()
	wheel_spin_angles.clear()
	wheel_shader_materials.clear()
	bmw_wheel_spin_angle = 0.0
	visual_root = Node3D.new()
	visual_root.name = "VehicleVisual"
	add_child(visual_root)

	# Imported BMW geometry is rotated to face the vehicle's -Z forward axis.
	model.rotation = Vector3(0.0, PI * 0.5, 0.0)
	model.scale = Vector3.ONE * model_scale
	visual_root.add_child(model)

	# Recenter the imported mesh and put its lowest point just above the road.
	var bounds := _get_model_bounds(model, visual_root)
	if bounds.size.length() > 0.01:
		model.position -= Vector3(bounds.get_center().x, bounds.position.y - 0.08, bounds.get_center().z)
	_register_imported_wheels(model)
	if wheels.is_empty():
		_register_bmw_wheel_shader(model)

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


func _register_imported_wheels(model: Node3D) -> void:
	var wheel_names := [
		"wheel-fl", "wheel-fr", "wheel-bl", "wheel-br",
		"wheel-lf", "wheel-rf", "wheel-lr", "wheel-rr",
		"wheel-front-left", "wheel-front-right",
		"wheel-back-left", "wheel-back-right",
		"wheel-rear-left", "wheel-rear-right"
	]
	for node in model.find_children("*", "", true, false):
		if not node is Node3D:
			continue
		var wheel_node := node as Node3D
		var normalized_name := wheel_node.name.to_lower().replace("_", "-").replace(" ", "-")
		if not wheel_names.has(normalized_name):
			continue
		wheels.append(wheel_node)
		wheel_base_rotations.append(wheel_node.rotation)
		imported_wheel_flags.append(true)
		wheel_spin_angles.append(0.0)
		if normalized_name in ["wheel-fl", "wheel-fr", "wheel-front-left", "wheel-front-right"]:
			front_wheels.append(wheel_node)

	if not wheels.is_empty():
		print("CROWN: registered %d animated wheel pivots for %s" % [wheels.size(), model.name])


func _register_bmw_wheel_shader(model: Node3D) -> void:
	# The BMW GLB merges its wheel geometry into Object_20/29/66/67/76/77/78/79.
	# This shader rotates each tyre/brake/hub vertex around the nearest wheel centre.
	var shader_source := """
shader_type spatial;
render_mode cull_disabled;

uniform vec4 wheel_albedo : source_color = vec4(0.04, 0.04, 0.04, 1.0);
uniform float wheel_metallic = 0.0;
uniform float wheel_roughness = 0.8;
uniform float wheel_spin = 0.0;
uniform float steering_angle = 0.0;

const vec3 CENTER_0 = vec3(0.5012, 52.6928, 1.4139);
const vec3 CENTER_1 = vec3(0.5013, 46.4984, 1.4140);
const vec3 CENTER_2 = vec3(11.9910, 52.7684, 1.3533);
const vec3 CENTER_3 = vec3(11.9913, 46.4438, 1.3533);

void vertex() {
	float best_distance = distance(VERTEX, CENTER_0);
	int wheel_index = 0;
	float d1 = distance(VERTEX, CENTER_1);
	float d2 = distance(VERTEX, CENTER_2);
	float d3 = distance(VERTEX, CENTER_3);
	if (d1 < best_distance) {
		best_distance = d1;
		wheel_index = 1;
	}
	if (d2 < best_distance) {
		best_distance = d2;
		wheel_index = 2;
	}
	if (d3 < best_distance) {
		best_distance = d3;
		wheel_index = 3;
	}
	if (best_distance < 1.62) {
		vec3 center = CENTER_0;
		if (wheel_index == 1) {
			center = CENTER_1;
		} else if (wheel_index == 2) {
			center = CENTER_2;
		} else if (wheel_index == 3) {
			center = CENTER_3;
		}
		float steer = steering_angle if wheel_index >= 2 else 0.0;
		float cs = cos(steer);
		float sn = sin(steer);
		vec3 p = VERTEX - center;
		vec3 n = NORMAL;
		p = vec3(p.x * cs - p.y * sn, p.x * sn + p.y * cs, p.z);
		n = vec3(n.x * cs - n.y * sn, n.x * sn + n.y * cs, n.z);
		float cw = cos(wheel_spin);
		float sw = sin(wheel_spin);
		p = vec3(p.x * cw + p.z * sw, p.y, -p.x * sw + p.z * cw);
		n = vec3(n.x * cw + n.z * sw, n.y, -n.x * sw + n.z * cw);
		VERTEX = center + p;
		NORMAL = normalize(n);
	}
}

void fragment() {
	ALBEDO = wheel_albedo.rgb;
	METALLIC = wheel_metallic;
	ROUGHNESS = wheel_roughness;
}
"""
	var shader := Shader.new()
	shader.code = shader_source
	var target_names := ["Object_20", "Object_29", "Object_66", "Object_67", "Object_76", "Object_77", "Object_78", "Object_79"]
	for target_name in target_names:
		var node := model.find_child(target_name, true, false)
		if not node is MeshInstance3D:
			continue
		var wheel_mesh := node as MeshInstance3D
		if wheel_mesh.mesh == null or wheel_mesh.mesh.get_surface_count() == 0:
			continue
		var original_material := wheel_mesh.get_active_material(0)
		var albedo := Color(0.04, 0.04, 0.04, 1.0)
		var metallic := 0.0
		var roughness := 0.8
		if original_material is StandardMaterial3D:
			albedo = original_material.albedo_color
			metallic = original_material.metallic
			roughness = original_material.roughness
		var animated_material := ShaderMaterial.new()
		animated_material.shader = shader
		animated_material.set_shader_parameter("wheel_albedo", albedo)
		animated_material.set_shader_parameter("wheel_metallic", metallic)
		animated_material.set_shader_parameter("wheel_roughness", roughness)
		wheel_mesh.material_override = animated_material
		wheel_shader_materials.append(animated_material)

	if not wheel_shader_materials.is_empty():
		print("CROWN: enabled vertex wheel animation on %d BMW mesh parts" % wheel_shader_materials.size())
	else:
		push_warning("CROWN: could not find BMW wheel meshes for animation")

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

func set_handbrake(value: bool) -> void:
	handbrake_input = value

func set_controls(throttle: float, steering: float) -> void:
	throttle_input = clampf(throttle, -1.0, 1.0)
	steering_input = clampf(steering, -1.0, 1.0)

func set_active(value: bool) -> void:
	active = value
	if follow_camera != null:
		follow_camera.current = value
	if not value:
		set_controls(0.0, 0.0)

func toggle_camera() -> void:
	first_person_camera = not first_person_camera
	camera_yaw = 0.0
	camera_pitch = -0.18
	_update_camera_transform()

func drag_camera(delta: Vector2) -> void:
	camera_yaw -= delta.x * 0.006
	if first_person_camera:
		camera_yaw = clampf(camera_yaw, -1.05, 1.05)
		camera_pitch = clampf(camera_pitch - delta.y * 0.004, -0.28, 0.24)
	else:
		camera_pitch = clampf(camera_pitch - delta.y * 0.004, -0.55, 0.18)
	_update_camera_transform()

func _update_camera_transform() -> void:
	if camera_pivot == null:
		return
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	if first_person_camera:
		camera_pivot.position = Vector3(0.0, 1.48, -0.48)
		follow_camera.position = Vector3.ZERO
		follow_camera.rotation = Vector3.ZERO
	else:
		camera_pivot.position = Vector3(0.0, 1.45, 0.0)
		follow_camera.position = Vector3(0.0, 1.0, 7.2)
		follow_camera.rotation = Vector3(-0.12, 0.0, 0.0)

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
	var lateral_drift := (absf(steering) > 0.48 or (handbrake_input and absf(steering) > 0.16)) and absf(speed) > 8.0
	drifting = lateral_drift and absf(speed) > 10.0
	if handbrake_input and absf(speed) > 2.0:
		speed = move_toward(speed, 0.0, acceleration * 0.48 * delta)
	for smoke in smoke_emitters:
		smoke.emitting = drifting
	velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") * delta
	move_and_slide()
	bmw_wheel_spin_angle = fposmod(bmw_wheel_spin_angle - speed * delta / 0.34, TAU)
	for animated_material in wheel_shader_materials:
		if is_instance_valid(animated_material):
			animated_material.set_shader_parameter("wheel_spin", bmw_wheel_spin_angle)
			animated_material.set_shader_parameter("steering_angle", -steering * 0.38)
	for i in range(wheels.size()):
		var wheel := wheels[i]
		if not is_instance_valid(wheel):
			continue
		wheel_spin_angles[i] = fposmod(wheel_spin_angles[i] - speed * delta / 0.34, TAU)
		wheel.rotation = wheel_base_rotations[i]
		if front_wheels.has(wheel):
			wheel.rotate_object_local(Vector3.UP, -steering * 0.38)
		if imported_wheel_flags[i]:
			# GLB wheel pivots use their local Z axis as the axle.
			wheel.rotate_object_local(Vector3.FORWARD, wheel_spin_angles[i])
		else:
			wheel.rotation.x += wheel_spin_angles[i]
	_update_engine_audio()

func _create_engine_audio() -> void:
	engine_player = AudioStreamPlayer3D.new()
	engine_player.name = "BMWEngineSound"
	engine_player.volume_db = -9.0
	engine_player.max_distance = 85.0
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = 22050.0
	generator.buffer_length = 0.25
	engine_player.stream = generator
	add_child(engine_player)
	engine_player.play()
	engine_playback = engine_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _update_engine_audio() -> void:
	if engine_playback == null:
		return
	var frames := mini(engine_playback.get_frames_available(), 512)
	if frames <= 0:
		return
	var samples := PackedVector2Array()
	samples.resize(frames)
	var frequency := 48.0 + absf(speed) * 5.2
	var volume := 0.0 if not active else (0.025 + minf(absf(speed) / max_speed, 1.0) * 0.075)
	if active and throttle_input > 0.05:
		volume *= 1.25
	for i in range(frames):
		engine_phase += TAU * frequency / 22050.0
		if engine_phase > TAU:
			engine_phase -= TAU
		var wave := sin(engine_phase) * 0.72 + sin(engine_phase * 2.0) * 0.20 + sin(engine_phase * 3.0) * 0.08
		var sample := clampf(wave * volume, -0.95, 0.95)
		samples[i] = Vector2(sample, sample)
	engine_playback.push_buffer(samples)

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.name = "VehicleCameraPivot"
	camera_pivot.position = Vector3(0.0, 1.45, 0.0)
	add_child(camera_pivot)
	follow_camera = Camera3D.new()
	follow_camera.name = "VehicleCamera"
	follow_camera.position = Vector3(0.0, 1.0, 7.2)
	follow_camera.rotation = Vector3(-0.12, 0.0, 0.0)
	follow_camera.current = false
	camera_pivot.add_child(follow_camera)
	_create_drift_smoke()

func _create_drift_smoke() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	var smoke_material := StandardMaterial3D.new()
	smoke_material.albedo_color = Color(0.72, 0.74, 0.76, 0.42)
	smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sphere.material = smoke_material
	for x in [-0.88, 0.88]:
		var particles := GPUParticles3D.new()
		particles.name = "DriftSmoke"
		particles.amount = 36
		particles.lifetime = 1.1
		particles.emitting = false
		particles.position = Vector3(x, 0.42, 1.55)
		particles.draw_pass_1 = sphere
		var process := ParticleProcessMaterial.new()
		process.direction = Vector3(0.0, 1.0, 0.0)
		process.spread = 32.0
		process.initial_velocity_min = 0.8
		process.initial_velocity_max = 2.2
		process.gravity = Vector3(0.0, 0.7, 0.0)
		process.scale_min = 0.55
		process.scale_max = 1.25
		process.color = Color(0.78, 0.80, 0.82, 0.55)
		particles.process_material = process
		add_child(particles)
		smoke_emitters.append(particles)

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
			wheel_base_rotations.append(wheel.rotation)
			imported_wheel_flags.append(false)
			wheel_spin_angles.append(0.0)

func _add_box(parent: Node3D, node_name: String, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.material_override = material
	mesh_node.position = at
	parent.add_child(mesh_node)
