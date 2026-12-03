# Анимации героя (вид сбоку)

Одна анимация на действие; влево — отражение `VisualRoot`. Разметка —
`assets/adapted/characters/player/hero_side.json`, кадры — атлас `hero_side.png` (ячейка 112×96).

| Анимация | Кадры (источник) | FPS | Цикл | Статус |
|---|---|---|---|---|
| idle | idle 0–3 | 6 | да | настоящая |
| walk | run 0–11 | 9 | да | **временно**: бег замедлен |
| run | run 0–11 | 14 | да | настоящая |
| jump | jump 0–2 | 12 | нет | настоящая |
| fall | jump 3–4 | 8 | да | настоящая |
| land | crouch 1, 0 | 16 | нет | настоящая |
| attack | attack 0–5 | 14 | нет | настоящая (боя пока нет) |
| hurt | hurt 0–2 | 10 | нет | настоящая |
| dodge | crouch | 12 | нет | **временно** |
| cast | attack 0,1,1,0 | 8 | нет | **временно** |
| defeat | hurt + crouch | 6 | нет | **временно** |
| interact | crouch | 8 | нет | **временно** |
| climb | jump-climb 0–6 | 12 | нет | в запасе |

walk ↔ run переключаются с того же кадра, чтобы шаг не сбивался.

## События на кадрах (`PlayerAnimation.EVENTS`)

| Анимация | Кадр | Событие |
|---|---|---|
| attack | 3 | `attack_hit` |
| cast | 2 | `cast_release` (тратит эфир) |
| interact | 1 | `interact_contact` (вызывает `interact()` объекта) |
| dodge | 3 | `dodge_end` |
| defeat | 3 | `defeat_landed` |
| land | 1 | `landed` |

Приходят в контроллер через `animation_event`, наружу — `PlayerController.action_event`.

## Как заменить графику

1. Положить новые листы в `assets/external/...` или нарисовать атлас с той же ячейкой.
2. Обновить `hero_side.json` (номера кадров, fps, loop) — или `buildHero()` в `tools/art/adapt_assets.js`.
3. `godot --headless --path . --script res://tools/build_side.gd` — пересоберёт `hero_side_frames.tres`.
