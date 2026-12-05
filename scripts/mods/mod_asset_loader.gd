extends RefCounted
class_name ModAssetLoader
## Loads user-provided GLB/GLTF vehicle models from a mod folder.
## Mod scripts are never executed. Model paths are restricted to the mod's own folder.

static func load_vehicle_model(vehicle: Dictionary) -> Node3D:
	var mod_root := str(vehicle.get("mod_root", "")).simplify_path()
	var relative_model := str(vehicle.get("model", "")).strip_edges()

	if mod_root.is_empty() or relative_model.is_empty():
		push_warning("CROWN: vehicle is missing mod_root or model path")
		return null

	if relative_model.begins_with("/") or relative_model.contains(":"):
		push_warning("CROWN: absolute model paths are not allowed")
		return null

	var full_path := mod_root.path_join(relative_model).simplify_path()
	if not full_path.begins_with(mod_root + "/"):
		push_warning("CROWN: model path escapes its mod folder: " + relative_model)
		return null

	var extension := full_path.get_extension().to_lower()
	if extension not in ["glb", "gltf"]:
		push_warning("CROWN: only .glb and .gltf vehicle models are supported")
		return null

	if not FileAccess.file_exists(full_path):
		push_warning("CROWN: vehicle model not found: " + full_path)
		return null

	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(full_path, state)
	if error != OK:
		push_warning("CROWN: failed to import vehicle model (%s): %s" % [error, full_path])
		return null

	var generated: Node = document.generate_scene(state)
	if generated is Node3D:
		return generated as Node3D

	if generated != null:
		generated.free()
	push_warning("CROWN: imported vehicle root is not Node3D: " + full_path)
	return null
