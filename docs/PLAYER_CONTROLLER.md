# Контроллер героя (вид сбоку)

Сцена `scenes/player/player.tscn` строится `tools/build_side.gd`.

```
Player (CharacterBody2D, player_controller.gd)   слой 2 Player, маска 1 World + 7 OneWayPlatform
├── VisualRoot (Node2D)                          scale.x = ±1 — разворот
│   └── AnimatedSprite2D (player_animation.gd)
├── CollisionShape2D                             10×38, низ на ступнях
├── InteractionArea (Area2D, player_interaction.gd)  52×40, ищет Interactable (слой 3)
├── GroundCheck (RayCast2D)                      вниз 8 px, только слой 7 — «стою на настиле?»
├── Components
│   ├── PlayerStats
│   ├── PlayerStateMachine
│   └── PlayerMovement                           все числа движения — здесь, в Инспекторе
├── Markers
│   ├── SpellOrigin
│   └── InteractionOrigin
├── HeroGlow (PointLight2D)                      слабый тёплый ореол, чтобы силуэт читался в темноте
└── AnimationPlayer                              hurt_flash
```

## Движение (`PlayerMovement`, всё `@export`)

| Параметр | Значение | |
|---|---|---|
| `run_speed` | 150 | скорость бега (по умолчанию) |
| `walk_speed` | 70 | шаг — с зажатым Ctrl |
| `acceleration` | 1200 | |
| `deceleration` | 1500 | |
| `air_control` | 0.8 | множитель разгона в воздухе |
| `gravity` | 900 | |
| `jump_velocity` | 300 | полный прыжок ≈ 48 px (3 тайла) — измерено тестом |
| `max_fall_speed` | 600 | |
| `fall_gravity_multiplier` | 1.35 | падение тяжелее подъёма |
| `jump_cut` | 0.45 | отпустил Space — подъём обрезается (короткий прыжок) |
| `coyote_time` | 0.10 | прыжок ещё возможен 0.1 с после схода с края |
| `jump_buffer` | 0.12 | нажатие за 0.12 с до земли запоминается |
| `dodge_speed` / `dodge_time` | 220 / 0.25 | заготовка уклонения |

Спуск сквозь одностороннюю платформу: **вниз (S) + Space**, если `GroundCheck` видит настил
(маска слоя 7 отключается на 0.25 с).

## Состояния (`PlayerStateMachine`)

`IDLE, WALK, RUN, JUMP, FALL, LAND, INTERACT, ATTACK, DODGE, CAST, HURT, DIALOGUE, DISABLED, DEFEATED`

| Группа | Состояния | Поведение |
|---|---|---|
| FREE | IDLE, WALK, RUN, JUMP, FALL, LAND | читается ввод, физика ходьбы/прыжка; переходы — по скорости и `is_on_floor()` |
| ACTIONS | INTERACT, ATTACK, DODGE, CAST, HURT | заканчиваются вместе с анимацией → IDLE |
| LOCKS | DIALOGUE, DISABLED, DEFEATED | ввод игнорируется |

Полностью реализованы: IDLE, WALK, RUN, JUMP, FALL, LAND, INTERACT, DISABLED (и DIALOGUE).
ATTACK, DODGE, CAST, HURT, DEFEATED — анимация и блокировка без боевой логики (этапы 03–05).
LAND включается после падения быстрее `land_anim_speed` (220 px/с) без бега.

## Ввод

Только через `GameState` (`is_action_pressed / is_action_just_pressed / get_move_axis`): в диалоге,
паузе, меню игровые действия не читаются. После смены состояния `just_pressed` один кадр
игнорируется — Space, пролиставший последнюю реплику, не превращается в прыжок.

## API

```gdscript
player.set_control_enabled(false)    # кат-сцена, переход между комнатами → DISABLED
player.get_facing_sign()             # -1 / 1
player.get_aim_direction()           # на курсор, для заклинаний
player.place_at(pos, face)           # вход в комнату
player.revive_at(pos)
```

Сигналы: `facing_changed`, `action_event(name)` (attack_hit, cast_release, interact_contact,
landed…), `interaction_target_changed(target)`, `landed(fall_speed)`.

## Камера (`scripts/core/game_camera.gd`)

Режимы `FOLLOW_PLAYER` (сглаживание по X/Y, опережение по взгляду 40 px, мёртвая зона по
вертикали 40 вверх / 24 вниз, высота «якоря» меняется при приземлении), `FIXED_ROOM`
(неподвижный кадр по центру границ — комната 04). `BOSS_ROOM`, `CUTSCENE`, `DIALOGUE` —
переключатели-заготовки. Позиция камеры округляется до пикселя; границы — `CameraBounds`
комнаты.

## Тесты

`godot --path . --script res://tests/side_test.gd` — 45 проверок (бег, шаг, прыжок, переменная
высота, койот, настил вверх/вниз, взаимодействие, диалог, блокировка, статы, 4 перехода
между комнатами, дверь, камера FIXED_ROOM) + скриншоты в `user://side/`.
