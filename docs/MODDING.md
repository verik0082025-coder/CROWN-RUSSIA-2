# CROWN RUSSIA 2 — Modding guide

## Install a content mod
1. Create a folder in the game's writable data directory: `user://mods/my_mod/`.
2. Put a `mod.json` manifest there.
3. Put your own or properly licensed vehicle model and its textures in that folder.
4. Set the manifest vehicle's `model` field to the model filename (for example, `vehicle.glb`).
5. Restart the game. The mod manager discovers the manifest at startup.

In the Godot editor, use **Project > Open User Data Folder** to locate the writable data folder.

## Vehicle model loading
- Supported runtime model formats: `.glb` and `.gltf`.
- Model paths are relative to the mod folder. Absolute paths and paths that escape the mod folder are rejected.
- Call `ModManager.load_vehicle_model(vehicle_dictionary)` with an entry returned by `ModManager.get_vehicle_catalog()`. It returns a `Node3D` on success or `null` if the model cannot be loaded.
- This loads the model scene only. It does not yet add a vehicle physics controller, driving input, garage UI, or automatic paint application.
- Use optimized mobile assets: keep polygon counts, texture dimensions, material count and draw calls reasonable for Android.

## Vehicle manifest
Each mod has a unique `id`, version and optional `vehicles` array. Every vehicle has an id, display name, category, relative model path, default customization and performance metadata. See `mods/TEMPLATE/mod.json`.

## Customization fields
- `paint_color`: HTML color such as `#d71920`
- `wheel_style`: wheel preset identifier
- `window_tint`: 0.0–1.0
- `engine_stage`: 0–5
- `suspension_height`: -0.2–0.5
- `turbo_enabled`: true/false

`VehicleCustomization` serializes settings to a Dictionary for save files. Applying these settings to imported meshes is a later integration step.

## Plugins and security
`PluginRegistry` provides named hooks for trusted GDScript extensions. Automatic plugin installation/loading and a permissions UI are not implemented yet.

Content mods are data-only. Never install executable scripts from untrusted sources. Only use models, textures and other assets that you created or have permission to use.


## BMW M5 CS (F90) built-in vehicle

Place the downloaded model at:

`mods/vehicles/bmw_m5_cs_f90.glb`

The game checks this path first and uses the existing vehicle controller, mobile controls, follow camera and collision body. If the file is absent, the procedural placeholder remains available.

Model credit required by its CC BY 4.0 license:

"This work is based on \"BMW M5 CS (F90)\" (https://sketchfab.com/3d-models/bmw-m5-cs-f90-8f74fb3420e24213aaeea33dc99450a3) by fvrenbld (https://sketchfab.com/890244234) licensed under CC-BY-4.0."



## BMW M5 CS (F90) model

Place the downloaded model at:

`mods/vehicles/bmw_m5_cs_f90.glb`

The game checks this path first and uses the existing vehicle controller, mobile controls, follow camera and collision body. If the file is absent, the procedural placeholder remains available.

Model credit required by its CC BY 4.0 license:

"This work is based on \"BMW M5 CS (F90)\" (https://sketchfab.com/3d-models/bmw-m5-cs-f90-8f74fb3420e24213aaeea33dc99450a3) by fvrenbld (https://sketchfab.com/890244234) licensed under CC-BY-4.0."
