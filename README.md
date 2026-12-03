# DIES IUDICI

Godot 4.7.2 game jam project (48h). 2D pixel art, builds for Windows (.exe) and Web (itch.io).

## Folder layout

| Folder | What goes there |
|---|---|
| `scenes/` | `main.tscn` (entry scene) and the rest of the `.tscn` files |
| `scenes/levels/` | levels / rooms |
| `scenes/actors/` | player, enemies, NPCs, props with logic |
| `scenes/ui/` | menus, HUD, dialogs |
| `scripts/` | `.gd` scripts not tied to one scene (scene scripts sit next to their `.tscn`) |
| `scripts/autoload/` | singletons (Game, Audio, EventsвЂ¦) |
| `scripts/components/` | reusable pieces (health, hitboxвЂ¦) |
| `assets/sprites/` | 2D art |
| `assets/textures/` | textures, materials |
| `assets/audio/music/`, `assets/audio/sfx/` | music and sound effects |
| `assets/fonts/` | fonts |
| `assets/shaders/` | `.gdshader` files |
| `resources/` | `.tres` data (items, stats, configs) |
| `addons/` | Godot plugins |
| `builds/` | exported builds (not in git) |

File names: `snake_case` (`player.tscn`, `player.gd`).
## Controls (Input Map)

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| `move_left/right/up/down` | WASD, arrows | left stick (deadzone 0.2), D-pad |
| `jump` | Space | A / Cross |
| `attack` | LMB, J | X / Square |
| `interact` | E | Y / Triangle |
| `pause` | Esc | Start |

Keys are bound by physical position, so WASD also works on AZERTY.
In code: `Input.get_vector("move_left", "move_right", "move_up", "move_down")`.
## Resolution

- Base (game) resolution: **640×360** (16:9). Draw all art and lay out UI for this size.
- Window opens at 1280×720 (×2). Fullscreen 1920×1080 = ×3, 4K = ×6.
- Stretch: `viewport` + `integer` scale + `keep` aspect: pixels stay sharp, black bars on non-16:9 screens.
- Texture filter: Nearest (no blur), 2D transforms snap to pixels.
- Renderer: Compatibility (works in browser and on Windows).
- Tile size suggestion: 16×16 (40×22.5 tiles on screen).