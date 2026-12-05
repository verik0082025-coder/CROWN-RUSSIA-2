extends Node
## Discovers data-only mods. Mod scripts are deliberately never executed.

signal mod_loaded(mod_id: String, manifest: Dictionary)
signal mod_rejected(path: String, reason: String)

var loaded_mods: Dictionary = {}
var vehicles: Array[Dictionary] = []

func _ready() -> void:
	_scan_directory("res://mods")
	var user_root := "user://mods"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(user_root))
	_scan_directory(user_root)

func _scan_directory(root: String) -> void:
	var directory := DirAccess.open(root)
	if directory == null:
		return
	directory.list_dir_begin()
	var entry := directory.get_next()
	while entry != "":
		if directory.current_is_dir() and not entry.begins_with("."):
			var mod_root := root.path_join(entry)
			var manifest_path := mod_root.path_join("mod.json")
			if FileAccess.file_exists(manifest_path):
				_load_manifest(manifest_path, mod_root)
		entry = directory.get_next()
	directory.list_dir_end()

func _load_manifest(manifest_path: String, mod_root: String) -> void:
	var file := FileAccess.open(manifest_path, FileAccess.READ)
	if file == null:
		mod_rejected.emit(manifest_path, "Cannot read manifest")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		mod_rejected.emit(manifest_path, "mod.json must contain a JSON object")
		return
	var manifest: Dictionary = parsed
	var mod_id := str(manifest.get("id", ""))
	if mod_id.is_empty() or not mod_id.is_valid_identifier():
		mod_rejected.emit(manifest_path, "Invalid mod id")
		return
	if loaded_mods.has(mod_id):
		mod_rejected.emit(manifest_path, "Duplicate mod id: " + mod_id)
		return
	manifest["_root"] = mod_root
	loaded_mods[mod_id] = manifest
	var vehicle_list: Variant = manifest.get("vehicles", [])
	if vehicle_list is Array:
		for vehicle_variant in vehicle_list:
			if vehicle_variant is Dictionary:
				var vehicle: Dictionary = vehicle_variant.duplicate(true)
				vehicle["mod_id"] = mod_id
				vehicle["mod_root"] = mod_root
				vehicles.append(vehicle)
	mod_loaded.emit(mod_id, manifest)

func get_vehicle_catalog() -> Array[Dictionary]:
	return vehicles.duplicate(true)

func get_mod_list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for mod_id in loaded_mods:
		result.append(loaded_mods[mod_id].duplicate(true))
	return result

func load_vehicle_model(vehicle: Dictionary) -> Node3D:
	return ModAssetLoader.load_vehicle_model(vehicle)
