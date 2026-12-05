# Dies Iudici

Gothic Alchemical Action RPG / Dungeon Crawler для геймджема (48 часов).
Godot **4.7.2**, GDScript, Windows PC (плюс веб-сборка для itch.io). Визуальный стиль: Gothic Dithered Pixel Art.

Игрок исследует подземелья охваченного чумой средневекового мира, сражается (парирование, три вида
оружия), находит снаряжение и расшифровывает страницы гримуара, чтобы изучать заклинания:
магию нельзя получить — её нужно понять. Мысли героя идут субтитрами, не останавливая игру.
Сейчас в разработке первый уровень, до встречи героя с путником.

## Запуск

1. Установите Godot 4.7.2 (стандартная сборка, не .NET).
2. Откройте `project.godot` в Godot (Import → выбрать папку проекта).
3. Нажмите **F5**: запускается `scenes/main.tscn` и первый уровень «Dies Mortis — Забытая дорога»
   (19 комнат, `scenes/levels/level_01/`), от лунного берега до огней деревни. Новая игра
   начинается со вступления из иллюстраций (пропуск — Esc).

Из командной строки:

```powershell
godot --path .                                                    # запуск игры
godot --headless --path . --script res://tests/stage05_test.gd    # граф комнат, шифры, предметы, парирование, магия, босс, головоломки
godot --path . --script res://tools/dev/shots_stage05.gd          # скриншоты новых комнат (нужно окно)
godot --headless --path . --script res://tools/check_scripts.gd   # все скрипты и сцены загружаются
godot --headless --path . --script res://tools/build_level_01.gd  # пересобрать сцены уровня
node tools/audio/synth.js                                         # пересоздать временный звук
```

Сцены уровня, героя, противников и босса генерирует `tools/build_level_01.gd`: правки в редакторе
перезапишутся при следующей сборке — переносите их в скрипт.

## Где что лежит

| Папка | Содержимое |
|---|---|
| `assets/` | графика, портреты, фоны, окружение, звук, шрифты, палитра |
| `scenes/` | сцены `.tscn`: `main.tscn`, `core/`, `player/`, `levels/level_01/`, `sandbox/`, `ui/`… |
| `scripts/` | скрипты `.gd` по системам: `core/`, `player/`, `combat/`, `alchemy/`, `dialogues/`… |
| `shaders/` | `dithering/`, `lighting/`, `post_processing/` |
| `resources/` | данные `.tres`: минералы, заклинания, формулы, персонажи, диалоги |
| `autoload/` | синглтоны (`GameState`, `GameEvents`, `Progress`, `AudioManager`, `CombatFX`, `Dialogue`, `SaveSystem`) |
| `docs/` | документация (на русском) |
| `tests/` | смоук-тесты |
| `tools/` | служебные скрипты генерации настроек и сцен |
| `builds/` | экспортированные сборки (не в git) |

Документация:
[архитектура](docs/ARCHITECTURE.md) ·
[арт-направление](docs/ART_DIRECTION.md) ·
[дизеринг](docs/DITHERING.md) ·
[управление](docs/CONTROLS.md) ·
[диалоги](docs/DIALOGUE_DESIGN.md) ·
[роли команды](docs/TEAM_ROLES.md) ·
[этапы разработки](docs/DEVELOPMENT_PHASES.md) ·
[герой: дизайн](docs/PLAYER_DESIGN.md) ·
[контроллер](docs/PLAYER_CONTROLLER.md) ·
[анимации](docs/PLAYER_ANIMATION.md) ·
[гид по локациям](docs/LOCATION_ART_GUIDE.md) ·
[отчёт этапа 02](docs/PHASE_02_REPORT.md) ·
[бой](docs/COMBAT_DESIGN.md) ·
[противники](docs/ENEMY_DESIGN.md) ·
[босс](docs/BOSS_DESIGN.md) ·
[уровень 1](docs/LEVEL_01_DESIGN.md) ·
[карта](docs/LEVEL_01_MAP.md) ·
[алхимия](docs/ALCHEMY_DESIGN.md) ·
[расшифровка](docs/DECIPHER_SYSTEM.md) ·
[баланс заклинаний](docs/SPELL_BALANCE.md) ·
[тесты](docs/TEST_REPORT.md) ·
[отчёт этапа 03](docs/PHASE_03_REPORT.md) · [отчёт этапа 04](docs/PHASE_04_REPORT.md) ·
[отчёт этапа 05](docs/PHASE_05_REPORT.md) ·
[ассеты и лицензии](docs/ASSET_CREDITS.md)

## Правила команды

- Имена файлов, классов, методов и переменных пишем по-английски в `snake_case`
  (`player.tscn`, `player.gd`), классы в `PascalCase`. Документацию пишем по-русски.
- Скрипт сцены кладём в `scripts/<система>/`, сцену в `scenes/<система>/`.
- Ввод читаем только через `GameState` (см. [CONTROLS.md](docs/CONTROLS.md)), а не напрямую через `Input`.
- Перемещаем и переименовываем ассеты только в редакторе Godot (FileSystem dock), иначе ломаются ссылки.
- Ветки описаны в [DEVELOPMENT_PHASES.md](docs/DEVELOPMENT_PHASES.md#git-ветки).
