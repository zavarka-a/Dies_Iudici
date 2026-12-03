# ASSET CREDITS — сторонние ассеты DIES IUDICI

Все внешние графические ассеты этапа 02 — работы **Luis Zuno (@ansimuz)**, скачаны
с OpenGameArt.org со страниц, где лицензия указана как **CC0** (общественное достояние).
Ничего не покупалось, платные загрузки не обходились, пиратских копий нет.

- Оригиналы (как скачаны): `assets/external/original_packs/*.zip` — хранятся в репозитории.
- Тексты лицензий из архивов: `assets/external/licenses/`.
- Распакованные копии: `assets/external/unpacked/` — в git не входят, восстанавливаются
  `powershell -File tools/art/unpack_packs.ps1`. Godot их не импортирует (`assets/external/.gdignore`).
- Адаптированные файлы для игры: `assets/adapted/` — собираются скриптом
  `node tools/art/adapt_assets.js [hero|castle|cave|bg|props|fx]` (без аргумента — всё).

Атрибуция по CC0 не обязательна, но автор её просит — указываем в титрах игры:
**«Pixel art: Luis Zuno (@ansimuz), ansimuz.com — CC0»**.

Проверка лицензий (2026-12-04): поле «License(s)» на каждой странице OpenGameArt — CC0;
тексты внутри архивов это подтверждают (см. таблицу).

## Наборы

| # | Набор | Страница | Лицензия (страница / файл в архиве) | Архив |
|---|-------|----------|--------------------------------------|-------|
| 1 | Gothicvania Patreon's Collection | https://opengameart.org/content/gothicvania-patreons-collection | CC0 / `public-license.txt`: «Public domain… Credit is not required but appreciated» | `gothicvania_patreon_collection.zip` |
| 2 | Gothicvania Swamp | https://opengameart.org/content/gotthicvania-swamp | CC0 / `public-license.txt` (то же) | `gothicvania_swamp_files.zip` |
| 3 | Gothicvania Cemetery Pack | https://opengameart.org/content/gothicvania-cemetery-pack | CC0 / `public-license.txt` (то же) | `gothicvania-cemetery-files_1.zip` |
| 4 | Gothicvania Church Pack | https://opengameart.org/content/gothicvania-church-pack | CC0 / `public-license.txt` (то же) | `gothicvania_church_files.zip` |
| 5 | Gothicvania Town | https://opengameart.org/content/gothicvania-town | CC0 / `public-license.txt` (то же). **Музыка в архиве (Pascal Belisle) — отдельная лицензия с обязательной атрибуцией; в игре НЕ используется** | `gothicvania-town-files.zip` |
| 6 | Cavern Tile Set (Caverns) | https://opengameart.org/content/cavern-tile-set | CC0 / `license.txt`: «License (CC0)…» | `caverns-files_0.zip` |
| 7 | Forest Background (Parallax Forest) | https://opengameart.org/content/forest-background | CC0 / `license.txt`: «License (CC0)…» | `parallax_forest_pack.zip` |
| 8 | Gothicvania Magic Pack 9 | https://opengameart.org/content/gothicvania-magic-pack-9 | CC0 / `public-license.txt`: «may use… modify… re-distribute» | `magic_pack_9_files.zip` |

Ограничения на распространение: нет (CC0). Ограничения есть только у музыки из набора 5 —
она не используется и не копируется в `assets/adapted/`.

## Что взято и как изменено

| Набор | Исходные файлы | Результат в `assets/adapted/` | Изменения |
|-------|----------------|-------------------------------|-----------|
| 1 | `Gothic-hero-Files/PNG/gothic-hero-{idle,run,jump,attack}.png`, `Gothic-hero-p2-Files/PNG/spritesheets/gothic-hero-{hurt,crouch,jump-climb}.png` | `characters/player/hero_side.png` + `.json` | Перекраска под концепт героя (чёрные волосы, тёмная одежда и кожа, приглушённый багровый плащ-шарф, латунь вместо золота); сборка в один атлас 112×96, общий якорь ступней (56, 92) |
| 1 | `Old-dark-Castle-tileset-Files/PNG/old-dark-castle-interior-tileset.png`, `…-interior-background.png` | `environment/terrain/castle_terrain.png`, `architecture/castle_{door,chain,arch,wall_block,steps_a,steps_b,bridge}.png`, `backgrounds/castle_interior_bg.png` | Приглушены жёлтые и общая насыщенность; тайлы пересобраны в атлас 8×8 по 16 px |
| 1 | `Gothic-Castle-Files/PNG/layers/gothic-castle-background.png` | `backgrounds/castle_{hall_stairs,window,gargoyle,lamp_wall,statue,brick,pillar_a,pillar_b,gate,arch}.png` | Нарезка на панели, заливка фона (#070707) сделана прозрачной, приглушение |
| 1 | `night-town-background-files/layers/night-town-background-*.png` | `backgrounds/night_{sky,clouds,mountains,mountains_lights,forest,far_buildings,town}.png` | Приглушение цвета |
| 2 | `Evironment/tileset.png` | `terrain/shore_ground.png`, `water/water_strip.png` | Перекраска в землистую и холодную рампы, вырезка |
| 3 | `PNG/Environment/{background,mountains,objects}.png` | `backgrounds/moon_sky.png`, `backgrounds/cold_mountains.png`, `props/cemetery_{tree_big,tree_a,tree_b,hooded_statue,bush,stone_a,stone_b,grass}.png` | Фиолетовое → холодная рампа, деревья → «древесная» рампа |
| 4 | `ENVIRONMENT/{backgrounds,column,tileset}.png` | `backgrounds/church_{window,skull_column,altar,gargoyle,niche}.png`, `foregrounds/church_column.png`, `props/church_balustrade.png`, `architecture/church_{window_candle,window_dark,arch_window}.png` | Фиолетовое → холодное, свечи остаются тёплыми |
| 5 | `PNG/environment/props/props.png` | `props/town_{crates,sign,barrel,lamp_post,cart,well,crate}.png` | Холодные тона → холодная рампа, приглушение |
| 6 | `layers/{tiles,back-walls,background}.png` | `terrain/cave_terrain.png`, `backgrounds/cave_back_walls.png`, `backgrounds/cave_far.png` | Перекраска в бирюзово-холодную рампу |
| 7 | — | — | Скачан для сравнения, **в игре не используется** |
| 8 | `sprites/{Darkbolt,Firebomb,Lightning,spark}/*.png` | `effects/magic_{darkbolt,firebomb,lightning,spark}.png` | Кадры склеены в ленты. Подготовлено для этапа заклинаний, **в сценах этапа 02 не используется** |

## Что реально используется в сценах этапа 02

- Герой: `hero_side.png` (через `resources/characters/hero_side_frames.tres`).
- Тайлсет `resources/tilesets/dungeon_tileset.tres`: `castle_terrain.png`, `cave_terrain.png`, `shore_ground.png`.
- Комната 01: `moon_sky`, `cold_mountains`, `night_forest`, `water_strip`, `cemetery_*` (деревья, куст, камни,
  статуя, трава), `town_cart`, `town_lamp_post`, `castle_gate`.
- Комната 02: `castle_interior_bg`, `castle_{window,statue,pillar_a,pillar_b,lamp_wall,arch,gargoyle,hall_stairs}`,
  `castle_chain`, `castle_door`, `church_window_candle`, `church_column` (передний план), `town_lamp_post`.
- Комната 03: `cave_far`, `cave_back_walls`, `water_strip`, `town_crates`, `town_barrel`, `castle_chain`.
- Комната 04: `church_{niche,window,skull_column,altar}`, `church_window_candle`, `church_balustrade`.

## Своя временная графика (нарисована кодом на этапе 01)

Подходящих CC0-спрайтов в выбранном стиле не нашлось; используются как **временные** и помечены здесь:
`assets/environment/sandbox/mephirite.png` (кристаллы мефирита), `chest_closed.png` / `chest_open.png`,
`manuscript.png`, `alchemy_tool.png`. Заменить на рисованные вручную на этапе арта.
Свет, туман и вода — эффекты (градиенты, шейдер `shaders/environment/pixel_water.gdshader`), не основные текстуры.
