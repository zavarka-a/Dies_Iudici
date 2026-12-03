# Отчёт: этап 02 — главный герой и визуальная идентичность

Дата: 2026-12-04. Godot 4.7.2, Compatibility. Коммит локальный, в GitHub **не отправлен**.

## Итог в двух словах

Герой ходит, поворачивается, сталкивается со стенами, проходит арку и дверь, взаимодействует
с 5 объектами, имеет Vita / Aether / Stamina, 10 состояний и блокировку управления для диалогов.
Камера умеет FOLLOW_PLAYER / FIXED_ROOM / CUTSCENE. Есть Player Sandbox и автотест.
**Вся графика героя и окружения — временная**, нарисована кодом; нужен художник.

## Созданные файлы

| Группа | Файлы |
|---|---|
| Сцены | `scenes/player/player.tscn`, `scenes/sandbox/player_sandbox.tscn` |
| Герой | `scripts/player/player_controller.gd`, `player_movement.gd`, `player_animation.gd`, `player_stats.gd`, `player_state_machine.gd`, `player_interaction.gd` |
| Ядро | `autoload/game_events.gd` (шина событий), `scripts/core/interactable.gd` |
| Объекты | `scripts/objects/manuscript.gd`, `door.gd`, `chest.gd`, `mineral_deposit.gd`, `alchemy_tool_pickup.gd` |
| Уровень / UI | `scripts/levels/player_sandbox.gd`, `water_anim.gd` (свечение — `mineral_glow.gd` этапа 01); `scripts/ui/game_hud.gd` |
| Диалоги | `scripts/dialogues/character_data.gd`, `resources/characters/protagonist.tres`, `assets/portraits/protagonist/README.md` |
| Графика (временная) | `assets/characters/player/player_sheet_temp.png` + `.json`, `assets/environment/sandbox/*.png` (19 PNG, из них 4 кадра воды), превью в `assets/characters/player/_preview/` |
| Референсы | `assets/references/characters/ref04_main_character.webp`, `assets/references/environments/ref01…ref03` |
| Инструменты | `tools/art/make_hero_sheet.js`, `make_sandbox_props.js`, `hero_from_reference.js` |
| Тест | `tests/player_test.gd` |
| Документы | `docs/PLAYER_DESIGN.md`, `PLAYER_CONTROLLER.md`, `PLAYER_ANIMATION.md`, `LOCATION_ART_GUIDE.md`, `PHASE_02_REPORT.md` |

## Изменённые файлы

| Файл | Что изменено |
|---|---|
| `project.godot`, `tools/setup_project.gd` | автозагрузка `GameEvents`, имена 6 слоёв физики |
| `tools/build_scenes.gd` | сборка героя и Player Sandbox; `main` стартует с Player Sandbox; Y-сортировка контейнеров; HUD; `color_levels` 12 |
| `scenes/main.tscn`, `scenes/sandbox/gothic_sandbox.tscn` | пересобраны билдером |
| `scripts/core/main.gd` | `spawn_player`, `get_player`, сигнал `player_spawned`, `skip_start_level` |
| `scripts/core/game_camera.gd` | режимы `FOLLOW_PLAYER / FIXED_ROOM / CUTSCENE`, `enter_room / leave_room` |
| `scripts/core/gothic_palette.gd`, `assets/palettes/*` | палитра этапа 02 (14 цветов); цвета этапа 01 оставлены как UI |
| `tests/smoke_test.gd` | явно грузит `gothic_sandbox.tscn` (стартовый уровень сменился) |
| `README.md`, `docs/ART_DIRECTION.md`, `CONTROLS.md`, `DIALOGUE_DESIGN.md`, `DITHERING.md`, `DEVELOPMENT_PHASES.md` | обновлены под этап 02 |

## Сцена героя и контроллер

Структура сцены, состояния, передвижение, взаимодействие, камера — в
[PLAYER_CONTROLLER.md](PLAYER_CONTROLLER.md). Коротко: `PlayerController` (CharacterBody2D)
собирает компоненты `PlayerMovement`, `PlayerStats`, `PlayerStateMachine`, `PlayerAnimation`,
`PlayerInteraction`; ввод только через `GameState`; коллизия — капсула у ног.

## Анимации

8 анимаций × 4 направления в одном временном атласе 64×64: idle 4, walk 8, attack 6, dodge 6,
hurt 3, cast 6, interact 4, defeat 6 кадров. Таблица с FPS и событиями — [PLAYER_ANIMATION.md](PLAYER_ANIMATION.md).
Не сделано: run, анимации для 8 направлений (P2).

## Палитра и референсы

14 цветов: [ART_DIRECTION.md](ART_DIRECTION.md#палитра-этап-02). Как применены референсы:

- **ref04 (герой):** силуэт, цвета (кожаный плащ, багровый шарф, тёмные волосы), сумка, повязки.
  Пикселизация концепта дала грязный результат — оставлена только как превью для художника.
- **ref01 (интерьер):** тёплое пятно фонаря с тенями на холодном камне в песочнице.
- **ref02 (озеро):** вода по кадрам, туман, лунная `CanvasModulate`.
- **ref03:** в проекте лежит **деревня**, а ТЗ описывает городские ворота под дождём — несовпадение.

## Тестовое окружение и запуск

`scenes/sandbox/player_sandbox.tscn`, 960×640: южный зал и северная комната за стеной с аркой и
дверью; колонны, опоры, ящик, сундук, рукопись, мефирит со свечением, инструмент, фонарь с
тенями, вода, туман.

- **F5** в редакторе: грузится `main.tscn` → Player Sandbox.
- Или открыть `player_sandbox.tscn` и **F6** (сцена сама поднимет `main`).
- Клавиши: [CONTROLS.md](CONTROLS.md#отладочные-клавиши-player-sandbox-этап-02).

## Что проверено

`tests/player_test.gd` (нужно окно), 41 проверка: спавн, слежение камеры, цепочка Y-сортировки,
движение и анимация, скорость 100, остановка без скольжения, диагональ не быстрее и без мигания
направления, стена, арка, закрытая/открытая дверь, рукопись, мефирит, сундук, заклинание без
инструмента и с ним (эфир 100 → 90), атака и событие `attack_hit`, уклонение, урон → HURT,
лечение, DEFEATED и блок ввода, воскрешение, DIALOGUE, DISABLED, FIXED_ROOM, целые пиксели
камеры, FPS. Плюс `tests/smoke_test.gd` этапа 01 — `SMOKE OK` после правки.

Результаты прогонов `player_test.gd`, честно:

| Прогоны | Результат |
|---|---|
| 3 | все 41 проверка прошли |
| 2 | падали 4 и 3 проверки, **разные** (подбор инструмента/заклинание/`attack_hit`; проход открытой двери/рукопись/воскрешение) |
| 3 | окно теста закрылось посреди прогона без ошибки в логе — результата нет |

Причина нестабильности **не установлена**. Во втором упавшем прогоне дверь переключилась 3 раза
вместо одного — похоже, до героя доходил лишний ввод `interact` или устаревшая цель. Тест
открывает видимое окно, и реальный ввод в него (клик, клавиша, закрытие) может влиять на
результат; это не доказано. В тест добавлены подробности к этим проверкам для разбора.

Глазами проверено по скриншотам: герой читается на полу, тень, свет фонаря, мефирит, дизеринг
не превращает пол в шум после `color_levels` 12.

## Производительность (измерено)

GTX 1650, 1280×720, Compatibility, 3 с ходьбы по кругу: **60.4 FPS** в среднем, худший кадр
17–20 мс, 23–27 draw calls.

## Временные ассеты

- Спрайт героя `player_sheet_temp.png` (нарисован кодом, не финальный, **не утверждён**).
- Все пропсы и тайлы `assets/environment/sandbox/`.
- HUD (полоски, подсказка, уведомления) — техническая заглушка.

## Чего не хватает из графики

- Финальный спрайт героя (атлас 64×64 по сетке `PLAYER_ANIMATION.md`).
- Портреты героя, 6 эмоций (`assets/portraits/protagonist/README.md`).
- Тайлсеты локаций, анимации окружения.
- Правильный референс «городские ворота под дождём» (ref03 сейчас — деревня).

## Известные проблемы

- Нестабильность `player_test.gd` (см. выше).
- `PointLight2D` с тенями: occluder-ы стоят на самих объектах, местами объект затеняет себя.
- Дождь, улучшенный туман, run, 8 направлений анимаций — не сделаны (P2).
- Stamina не тратится (уклонение бесплатное) — решение на этапе 03.
- `player.tscn`, `main.tscn` и песочницы генерируются `tools/build_scenes.gd`: ручные правки в
  редакторе затрутся при следующей сборке.

## Чек-лист (§26)

| Пункт | Статус |
|---|---|
| Концепт проанализирован, дизайн сохранён | ✅ силуэт и цвета; графика временная |
| Спрайт, 4 направления, Idle/Walk/Attack/Dodge/Hurt/Cast/Defeat/Interact | ✅ временные |
| Run | ❌ P2 |
| Сцена Player, контроллер, 8-направленное движение, нормализация диагонали | ✅ |
| Коллизии, направление, переключение анимаций, состояния | ✅ |
| Камера, Vita, Aether, Stamina | ✅ (Stamina без расхода) |
| Взаимодействие, блокировка управления | ✅ |
| Референсы изучены, палитра, единый масштаб, пиксельная чёткость | ✅ |
| Дизеринг, освещение героя, контраст силуэта, камера проверены | ✅ по скриншотам |
| Гид по локациям | ✅ |
| Структура портретов, CharacterData, отдельное разрешение портретов, блок управления в диалоге | ✅ (портретов нет) |
| Player Sandbox, движение, стены, проёмы, Y-сорт, анимации, объекты, статы, блок, камера | ✅ автотест |
| Производительность | ✅ измерена |
| Критические ошибки исправлены | ⚠️ нестабильный тест не разобран |

## Перенесено на следующие этапы

- 03 Бой: хитбоксы по `attack_hit`, урон, блок, расход Stamina, hit-stop.
- 05 Алхимия: настоящие заклинания из `SpellOrigin`, добыча мефирита.
- 06 Диалоги: окно, портреты, реплики на `CharacterData`.
- Финальная графика героя и портретов (художник).
- P2: run, 8 направлений, дождь, вода и туман получше.
