# DIES IUDICI

Godot 4.7.2 game jam project (48h).

## Folder layout

| Folder | What goes there |
|---|---|
| `scenes/` | `main.tscn` (entry scene) and the rest of the `.tscn` files |
| `scenes/levels/` | levels / rooms |
| `scenes/actors/` | player, enemies, NPCs, props with logic |
| `scenes/ui/` | menus, HUD, dialogs |
| `scripts/` | `.gd` scripts not tied to one scene (scene scripts sit next to their `.tscn`) |
| `scripts/autoload/` | singletons (Game, Audio, Events…) |
| `scripts/components/` | reusable pieces (health, hitbox…) |
| `assets/sprites/` | 2D art |
| `assets/models/` | 3D models (`.glb`, `.blend`) |
| `assets/textures/` | textures, materials |
| `assets/audio/music/`, `assets/audio/sfx/` | music and sound effects |
| `assets/fonts/` | fonts |
| `assets/shaders/` | `.gdshader` files |
| `resources/` | `.tres` data (items, stats, configs) |
| `addons/` | Godot plugins |
| `builds/` | exported builds (not in git) |

File names: `snake_case` (`player.tscn`, `player.gd`).