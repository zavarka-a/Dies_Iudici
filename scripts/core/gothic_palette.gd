class_name GothicPalette
## Предварительная палитра Dies Iudici. Источник истины — этот файл;
## для художников та же палитра лежит в assets/palettes/ (.gpl, .hex, .png).

const DEEP_DARK := Color("#101014")      ## Глубокая тьма — фон и тени
const HALF_SHADOW := Color("#22232B")    ## Полутень — тёмные поверхности
const COLD_STONE := Color("#41414B")     ## Холодный камень — архитектура
const LIT_STONE := Color("#77746F")      ## Освещённый камень — светлые поверхности
const PARCHMENT := Color("#D1C6AE")      ## Пергамент — рукописи и текст
const CRIMSON := Color("#74333E")        ## Багровый — символика чумы
const AGED_GOLD := Color("#AD925E")      ## Состаренное золото — орнаменты и интерфейс
const AETHER := Color("#68BFB4")         ## Бирюзовый — эфир и мефирит

const ALL: Array[Color] = [
	DEEP_DARK, HALF_SHADOW, COLD_STONE, LIT_STONE,
	PARCHMENT, CRIMSON, AGED_GOLD, AETHER,
]
const NAMES: PackedStringArray = [
	"Глубокая тьма", "Полутень", "Холодный камень", "Освещённый камень",
	"Пергамент", "Багровый", "Состаренное золото", "Бирюзовый",
]
