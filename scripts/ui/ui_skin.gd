class_name UISkin
extends RefCounted
## Оформление интерфейса этапа 04 из готовых CC0-наборов (перекрашены tools/art/adapt_ui.js):
##   Kenney «Fantasy UI Borders» — рамки окон, слотов, ячеек, табличек, разделитель;
##   Kenney «UI pack: RPG extension» — полосы, кнопки, курсор-меч;
##   «496 pixel art icons» (H. Lazarini) — иконки предметов и заклинаний.
## Пиксельные текстуры увеличиваются целым числом (по умолчанию ×3) без сглаживания,
## чтобы в окне 1280×720 линии рамок были толщиной в «пиксель мира».

const DIR := "res://assets/adapted/ui/"
const P := preload("res://scripts/core/gothic_palette.gd")

## Поля 9-slice каждой рамки в исходных пикселях.
const MARGINS := {
	"frames/window": 12, "frames/window_double": 22, "frames/slot": 12,
	"frames/cell": 12, "frames/plate": 12,
}

static var _cache := {}


## Текстура из assets/adapted/ui/, увеличенная в k раз ближайшим соседом.
static func tex(rel: String, k := 3) -> Texture2D:
	var key := "%s@%d" % [rel, k]
	if _cache.has(key):
		return _cache[key]
	var path := DIR + rel + ".png"
	if not ResourceLoader.exists(path):
		return null
	var src: Texture2D = load(path)
	var t: Texture2D = src
	if k != 1:
		var img := src.get_image()
		if img.is_compressed():
			img.decompress()
		img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
		t = ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


## Иконка предмета / заклинания (34×34 → ×k). null, если иконки нет.
static func icon(id: StringName, k := 2) -> Texture2D:
	return tex("icons/" + String(id), k)


## Рамка как StyleBoxTexture. pad — внутренний отступ содержимого (в пикселях UI).
static func frame(name: String, k := 3, pad := -1.0) -> StyleBoxTexture:
	var rel := "frames/" + name
	var sb := StyleBoxTexture.new()
	sb.texture = tex(rel, k)
	var m: float = MARGINS.get(rel, 12) * k
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m
	var c := m * 0.75 if pad < 0.0 else pad
	sb.content_margin_left = c
	sb.content_margin_right = c
	sb.content_margin_top = c
	sb.content_margin_bottom = c
	return sb


static func _button_box(file: String, k: int, shift := 0.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex("buttons/" + file, k)
	sb.texture_margin_left = 12 * k
	sb.texture_margin_right = 12 * k
	sb.texture_margin_top = 10 * k
	sb.texture_margin_bottom = 12 * k
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8 + shift
	sb.content_margin_bottom = 12 - shift
	return sb


## Кнопка из Kenney buttonLong (обычная / наведение / нажатие) + золотой текст.
static func style_button(b: Button, font_size := 24, k := 2) -> void:
	b.add_theme_stylebox_override(&"normal", _button_box("long", k))
	b.add_theme_stylebox_override(&"hover", _button_box("long_hover", k))
	b.add_theme_stylebox_override(&"focus", _button_box("long_hover", k))
	b.add_theme_stylebox_override(&"pressed", _button_box("long_pressed", k, 3.0))
	b.add_theme_stylebox_override(&"disabled", _button_box("long", k))
	b.add_theme_font_size_override(&"font_size", font_size)
	b.add_theme_color_override(&"font_color", P.PARCHMENT)
	b.add_theme_color_override(&"font_hover_color", P.CANDLELIGHT)
	b.add_theme_color_override(&"font_focus_color", P.CANDLELIGHT)
	b.add_theme_color_override(&"font_pressed_color", P.CANDLELIGHT)
	b.add_theme_color_override(&"font_outline_color", Color(0.04, 0.03, 0.02))
	b.add_theme_constant_override(&"outline_size", 6)


## Полоса: подложка + заливка из Kenney bar* (три куска, 9-slice по горизонтали).
static func style_bar(bar: TextureProgressBar, kind: String, k := 2) -> void:
	bar.texture_under = tex("bars/back", k)
	bar.texture_progress = tex("bars/" + kind, k)
	bar.nine_patch_stretch = true
	bar.stretch_margin_left = 7 * k
	bar.stretch_margin_right = 7 * k
	bar.stretch_margin_top = 5 * k
	bar.stretch_margin_bottom = 5 * k
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Горизонтальный золотой разделитель.
static func divider(width := 360.0, k := 2) -> TextureRect:
	var d := TextureRect.new()
	d.texture = tex("frames/divider", k)
	d.stretch_mode = TextureRect.STRETCH_SCALE
	d.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d.custom_minimum_size = Vector2(width, 10 * k)
	d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d


## Курсор-меч (Kenney cursorSword) для меню.
static func apply_cursor() -> void:
	var t := tex("cursor_sword", 1)
	if t:
		Input.set_custom_mouse_cursor(t, Input.CURSOR_ARROW, Vector2(2, 2))
