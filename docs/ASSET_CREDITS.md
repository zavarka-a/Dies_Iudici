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

На этапе 04 добавлены ещё 4 набора (раздел «Этап 04» ниже). Один из них — **Enemy Galore I
(Admurin) под CC-BY 4.0: атрибуция обязательна** и дана в финальных титрах игры и здесь.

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
| 7 | `parallax_forest_pack/layers/{back-trees,middle-trees,front-trees,lights}.png` | `backgrounds/forest_{back,mid,front,lights}.png` | Перекраска в ночную холодную рампу (этап 03), комнаты R10–R11 |
| 8 | `sprites/{Darkbolt,Firebomb,Lightning,spark}/*.png` | `effects/magic_{darkbolt,firebomb,lightning,spark}.png` | Кадры склеены в ленты. В этапе 03 используется `magic_spark` (вспышки попаданий); `magic_firebomb` — основа кольца `aether_ring` |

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

## Этап 03: персонажи, эффекты, звук, портрет

Все новые спрайты — из тех же CC0-наборов ansimuz (см. таблицу выше), перекрашены под палитру
скриптом `node tools/art/adapt_enemies.js`. Оригиналы не изменяются.

| Результат в `assets/adapted/` | Исходник (набор) | Изменения |
|-------------------------------|------------------|-----------|
| `characters/enemies/hollow_wanderer.png` | `SPRITES/burning-ghoul` (4, Church Pack) | Огонь → бирюзовый эфир, тело → пепельно-серое; кадр вспышки урона |
| `characters/enemies/aether_husk.png` | `SPRITES/wizard` (4, Church Pack) | Перекраска в холодную рампу, эфирное свечение |
| `characters/bosses/custos.png` | `demon-Files` (1, Patreon's Collection) | Крылья и кожа → камень, огонь → эфир; ячейка 192×176 |
| `effects/aether_wave.png` | `demon-Files/PNG/breath.png` (1) | Перекраска в эфир |
| `effects/aether_death.png` | `SPRITES/fx/enemy-death` (4) | Перекраска в эфир |
| `effects/husk_bolt.png` | `SPRITES/fx/fireball` (4) | Перекраска в эфир |
| `effects/aether_ring.png` | `magic_firebomb` (8, Magic Pack 9) | Перекраска, кольцо оболочки Noctis / CUSTOS |
| `environment/backgrounds/forest_*.png` | Parallax Forest (7) | Ночная рампа |

Герой с клинком, блоком и уклонением использует те же кадры `hero_side.png`: второй удар связки —
кадры атаки быстрее; блок — удерживаемый кадр «взаимодействия»; уклонение — существующая анимация.
**Отдельной анимации блока нет** — это временное решение.

### Портрет героя (диалоги)

`assets/portraits/protagonist/hero_neutral.png` — кадрирование эталонного рисунка команды
`assets/references/characters/ref04_main_character.webp` (правая половина листа), мягкое растворение краёв,
уменьшение до 384×512 (`tools/make_portrait.gd`). Рисунок не перерисовывался и не проходит пиксельную обработку.
Других эмоций нет — пока один нейтральный портрет.

### Звук — временный, сгенерирован процедурно

Весь звук этапа 03 синтезирован скриптом `node tools/audio/synth.js` с нуля (осцилляторы, шум, фильтры,
задержки). Сэмплы, чужие записи и библиотеки звуков **не использовались**, лицензионных ограничений нет.
Это **временный** звук: тембр простой, мастеринг не делался, на слух на разных системах не проверялся.

- Музыка (петли, `assets/audio/music/`): `shore_ambient`, `dungeon_theme`, `fight_theme`, `cavern_aether`,
  `alchemy_room` (также святилище), `boss_custos`, `forest_after`.
- Эмбиент (`assets/audio/ambience/`): `water`, `cave_drips`, `night_wind`.
- Эффекты (`assets/audio/sfx/`, 37 файлов): удары, блок, уклонение, заклинания, противники, босс, сундуки,
  руда, печать, интерфейс расшифровки и т. д.

Музыка Pascal Belisle из набора 5 **не используется**.

### Шрифт

Сторонний шрифт **не добавлен**: используется встроенный шрифт Godot (поддерживает кириллицу). Код интерфейса
подхватит `res://assets/fonts/CormorantGaramond.ttf` (SIL OFL), если его положить в проект, — это задача на потом.

### Временная графика (по-прежнему)

Сундук (`chest_closed/open.png`), свиток (`manuscript.png`), Clavis Aetheris (`alchemy_tool.png`) и кристаллы
мефирита/ноктариума (`mephirite.png`, ноктариум — тот же спрайт с фиолетовым оттенком) — код-графика этапа 01.
Святилище собрано из `cemetery_hooded_statue` и света; алхимический стол — `church_balustrade`;
решётки — `castle_gate`, уменьшенный вдвое; печать — `castle_door` с эфирным кольцом.

## Этап 04: интерфейс, иконки, новый противник

Скачаны 2026-12-04 с OpenGameArt.org. Ничего не покупалось. Архивы — `assets/external/original_packs/`,
лицензии — `assets/external/licenses/`, распакованные копии — `assets/external/unpacked/` (не импортируются).

| # | Набор | Автор | Страница | Лицензия | Архив / файл лицензии |
|---|-------|-------|----------|----------|------------------------|
| 9 | Fantasy UI Borders | Kenney (kenney.nl) | https://opengameart.org/content/fantasy-ui-borders | CC0 (`License.txt` в архиве) | `kenney_fantasy-ui-borders.zip` / `kenney_fantasy_ui_borders_CC0.txt` |
| 10 | UI pack: RPG extension | Kenney (kenney.nl) | https://opengameart.org/content/ui-pack-rpg-extension | CC0 (`license.txt` в архиве) | `UIpack_RPG.zip` / `kenney_ui_pack_rpg_CC0.txt` |
| 11 | 496 pixel art icons for medieval/fantasy RPG | Henrique Lazarini (7Soul1); архив собран gnola14 | https://opengameart.org/node/39455 | CC0 по странице; **в архиве файла лицензии нет** — записка со ссылкой и датой проверки | `496_RPG_icons.zip` / `496_rpg_icons_CC0.txt` |
| 12 | Enemy Galore I | **Admurin** (https://admurin.itch.io/) | https://opengameart.org/content/enemy-galore-i | **CC-BY 4.0 — атрибуция обязательна** | `enemy_galore_i.zip` / `enemy_galore_i_CC-BY-4.0.txt` |

Атрибуция по CC-BY 4.0 (в титрах финального экрана и здесь):
**«Golem sprite: Admurin — https://admurin.itch.io/ (Enemy Galore I), CC-BY 4.0. Изменено: перекрашено, кадры пересобраны.»**

### Что взято и как изменено (этап 04)

| Результат в `assets/adapted/` | Исходник | Изменения | Скрипт |
|-------------------------------|----------|-----------|--------|
| `ui/frames/{window,slot,cell,plate}.png`, `ui/frames/window_double.png` | 9: `PNG/Default/Panel/panel-00{3,2,18,8}.png` + `Border/panel-border-…`, `PNG/Double/…-003` | Силуэт панели → тёмная полупрозрачная заливка, линия рамки → золотой градиент | `tools/art/adapt_ui.js` |
| `ui/frames/divider.png` | 9: `Divider Fade/divider-fade-002.png` | Золотая рампа | то же |
| `ui/bars/{back,vita,aether,stamina,boss}.png` | 10: `barBack/Red/Green/Yellow_horizontal{Left,Mid,Right}.png` | Три куска склеены в одну полосу; перекраска (Vita — багровый, Aether — бирюзовый из зелёной, т. к. у синей нет `horizontalMid`; подложка сделана плотной) | то же |
| `ui/buttons/long{,_hover,_pressed}.png` | 10: `buttonLong_brown{,_pressed}.png` | Тёмно-золотая рампа | то же |
| `ui/cursor_sword.png` | 10: `cursorSword_silver.png` | Стальная рампа | то же |
| `ui/icons/*.png` (15 шт.) | 11: `I_Crystal01` (мефирит), `I_Amethist` (ноктариум), `I_Crystal03` (осколок), `I_Fabric` (повязка), `W_Dagger003` (нож), `I_Torch01` (трут), `I_Book`, `I_Scroll02` (записка), `I_Scroll` (формула), `Ac_Medal03` (Sigillum), `I_Key01` (Clavis), `S_Water07` (Aether Orb), `S_Shadow02` (Noctis), `S_Light03` (пустой слот) | Перекраска по яркости в рампы палитры | то же |
| `characters/enemies/cave_golem.png` + `.json` | 12: `Golem/No Armor/Golem_{IdleA,Run,AttackA,AttackA_FX,HitA,DeathA}` | Перекраска в камень и эфир; ячейки 64×64; кадры удара совмещены с эффектом | `tools/art/adapt_enemies.js` |
| `characters/enemies/hollow_wanderer.png` (заменён) | 4 (Church Pack, ansimuz): `SPRITES/player/sprites/{idle,walk,punch,kick,hurt}*` (монах) | Синяя энергия → эфир, одеяние → бордовое, кожа → пепельная; смерть — растворение в эфир (6 кадров, код) | то же |
| `characters/enemies/aether_husk.png` | 4 (wizard) | Добавлены кадры урона и растворения | то же |
| `characters/player/hero_side.png` | 1: `Gothic-hero-p2-Files/PNG/spritesheets/gothic-hero-{jump-attack,crouch-slash}.png` | Та же перекраска, что у остального героя; новые анимации `air_attack`, `attack3` | `tools/art/adapt_assets.js` |

Где используется: главное меню (`scripts/ui/main_menu.gd`), HUD (`game_hud.gd`), окно диалога (`dialogue_box.gd`),
кодекс и сумка (`codex_ui.gd`), кинорежим (`cinematic.gd`, разделитель), предметы на полу (`pickup.gd`, иконки ×0,5).
Общая обёртка — `scripts/ui/ui_skin.gd` (увеличение ×2–3 без сглаживания, 9-slice).

Без внешних ассетов (код): дуги ударов клинка (`scripts/fx/slash_fx.gd`), пыль, числа урона, частицы окружения
(капли, искры, пыль, светлячки, листья — `_particles` в `tools/build_level_01.gd`), полосы и титул катсцены.
Фон главного меню — сцена комнаты R01 (ассеты наборов 2, 3, 5), а не отдельная картинка.

## Этап 05: экипировка, магия, босс, расширенный уровень

**Новых загрузок не было, ничего не покупалось.** Всё ниже либо переработано из наборов, уже записанных
выше (номера в таблицах этапов 02–04), либо нарисовано/синтезировано кодом в этом проекте.

| Результат | Источник | Изменения | Скрипт |
|-----------|----------|-----------|--------|
| `assets/adapted/characters/player/{body,cloak}_{traveler,warrior,mage}.png`, `runes_mage.png`, `hero_layers.json` | 1 (Gothic Hero, ansimuz, CC0) — уже перекрашенный лист этапов 02–04 | Кадр разделён на слои «тело» и «плащ»; стёрты нарисованные следы клинка; комплекты warrior и mage — **перекраска и подрезка** тех же кадров, не новая анимация; руны мага — код | `tools/art/adapt_stage05.js` |
| `assets/adapted/weapons/{wanderer_dagger,knight_sword,long_spear}.png` | 11 (496 RPG icons, CC0): `W_Dagger002`, `W_Sword003`, `W_Spear004` | Уменьшены, развёрнуты остриём вперёд, перекрашены в сталь/золото | то же |
| `assets/adapted/ui/icons/*` этапа 05 (снаряжение, страницы, мешочек монет) | 11 | Перекраска по яркости в рампы палитры | то же |
| `assets/adapted/effects/{fireball,ricochet_orb,boss_fireball,boss_fireball_blue,blue_pillar,pillar_sigil,air_ring,cast_circle}.png` | — | Нарисованы кодом (codixel `pixel.js`) в палитре проекта | то же |
| `assets/environment/stage05/{brazier,resonance_crystal,iron_door}.png` | — | Нарисованы кодом (codixel) | `tools/art/make_stage05_props.js` |
| 28 новых звуков в `assets/audio/sfx/` (удары кинжала/меча/копья, парирование, отражение, прыжки, рывок, гримуар, монеты, уровень, огненный шар, рикошет, столбы и дыхание босса, механизмы, двери, интерфейс) и `assets/audio/music/boss_phase2.wav` | — | Синтезированы с нуля, без сэмплов | `tools/audio/synth.js` |

Перезапуск `synth.js` пересоздаёт весь звук: из-за общего генератора случайных чисел колокольные ноты
в старых музыкальных петлях этапа 03 легли немного иначе — это тот же процедурный звук, не новые записи.

## Этап 06: жители, книги, мини-карта, инвентарь-книга

**Новых загрузок из интернета не было, ничего не покупалось.**

| Результат | Источник | Изменения | Скрипт |
|-----------|----------|-----------|--------|
| `assets/fonts/DiesIudiciPixel-Regular.ttf` | Файл шрифта, присланный автором проекта (`Downloads/DiesIudiciPixel-Regular.ttf`) | Без изменений; импорт без сглаживания. Лицензию шрифта я не проверял — её знает автор проекта | — |
| `assets/adapted/characters/npc/{edgar,mira,theophil,severin}.png` + `.json` | 5 (Gothicvania Town, ansimuz, CC0): `hat-man-idle`, `woman-idle`, `oldman-idle`, `bearded-idle` | Перекраска под палитру проекта; кадры покоя без новых анимаций | `tools/art/make_npcs.js` |
| `assets/adapted/ui/book/*` (разворот книги, ячейки, табличка, закладка, рамка и значки мини-карты) | — | Нарисованы кодом (codixel `pixel.js`) по референсу автора | `tools/art/make_book_ui.js` |
| `assets/environment/stage06/*` (пюпитр, стеллаж, стопка книг, столик с бумагами, мешок, знамя дозора, свечи, цепь, письмо, образец мефирита) | — | Нарисованы кодом (codixel) | `tools/art/make_stage06_props.js` |
| Звуки `book_open`, `wood_creak`, `chain_clink`, `drip`, `distant_rumble`, `ledge_grab`, `ledge_climb` | — | Синтезированы с нуля | `tools/audio/synth.js` |

Без ассетов (код): крысы и мотыльки (`scripts/levels/critter.gd`), покачивание знамён и цепей (`sway.gd`),
редкие далёкие звуки (`ambient_sounds.gd`), мини-карта (`scripts/ui/minimap.gd`).

## Этап 07: скрытый босс, заготовки второго акта

**Новых загрузок из интернета не было, ничего не покупалось.** Всё взято из наборов, уже записанных выше,
или нарисовано/синтезировано кодом. Шаблоны экспорта Godot 4.7.2 (официальный релиз, github.com/godotengine)
скачаны только для сборки `.exe` — это инструмент движка, не ассет игры.

| Результат в `assets/adapted/` | Источник | Изменения | Скрипт |
|-------------------------------|----------|-----------|--------|
| `characters/bosses/lucius_human.png` + `.json` | 4 (Church Pack, ansimuz, CC0): `SPRITES/wizard/spritesheet/wizard.png` | Перекраска в бело-золотые ризы, огонь — золото; увеличение ×2 без сглаживания | `tools/art/make_lucius_packs.js` |
| `characters/bosses/lucius_vessel.png` + `.json` | 1 (Patreon's Collection, ansimuz, CC0): `Hell-Beast-Files/PNG/without-stroke/hell-beast-{idle,breath}.png` | Цвета оригинальные; кадры в ячейки 72×67, увеличение ×2 | то же |
| `characters/enemies/light_acolyte.png` | 4: `wizard` | Бело-золотая перекраска | `tools/art/make_act2_enemies.js` |
| `characters/enemies/{servant_of_grace,lucius_confessor}.png` | 1: слои героя (Gothic Hero) | Перекраска; жезл нарисован кодом | то же |
| `characters/enemies/choir_sister.png` | 5 (Town): `woman-idle/walk` | Белые ризы хора | то же |
| `characters/enemies/village_undead.png` | 4: `burning-ghoul` | Пламя → эфир | то же |
| `characters/enemies/bell_guard.png` | 12 (**Enemy Galore I, Admurin, CC-BY 4.0**): `Golem/Armored` | Перекраска в бронзу | то же |
| `characters/npc/*` (жители, путник, `ph_*`) | 5 (Town): `hat-man`, `woman`, `oldman`, `bearded` (idle/walk) | Перекраска под палитру | `tools/art/make_npcs.js` |
| `characters/npc/sister.png` | — | Нарисована кодом (codixel) | `tools/art/make_sister.js` |
| `environment/town/*`, `environment/church/*`, атласы `town/church/lab_terrain` | 5 (Town), 4 (Church), 1 (castle_terrain) | Перекраска | `tools/art/make_act2_env.js` |
| `paintings/*` | — | Нарисованы кодом (codixel) | `tools/art/make_paintings.js` |
| Броня и предметы второго акта (`ui/icons/*`, `weapons/*`, слои героя) | 1 (слои героя) + код | Перекраска слоёв; иконки и оружие нарисованы кодом | `tools/art/make_act2_{armor,items}.js` |
| Музыка `lucius_p1`, `lucius_p2`; звуки `choir_hum`, `choir_hit`, `illusion_break` | — | Синтезированы с нуля | `tools/audio/synth.js` |

Второй акт в игру **не подключён** (уровень не собирается), но его файлы лежат в проекте и попадают в сборку как
ресурсы. Поэтому атрибуция Admurin нужна в любом случае.

## Титры для страницы игры (itch.io) — скопировать как есть

```
Dies Iudici — credits

Pixel art: Luis Zuno (@ansimuz), ansimuz.com — CC0
  Gothicvania Patreon's Collection, Gothicvania Swamp, Cemetery, Church, Town,
  Cavern Tile Set, Forest Background, Gothicvania Magic Pack 9 (OpenGameArt.org)
UI: Kenney (kenney.nl) — Fantasy UI Borders, UI Pack: RPG Extension — CC0
Icons: Henrique Lazarini (7Soul1) — 496 pixel art icons for medieval/fantasy RPG — CC0
Golem sprite: Admurin — https://admurin.itch.io/ (Enemy Galore I) — CC-BY 4.0
  (https://creativecommons.org/licenses/by/4.0/). Changes: recoloured, frames rearranged.
Music and sound effects: procedurally synthesised for this game (no samples).
Font: DiesIudiciPixel — provided by the project author.
Engine: Godot Engine (godotengine.org) — MIT licence.
```

Godot распространяется под MIT: текст лицензии движка должен идти вместе с игрой (https://godotengine.org/license).
Для этого в архив сборки кладётся `LICENSES.txt` — текст лицензии Godot (из `Engine.get_license_text()`) и эти титры.
Лицензию шрифта `DiesIudiciPixel` проверяет автор проекта — без неё шрифт в публичную сборку лучше не включать.
