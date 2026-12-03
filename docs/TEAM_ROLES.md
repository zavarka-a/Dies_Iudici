# Роли в команде (предварительно)

> Конкретные участники не назначены: состав команды пока неизвестен.
> Впишите имена, когда роли распределятся. Один человек может совмещать роли.

| Роль | Участник | Основные папки |
|---|---|---|
| Team Lead / Game Designer | — | `docs/`, `resources/` |
| Gameplay Programmer | — | `scripts/player/`, `scripts/combat/`, `scripts/enemies/`, `scenes/player/`, `scenes/enemies/`, `scenes/bosses/` |
| Systems Programmer | — | `scripts/alchemy/`, `scripts/inventory/`, `scripts/dialogues/`, `scripts/core/`, `autoload/` |
| Artist / Technical Artist | — | `assets/`, `shaders/` |
| Level Designer / Sound Designer | — | `scenes/levels/`, `assets/audio/`, `assets/environment/` |

## Team Lead / Game Designer

- Координация разработки.
- Проектирование игровых механик.
- Контроль сроков (джем 48 часов) и списка того, что режем.
- Баланс.
- Сюжетное направление.
- Подготовка защиты проекта.

## Gameplay Programmer

- Главный герой.
- Управление (через контексты `GameState`).
- Боевая система.
- Противники.
- Боссы.

## Systems Programmer

- Алхимия и дешифровка формул.
- Инвентарь.
- Заклинания.
- Диалоговая система (см. [DIALOGUE_DESIGN.md](DIALOGUE_DESIGN.md)).
- Игровые состояния (`GameState`).

## Artist / Technical Artist

- Спрайты и анимации.
- Окружение и тайлсеты (32×32).
- Дизеринг: ручной в ассетах и настройка шейдера (см. [DITHERING.md](DITHERING.md)).
- Портреты персонажей.
- Визуальные эффекты.

## Level Designer / Sound Designer

- Проектирование локаций.
- Расстановка игровых объектов.
- Освещение (PointLight2D, CanvasModulate).
- Музыка, звуковые эффекты, атмосфера (эмбиент).

## Чтобы не мешать друг другу

- Одну и ту же `.tscn` одновременно правит только один человек. Это самый частый источник конфликтов в Godot.
- `project.godot` (Input Map, autoload, настройки) меняет только Systems Programmer или Team Lead.
- Каждый работает в своей ветке `feature/...` (см. [DEVELOPMENT_PHASES.md](DEVELOPMENT_PHASES.md#git-ветки)).
