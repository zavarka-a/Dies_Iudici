# Dies Iudici

Gothic Alchemical Action RPG / Dungeon Crawler для геймджема (48 часов).
Godot **4.7.2**, GDScript, Windows PC (плюс веб-сборка для itch.io). Визуальный стиль: Gothic Dithered Pixel Art.

Игрок исследует подземелья охваченного чумой средневекового мира, сражается, добывает минералы
и расшифровывает алхимические формулы, чтобы изучать заклинания. Сюжетные диалоги оформлены
как визуальная новелла. Сейчас в разработке первый уровень, до встречи героя с путником.

## Запуск

1. Установите Godot 4.7.2 (стандартная сборка, не .NET).
2. Откройте `project.godot` в Godot (Import → выбрать папку проекта).
3. Нажмите **F5**: запускается `scenes/main.tscn`, внутри грузится полигон героя
   `scenes/sandbox/player_sandbox.tscn` (этап 02). Старая сцена этапа 01 —
   `scenes/sandbox/gothic_sandbox.tscn` (открыть и F6).

Из командной строки:

```powershell
godot --path .                                     # запуск игры
godot --path . --script res://tests/smoke_test.gd  # смоук-тест этапа 01 (нужно окно)
godot --path . --script res://tests/player_test.gd # тест героя этапа 02, 41 проверка (нужно окно)
```

## Где что лежит

| Папка | Содержимое |
|---|---|
| `assets/` | графика, портреты, фоны, окружение, звук, шрифты, палитра |
| `scenes/` | сцены `.tscn`: `main.tscn`, `core/`, `player/`, `levels/level_01/`, `sandbox/`, `ui/`… |
| `scripts/` | скрипты `.gd` по системам: `core/`, `player/`, `combat/`, `alchemy/`, `dialogues/`… |
| `shaders/` | `dithering/`, `lighting/`, `post_processing/` |
| `resources/` | данные `.tres`: минералы, заклинания, формулы, персонажи, диалоги |
| `autoload/` | синглтоны (`GameState`, `GameEvents`) |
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
[отчёт этапа 02](docs/PHASE_02_REPORT.md)

## Правила команды

- Имена файлов, классов, методов и переменных пишем по-английски в `snake_case`
  (`player.tscn`, `player.gd`), классы в `PascalCase`. Документацию пишем по-русски.
- Скрипт сцены кладём в `scripts/<система>/`, сцену в `scenes/<система>/`.
- Ввод читаем только через `GameState` (см. [CONTROLS.md](docs/CONTROLS.md)), а не напрямую через `Input`.
- Перемещаем и переименовываем ассеты только в редакторе Godot (FileSystem dock), иначе ломаются ссылки.
- Ветки описаны в [DEVELOPMENT_PHASES.md](docs/DEVELOPMENT_PHASES.md#git-ветки).
