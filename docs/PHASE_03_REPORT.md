# Отчёт: этап 03 — бой и уровень 01 «Dies Mortis — Забытая дорога»

Дата: 2026-12-04. Godot 4.7.2, Compatibility. Изменения **не закоммичены** (последний коммит — этап 02).

Метки: **[утв.]** — требование ТЗ этапа 03, **[предл.]** — решение разработчика, **[врем.]** — временный ассет,
**[нет]** — не реализовано, **[изв.]** — известная проблема.

## Итог в двух словах

Первый уровень проходится от пробуждения на берегу до титров «Конец первого уровня»: 11 комнат,
ближний бой, 2 типа врагов и тренировочная мишень, босс CUSTOS с двумя фазами, расшифровка формул
(ключевое слово джема «Дешифровка»), заклинания Aether Orb и Noctis, VN-диалоги с портретом героя,
HUD, кодекс, контрольные точки, экран поражения, музыка и звуки по шинам. Сквозной автотест проходит уровень
в двух вариантах (с тайником и без) — результаты в [TEST_REPORT.md](TEST_REPORT.md).
**Живого прохождения человеком не было**; звук и часть графики временные; экспорт `.exe` не делался.

## Что сделано

| Область | Состояние | Документ |
|---|---|---|
| Бой героя: связка из 2 ударов, блок, уклонение с неуязвимостью, лечение бинтом, hit-stop, тряска, отбрасывание | [утв.] сделано | [COMBAT_DESIGN.md](COMBAT_DESIGN.md) |
| Hollow Wanderer (ближний бой), Aether Husk (дальний, сгусток), тренировочная мишень | [утв.] сделано | [ENEMY_DESIGN.md](ENEMY_DESIGN.md) |
| CUSTOS: 300 HP, 3 атаки, оболочка, оглушение, фаза 2 при 50 %, сброс при поражении героя | [утв.] сделано | [BOSS_DESIGN.md](BOSS_DESIGN.md) |
| Уровень: 11 комнат, тайная келья, решётки боёв, печать эфира, святилище, финал | сделано, планировка [предл.] | [LEVEL_01_DESIGN.md](LEVEL_01_DESIGN.md), [LEVEL_01_MAP.md](LEVEL_01_MAP.md) |
| Алхимия: мефирит и ноктариум, жилы, Clavis Aetheris, Sigillum Antiquum (×0,75 эфира) | сделано | [ALCHEMY_DESIGN.md](ALCHEMY_DESIGN.md) |
| Дешифровка: 3 кольца символов, ошибки не тратят руду, подсказка после 2 ошибок | сделано | [DECIPHER_SYSTEM.md](DECIPHER_SYSTEM.md) |
| Заклинания Aether Orb и Noctis, слоты 1–4 | сделано | [SPELL_BALANCE.md](SPELL_BALANCE.md) |
| Диалоги и монологи с портретом, записки, кодекс (Tab/I) | сделано | [DIALOGUE_DESIGN.md](DIALOGUE_DESIGN.md) |
| HUD (Vita / Aether / Stamina / мефирит / слоты / полоса босса), пауза, подсказки | сделано | [CONTROLS.md](CONTROLS.md) |
| Контрольные точки и экран поражения (без сюжетного «воскрешения») | [утв.] сделано | [COMBAT_DESIGN.md](COMBAT_DESIGN.md) |
| Аудио: шины Master / Music / SFX / Ambience / UI, 7 петель музыки, 3 эмбиента, 37 эффектов | сделано, звук [врем.] | [ASSET_CREDITS.md](ASSET_CREDITS.md) |

## Созданные файлы

| Группа | Файлы |
|---|---|
| Автозагрузки | `autoload/progress.gd`, `audio_manager.gd`, `combat_fx.gd`, `dialogue.gd` |
| Бой | `scripts/combat/health_component.gd`, `hitbox.gd`, `hurtbox.gd`, `projectile.gd`, `aether_wave.gd`; `scripts/player/player_combat.gd` |
| Враги и босс | `scripts/enemies/enemy_base.gd`, `aether_husk.gd`; `scripts/bosses/custos.gd`; сцены `scenes/enemies/*.tscn` (3), `scenes/bosses/custos.tscn`, `aether_wave.tscn` |
| Алхимия и заклинания | `scripts/alchemy/alchemy_symbols.gd`, `formula_data.gd`, `spell_data.gd`; `scripts/spells/noctis_shell.gd`; `resources/formulas/*.tres` (2), `resources/spells/*.tres` (2); `scenes/spells/aether_orb.tscn`, `noctis.tscn` |
| Уровень | `scenes/levels/level_01/room_01_shore … room_11_outskirts.tscn` (11); `scripts/levels/encounter.gd`, `boss_arena.gd`, `item_barrier.gd`, `level_end.gd` |
| Объекты | `scripts/objects/aether_seal.gd`, `alchemy_table.gd`, `breakable_wall.gd`, `checkpoint.gd`, `event_trigger.gd`, `gate.gd`, `pickup.gd`, `training_dummy.gd`; `scenes/objects/gate.tscn`, `pickup.tscn` |
| Интерфейс | `scripts/ui/dialogue_box.gd`, `decipher_ui.gd`, `codex_ui.gd`, `defeat_screen.gd`, `end_screen.gd` + сцены `scenes/ui/*.tscn` (5) |
| Графика | `assets/adapted/characters/enemies/*`, `characters/bosses/*`, `effects/{aether_wave,aether_death,aether_ring,husk_bolt}.*`, `environment/backgrounds/forest_*.png`; `assets/portraits/protagonist/hero_neutral.png`; `resources/effects/aether_death_frames.tres` |
| Звук [врем.] | `assets/audio/music/*.wav` (7), `ambience/*.wav` (3), `sfx/*.wav` (37) |
| Инструменты | `tools/build_level_01.gd` (сборка всех сцен этапа), `tools/audio/synth.js`, `tools/art/adapt_enemies.js`, `tools/make_portrait.gd`, `tools/check_scripts.gd` |
| Тесты | `tests/level01_test.gd` |
| Документы | `docs/COMBAT_DESIGN.md`, `ENEMY_DESIGN.md`, `BOSS_DESIGN.md`, `LEVEL_01_DESIGN.md`, `LEVEL_01_MAP.md`, `ALCHEMY_DESIGN.md`, `DECIPHER_SYSTEM.md`, `SPELL_BALANCE.md`, `TEST_REPORT.md`, `PHASE_03_REPORT.md` |

## Изменённые файлы

| Файл | Что изменено |
|---|---|
| `project.godot` | автозагрузки этапа 03, имена слоёв физики (EnemyHurtbox, PlayerHurtbox), действия боя и заклинаний |
| `autoload/game_events.gd`, `game_state.gd` | сигналы боя, предметов, босса; контексты ввода для диалога, дешифровки, кодекса |
| `scripts/core/main.gd`, `room_manager.gd`, `interactable.gd`; `scripts/levels/room.gd` | интерфейс этапа 03, возрождение у контрольной точки, `room_id`, музыка и эмбиент комнаты |
| `scripts/player/player_controller.gd`, `player_state_machine.gd`, `player_stats.gd`, `player_animation.gd` | состояния боя, урон, поражение и возрождение, события кадров атаки, прицел заклинаний |
| `scripts/objects/chest.gd`, `manuscript.gd`, `mineral_deposit.gd`, `alchemy_tool_pickup.gd` | связь с `Progress` (находки не дублируются), кодекс, звук |
| `scripts/ui/game_hud.gd` | полосы, слоты, мефирит, полоса босса, подсказки, пауза |
| `scenes/main.tscn`, `scenes/player/player.tscn`, `scenes/levels/room_base.tscn`, `resources/characters/hero_side_frames.tres` | пересобраны `tools/build_level_01.gd` |
| `tests/side_test.gd` | переведён на новые комнаты; HURT через отбрасывание; закрытие монологов; замер худшего кадра |
| `tests/smoke_test.gd` | закрывает монолог пробуждения комнаты 01 перед загрузкой песочницы этапа 01 |
| `README.md`, `docs/ART_DIRECTION.md`, `ASSET_CREDITS.md`, `CONTROLS.md`, `DIALOGUE_DESIGN.md`, `DEVELOPMENT_PHASES.md` | обновлены под этап 03 |
| Удалены | `scenes/levels/level_01/room_01_moonlit_shore … room_04_alchemical_chamber.tscn` (черновые комнаты этапа 02) |

## Тесты и производительность (подробно — [TEST_REPORT.md](TEST_REPORT.md))

| Тест | Результат |
|---|---|
| `tools/check_scripts.gd` | CHECK OK |
| `tests/level01_test.gd` — полный проход | LEVEL01 OK, 102 / 102 |
| `tests/level01_test.gd -- nosecret` — без тайника | LEVEL01 OK, 88 / 88 |
| `tests/side_test.gd` | SIDE OK, 36 / 36 |
| `tests/smoke_test.gd` (этап 01) | SMOKE OK, 23 / 23 |

GTX 1650, 1280×720: 60 FPS в пещере и в бою с CUSTOS (фаза 2), худший кадр ≈ 17 мс, 0 кадров дольше 25 мс;
без vsync — 741 FPS; 47–67 draw calls. Один промежуточный прогон дал 30 FPS при работе от батареи — см. отчёт.

## Ассеты

Новых загрузок на этапе 03 **не было**. Все спрайты врагов, босса и эффектов вырезаны и перекрашены
из 8 CC0-наборов Luis Zuno (OpenGameArt), скачанных на этапе 02 (архивы в `assets/external/original_packs/`).
Портрет — кадрирование эталонного рисунка команды. Звук синтезирован с нуля скриптом. Шрифт не добавлен.
Подробно — [ASSET_CREDITS.md](ASSET_CREDITS.md).

## Не реализовано [нет]

- Путник и раскрытие сюжета о родителях-алхимиках — по ТЗ не делаются на этом этапе.
- Отдельные анимации блока и лечения героя: блок — удерживаемый кадр «взаимодействия».
- Эмоции портрета: один нейтральный портрет.
- Рисованные вручную сундук, свиток, Clavis, кристаллы — по-прежнему код-графика этапа 01 [врем.].
- Сторонний шрифт с засечками (код готов подхватить Cormorant Garamond, файла нет).
- Сохранение на диск между запусками игры: прогресс живёт в памяти одного сеанса.
- Экспорт Windows `.exe`: нет шаблонов экспорта и `export_presets.cfg`.
- Меню настроек громкости (шины есть, ползунков нет).

## Известные проблемы [изв.]

- Звук [врем.]: простые синтезированные тембры, громкость не сведена на слух.
- Баланс проверен только автотестом и расчётом ([SPELL_BALANCE.md](SPELL_BALANCE.md)); живого плейтеста не было.
- Длительность прохождения человеком не измерена.
- Автотест целится заклинаниями через `PlayerController.aim_override`, а не мышью: настоящий прицел мышью
  в последнем прогоне автотеста не проверялся (в ранних прогонах тест ставил курсор через `warp_mouse`,
  и печать открывалась). Перешли на программный прицел, потому что реальный курсор мог сдвинуть человек за компьютером.
- Тексты интерфейса выводятся встроенным шрифтом Godot, он хуже сочетается с готической графикой.

## Остановка

По ТЗ работа остановлена после первого уровня. Следующие сюжетные арки не начаты.
