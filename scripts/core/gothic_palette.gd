class_name GothicPalette
## Палитра Dies Iudici. Этап 02: основная палитра собрана по референсам
## (assets/references/). Палитры этапа 01 оставлены ниже как UI-цвета и для совместимости.
## Для художников: assets/palettes/ (.gpl, .hex, .png).

# --- Этап 02 — основная палитра мира --------------------------------------
const ABYSS_BLACK := Color("#0D151B")    ## Глубокие тени
const NIGHT_BLUE := Color("#16262E")     ## Ночное окружение
const COLD_STONE := Color("#293D45")     ## Камень и стены
const SLATE := Color("#405660")          ## Освещённый камень
const MIST_BLUE := Color("#59777B")      ## Туман и атмосфера
const MOONLIGHT := Color("#B3C8BC")      ## Лунный свет
const ANCIENT_WOOD := Color("#332C27")   ## Деревянные конструкции
const WORN_LEATHER := Color("#66503D")   ## Кожа и ремни
const MOSS := Color("#444A32")           ## Мох и растительность
const BURGUNDY := Color("#492A32")       ## Ткань и занавески
const CRIMSON_CLOTH := Color("#854A3A")  ## Шарф героя
const CANDLELIGHT := Color("#BE8544")    ## Тёплое освещение
const PARCHMENT := Color("#BAA58C")      ## Рукописи и портреты
const AETHER := Color("#68BFB4")         ## Эфир и мефирит

const ALL: Array[Color] = [
	ABYSS_BLACK, NIGHT_BLUE, COLD_STONE, SLATE, MIST_BLUE, MOONLIGHT, ANCIENT_WOOD,
	WORN_LEATHER, MOSS, BURGUNDY, CRIMSON_CLOTH, CANDLELIGHT, PARCHMENT, AETHER,
]
const NAMES: PackedStringArray = [
	"Abyss Black", "Night Blue", "Cold Stone", "Slate", "Mist Blue", "Moonlight", "Ancient Wood",
	"Worn Leather", "Moss", "Burgundy", "Crimson Cloth", "Candlelight", "Parchment", "Aether",
]

# --- Этап 01 — UI и совместимость -----------------------------------------
const DEEP_DARK := Color("#101014")      ## фон UI-панелей
const HALF_SHADOW := Color("#22232B")
const LIT_STONE := Color("#77746F")
const CRIMSON := Color("#74333E")
const AGED_GOLD := Color("#AD925E")      ## рамки UI
