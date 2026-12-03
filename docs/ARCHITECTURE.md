# Архитектура Dies Iudici

## Главная сцена `scenes/main.tscn`

```text
Main (Node, scripts/core/main.gd)
├── WorldViewportContainer (SubViewportContainer, масштаб целым числом)
│   └── WorldViewport (SubViewport 640×360, фильтр Nearest, привязка к пикселю)
│       ├── World (Node2D)
│       │   ├── LevelContainer   ← сюда загружается уровень (сейчас Sandbox)
│       │   ├── PlayerContainer  ← будущий главный герой
│       │   ├── Environment
│       │   └── Lighting
│       └── PostProcessing (CanvasLayer 10)
│           └── DitherRect (ColorRect + ordered_dithering.gdshader)
├── GameUILayer (CanvasLayer 10): HUD, Notifications, MenuContainer
├── DialogueLayer (CanvasLayer 20, скрыт вне DIALOGUE/CUTSCENE):
│   BackgroundContainer, PortraitContainer, DialogueBoxContainer, ChoicesContainer
└── TransitionLayer (CanvasLayer 30): Fade (затемнение для переходов)
```

**Зачем мир отделён.** Мир рисуется в своём SubViewport с внутренним разрешением 640×360,
и только к нему применяется дизеринг. UI, диалоги, портреты и текст лежат в CanvasLayer
основного окна, рисуются в его разрешении (база 1280×720) и остаются чёткими и детальными.

**Масштабирование** (`main.gd → _fit_world()`):
- окно масштабирует UI плавно (`stretch mode = canvas_items`, `aspect = keep`);
- мир растягивается **целым** множителем: 1280×720 → ×2, 1920×1080 → ×3, 2560×1440 → ×4, 3840×2160 → ×6;
- при нестандартном окне (например 1366×768) мир остаётся ×2 и центрируется с тёмной рамкой,
  а UI по-прежнему занимает весь экран.

Все контейнеры UI созданы с `mouse_filter = IGNORE`, чтобы пустые панели не перехватывали клики мыши.
Новым интерактивным элементам ставьте `STOP` только там, где нужен клик.

## Состояния игры: autoload `GameState`

Файл `autoload/game_state.gd`. Состояния:
`MAIN_MENU, GAMEPLAY, DIALOGUE, CUTSCENE, ALCHEMY, INVENTORY, PAUSED, LEVEL_COMPLETE`.

```gdscript
GameState.change_state(GameState.State.DIALOGUE)
GameState.restore_previous()            # вернуться в предыдущее состояние
GameState.state_changed.connect(...)    # сигнал (previous, current)
GameState.can_control_player()          # true только в GAMEPLAY
```

`PAUSED` ставит `get_tree().paused = true`. Мир (`WorldViewportContainer`) имеет режим
`PAUSABLE`, а Main и UI работают всегда (`ALWAYS`).

### Контексты ввода

Каждому состоянию соответствует набор разрешённых действий (`GameState.CONTEXTS`).
Код игры **не читает `Input` напрямую**, а спрашивает GameState:

```gdscript
var dir := GameState.get_move_vector()            # вне GAMEPLAY всегда ноль
if GameState.is_action_just_pressed(&"dodge"): ...
func _unhandled_input(e): if GameState.event_is_action_pressed(e, &"dialogue_next"): ...
```

Поэтому Space в диалоге листает реплику (`dialogue_next`), а не запускает уклонение (`dodge`).
Новое действие нужно добавить в Input Map и в нужный список контекста.

## Камера: `scripts/core/game_camera.gd` (`GameCamera`)

- плавное следование за `target`, скорость задаёт `follow_speed`;
- позиция всегда округляется до целого пикселя, поэтому нет субпиксельного дрожания;
- зум только целый (`zoom_level` 1–3), дробный зум ломает пиксельную сетку;
- границы локации: `set_bounds(Rect2)`;
- тряска: `add_trauma(0..1)`, сдвиг тоже округляется до целого пикселя;
- сюжетные сцены: `take_control(point, speed)` / `release_control()`;
- сигнал `view_moved(top_left_px)`: Main сдвигает по нему узор дизеринга,
  и узор «приклеен» к миру, а не к экрану.

Тип камеры (предварительно): 2D top-down с лёгким визуальным наклоном. Наклон делается
рисовкой (видны фасады стен и колонн), а не поворотом камеры.

## Палитра

`scripts/core/gothic_palette.gd` (`GothicPalette.AETHER` и т. д.) служит источником истины в коде.
Для художников палитра лежит в `assets/palettes/`: `.gpl` для Aseprite и GIMP, `.hex` для Lospec,
`.png` как образец.

## Тестовая сцена `scenes/sandbox/gothic_sandbox.tscn`

Технический полигон, а не уровень. Подробности и клавиши в [CONTROLS.md](CONTROLS.md#отладочные-клавиши-sandbox).
Если запустить её отдельно (F6), она сама встраивается в `main.tscn`.

## Служебные скрипты `tools/`

| Скрипт | Что делает |
|---|---|
| `tools/setup_project.gd` | записывает настройки окна и рендера, autoload и Input Map в `project.godot` |
| `tools/build_scenes.gd` | генерирует `main.tscn`, `gothic_sandbox.tscn` и PNG палитры |

```powershell
godot --headless --path . --script res://tools/setup_project.gd
godot --headless --path . --script res://tools/build_scenes.gd
```

⚠ `build_scenes.gd` **перезаписывает** обе сцены. После ручной правки сцен в редакторе
не запускайте его (или сначала перенесите правки в скрипт).

## Куда добавлять новое

| Что | Сцена | Скрипт | Данные |
|---|---|---|---|
| Герой | `scenes/player/` | `scripts/player/` | `resources/characters/` |
| Бой | — | `scripts/combat/` | — |
| Враги / боссы | `scenes/enemies/`, `scenes/bosses/` | `scripts/enemies/` | `resources/characters/` |
| Минералы, формулы, заклинания | `scenes/objects/`, `scenes/spells/` | `scripts/alchemy/` | `resources/minerals/`, `formulas/`, `spells/` |
| Инвентарь | `scenes/ui/` | `scripts/inventory/` | — |
| Диалоги | `scenes/dialogues/` | `scripts/dialogues/` | `resources/dialogues/` |
| Уровень 1 | `scenes/levels/level_01/` | `scripts/levels/` | — |
