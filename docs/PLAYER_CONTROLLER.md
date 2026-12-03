# Player Controller: архитектура

## Сцена `scenes/player/player.tscn`

Сцена генерируется `tools/build_scenes.gd` (`_build_player`). Правки, сделанные в редакторе,
перезапишутся при следующем запуске билдера — меняйте билдер или перестаньте его запускать.

```text
Player (CharacterBody2D, player_controller.gd, группа "player", слой Player, маска World)
├── VisualRoot (Node2D)
│   ├── Shadow (Sprite2D)                — радиальный эллипс 22×8 под ногами
│   └── AnimatedSprite2D (player_animation.gd) — offset (0, -28), ноги в начале координат
├── CollisionShape2D                     — капсула r4 h16, повёрнута 90°, в (0, -3): только ноги
├── InteractionArea (Area2D, player_interaction.gd) — круг r22 в (0, -8), маска Interactable
│   └── CollisionShape2D
├── Components (Node)
│   ├── PlayerStats (player_stats.gd)
│   ├── PlayerStateMachine (player_state_machine.gd)
│   └── PlayerMovement (player_movement.gd)
├── Markers (Node2D)
│   ├── SpellOrigin (Marker2D)           — (0, -26), точка вылета будущих заклинаний
│   └── InteractionOrigin (Marker2D)     — (0, 6)
└── AnimationPlayer                      — "hurt_flash" (мигание при уроне)
```

Origin героя — **у ног**: Y-сортировка в `World / LevelContainer / PlayerContainer` и в узле
`Objects` уровня сравнивает именно эту точку.

## Скрипты `scripts/player/`

| Файл | Класс | Отвечает за |
|---|---|---|
| `player_controller.gd` | `PlayerController` | склеивает компоненты: читает ввод через `GameState`, `move_and_slide`, направление, переходы состояний, реакции на события анимации и статов |
| `player_movement.gd` | `PlayerMovement` | разгон/торможение (`step`), рывок уклонения |
| `player_animation.gd` | `PlayerAnimation` | `play_anim(base, dir)`, события на кадрах, `action_finished` |
| `player_stats.gd` | `PlayerStats` | Vita / Aether / Stamina и сигналы |
| `player_state_machine.gd` | `PlayerStateMachine` | состояния и правила переходов |
| `player_interaction.gd` | `PlayerInteraction` | список объектов рядом и выбор цели |

## Передвижение

| Параметр (`PlayerMovement`, в инспекторе) | Значение |
|---|---|
| `max_speed` | 100 px/s |
| `acceleration` | 1000 px/s² |
| `deceleration` | 1400 px/s² (остановка за ~4 кадра, без скольжения) |
| `dodge_speed` / `dodge_time` | 230 px/s / 0.22 с |

- Всё в `_physics_process`, вектор ввода — `GameState.get_move_vector()` (уже нормализован:
  по диагонали не быстрее, проверено тестом: 100.0 px/s).
- `motion_mode = FLOATING` — вид сверху, без пола и гравитации.

## Направление (facing)

- 4 направления: `down / up / left / right`. `get_facing() -> Vector2`, `dir_name() -> StringName`,
  `set_facing(dir: Vector2)`, сигнал `facing_changed(dir_name)`.
- **Стабильность на диагонали:** если текущее направление — одна из двух составляющих диагонали,
  оно сохраняется. Ходьба вниз-вправо после «вниз» показывает `walk_down` без мигания.
- `get_aim_direction()` — направление на курсор мыши (подготовка к прицеливанию заклинаний; пока
  нигде не используется).

## Состояния (`PlayerStateMachine.State`)

| Состояние | Когда | Что можно |
|---|---|---|
| `IDLE` | стоит | всё |
| `MOVE` | идёт | всё |
| `ATTACK` | ЛКМ | ничего до конца анимации (урона нет — этап 03) |
| `DODGE` | Space | рывок в сторону ввода или взгляда |
| `CAST` | 1–4, есть инструмент и 10 эфира | эфир списывается на кадре `cast_release` |
| `HURT` | `take_damage` | короткий стан, мигание |
| `INTERACT` | E при цели | `interact()` цели на кадре `interact_contact` |
| `DIALOGUE` | `GameState` = DIALOGUE / CUTSCENE | ничего |
| `DISABLED` | `set_control_enabled(false)` | ничего |
| `DEFEATED` | Vita = 0 | ничего; выход только `revive_at(pos)` |

Правила (`can_transition`): `DEFEATED` терминальное (кроме `force`); `DEFEATED / DISABLED /
DIALOGUE` достижимы из любого; `HURT` — если не заблокирован; действия — только из `IDLE / MOVE`.

## Взаимодействие

- Базовый класс `Interactable` (`scripts/core/interactable.gd`, `Area2D` на слое Interactable):
  `can_interact(by)`, `interact(by)`, `get_interaction_text()`, `display_name`, `action_verb`,
  сигнал `interacted(by)`. Событие дублируется в шину: `GameEvents.interaction`.
- `PlayerInteraction` выбирает цель: ближайшая, с бонусом за то, что лежит по направлению взгляда.
  HUD показывает подсказку «[E] Прочитать: Рукопись».
- Тестовые объекты (`scripts/objects/`): рукопись, дверь (открывает проход, выключая коллизию),
  сундук (открывается один раз), залежь мефирита (только сигнал — добыча на этапе 05),
  алхимический инструмент (даёт `has_alchemy_tool`).

## Камера (`GameCamera`, `scripts/core/game_camera.gd`)

| Режим | Как включить | Поведение |
|---|---|---|
| `FOLLOW_PLAYER` | `follow(player)` (делает `main.spawn_player`) | плавно за героем в пределах уровня |
| `FIXED_ROOM` | `enter_room(rect)` / `leave_room()` | пределы = комната, вне её камера не выходит |
| `CUTSCENE` | `take_control()` / `release_control()` | камерой управляет сюжет |

Позиция всегда целая (нет дрожания пикселей), зум ×1…×3, тряска `add_trauma`.

## Совместимость с визуальной новеллой

`GameState.change_state(DIALOGUE)` → герой в `DIALOGUE`, скорость гасится, ввод игнорируется.
После `GAMEPLAY` — `IDLE` (или `DISABLED`, если управление было выключено вручную).
Портреты — `CharacterData` (см. [DIALOGUE_DESIGN.md](DIALOGUE_DESIGN.md)).

## Точки подключения следующих этапов

| Этап | Что подключать |
|---|---|
| 03 Бой | сигнал `action_event(&"attack_hit")` → хитбокс (слой PlayerHitbox); урон по герою — `stats.take_damage` |
| 05 Алхимия | `_try_cast` → настоящие заклинания из `SpellOrigin` по `get_aim_direction()`; `GameEvents.mineral_deposit_probed` |
| 06 Диалоги | `GameState` DIALOGUE и `CharacterData` |
