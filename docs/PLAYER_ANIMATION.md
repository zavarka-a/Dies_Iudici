# Анимации героя

## Файлы

| Файл | Что это |
|---|---|
| `assets/characters/player/player_sheet_temp.png` | **временный** атлас, нарисован кодом |
| `assets/characters/player/player_sheet_temp.json` | разметка строк: `anim`, `dir`, `frames`, `fps`, `loop`; `temporary: true` |
| `tools/art/make_hero_sheet.js` | генератор атласа (Node + codixel) |
| `assets/characters/player/_preview/` | превью для проверки (в игру не импортируются, `.gdignore`) |

Вместо папок `idle/ walk/ …` из ТЗ используется **один атлас** — так меньше файлов и одна
текстура на героя. Папки можно завести, когда художник будет сдавать анимации по отдельности.

## Сетка атласа

- Кадр 64×64, **8 колонок** (кадры), **32 строки** = 8 анимаций × 4 направления.
- Порядок направлений в каждой анимации: `down, up, left, right` (right — зеркало left).
- Ноги в (32, 60) кадра во всех кадрах.
- `SpriteFrames` собирается в `tools/build_scenes.gd` из JSON через `AtlasTexture`;
  имена анимаций: `<anim>_<dir>`, например `walk_left`.

## Таблица анимаций

| Анимация | Кадров | FPS | Цикл | Событие на кадре | Состояние |
|---|---|---|---|---|---|
| `idle` | 4 | 6 | да | — | IDLE, DIALOGUE, DISABLED |
| `walk` | 8 | 10 | да | — | MOVE |
| `attack` | 6 | 14 | нет | 2 → `attack_hit` | ATTACK |
| `dodge` | 6 | 16 | нет | 5 → `dodge_end` | DODGE |
| `hurt` | 3 | 10 | нет | — | HURT |
| `cast` | 6 | 10 | нет | 3 → `cast_release` | CAST |
| `interact` | 4 | 8 | нет | 1 → `interact_contact` | INTERACT |
| `defeat` | 6 | 8 | нет | 5 → `defeat_landed` | DEFEATED |

Не сделано (P2): `run`, отдельные анимации для 8 направлений (диагонали используют ближайшую
из 4 — см. стабильный facing в [PLAYER_CONTROLLER.md](PLAYER_CONTROLLER.md)).

## Как работает переключение

- `PlayerAnimation.play_anim(base, dir, restart := false)` играет `base_dir`. Если меняется только
  направление цикличной анимации, текущий кадр сохраняется — шаг не «сбивается» на повороте.
- События кадров заданы в таблице `EVENTS` (`player_animation.gd`) и уходят сигналом
  `animation_event(name)`; контроллер ретранслирует их как `action_event`.
- По окончании нецикличной анимации — `action_finished(anim)`, контроллер возвращает `IDLE`
  (кроме `defeat`).
- Мигание при уроне — `AnimationPlayer` "hurt_flash" поверх любой анимации.

## Замена на финальную графику

1. Нарисовать атлас по той же сетке и сохранить как новый PNG.
2. Поправить константы `SHEET` и `SHEET_META` в `tools/build_scenes.gd` и, если нужно, кадры/FPS в JSON.
3. Запустить билдер: `godot --headless --path . --script res://tools/build_scenes.gd`.
4. Прогнать `tests/player_test.gd` — он проверяет имена анимаций и события кадров.
