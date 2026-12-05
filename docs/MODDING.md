# CROWN RUSSIA 2 — Modding guide

## Install a content mod
1. Create a folder in the game's writable data directory: `user://mods/my_mod/`.
2. Put a `mod.json` manifest there.
3. Put your vehicle model (GLB recommended) and textures in that folder.
4. Set the manifest vehicle's `model` field to the model filename.
5. Restart the game. The mod manager discovers the manifest at startup.

In the Godot editor, use **Project > Open User Data Folder** to locate the writable data folder.

## Vehicle manifest
Each mod has a unique `id`, version and optional `vehicles` array. Every vehicle has an id, display name, category, relative model path, default customization and performance metadata.

The current milestone discovers and catalogs vehicle definitions. It does not yet spawn imported GLB vehicles or implement driving/garage UI.

## Customization fields
- `paint_color`: HTML color such as `#d71920`
- `wheel_style`: wheel preset identifier
- `window_tint`: 0.0–1.0
- `engine_stage`: 0–5
- `suspension_height`: -0.2–0.5
- `turbo_enabled`: true/false

`VehicleCustomization` serializes settings to a Dictionary for save files.

## Plugins
`PluginRegistry` provides named hooks for trusted GDScript extensions. Automatic plugin installation/loading and a permissions UI are not implemented yet.

Never install executable scripts from untrusted sources. Content mods should remain data-only.
