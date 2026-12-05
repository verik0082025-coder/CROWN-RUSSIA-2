# CROWN RUSSIA 2

A PC open-world role-play project built with **Godot 4**. This is an early development scaffold, not a finished game.

## Foundation
- Third-person 3D movement prototype.
- Data-driven content mods in `user://mods`.
- Vehicle manifests with model path, paint, wheels and performance data.
- Customization data model: paint, wheels, tint, engine and suspension.
- Plugin hook registry for future trusted GDScript extensions.
- Example vehicle mod and reusable template.

## Requirements
Godot 4.3 or newer. Open the folder containing `project.godot`, then press **F5**.

## Install a content mod
Copy a mod folder into `user://mods/<mod_id>/`. It must contain `mod.json`. See `mods/example_sedan/`, `mods/TEMPLATE/` and `docs/MODDING.md`.

Vehicle manifests can declare a GLB model and customization defaults. The current milestone discovers and catalogs vehicle definitions; vehicle spawning, driving and garage UI are next steps.

**Security:** content mods are data-only. Never execute scripts from unknown mods. Code plugins will be opt-in and trusted.

## Layout
- `scenes/` — game scenes
- `scripts/player/` — character controller
- `scripts/mods/` — mod discovery and validation
- `scripts/vehicles/` — customization data
- `scripts/plugins/` — plugin API foundation
- `mods/` — example and template packs
- `docs/` — developer guides

See [docs/ROADMAP.md](docs/ROADMAP.md).

CROWN RUSSIA 2 is an independent project and is not affiliated with Black Russia.
