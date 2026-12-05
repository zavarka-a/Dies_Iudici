class_name BookUI
extends RefCounted
## Общие детали книжного интерфейса этапа 06 (инвентарь, лавка, чтение, архив, настройки):
## раскрытая книга assets/adapted/ui/book/spread.png ×3, ячейки, чернильные подписи шрифтом
## DiesIudiciPixel. Размеры шрифта — кратные 8, чтобы пиксели оставались ровными.

const DIR := "res://assets/adapted/ui/book/"
const K := 3
const SPREAD := Vector2(416, 232) * K          # 1248×696
## Поля страниц в пикселях интерфейса (от левого верхнего угла разворота).
const LEFT_PAGE := Rect2(Vector2(22, 40) * K, Vector2(174, 168) * K)
const RIGHT_PAGE := Rect2(Vector2(220, 40) * K, Vector2(174, 168) * K)
const TITLE_Y := 14 * K
const INK := Color(0.21, 0.15, 0.1)
const INK_SOFT := Color(0.33, 0.25, 0.18)
const INK_RED := Color(0.45, 0.12, 0.08)
const GOLD := Color(0.86, 0.69, 0.42)
const PARCH := Color(0.93, 0.88, 0.78)


static func tex(name: String, k := K) -> Texture2D:
	return UISkin.tex("book/" + name, k)


## Затемнение мира + разворот по центру экрана. Возвращает узел разворота (Control 1248×696),
## в который кладутся страницы. Разворот слегка «раскрывается» при показе (open_anim).
static func make_spread(parent: Control) -> Control:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.01, 0.01, 0.02, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(dim)
	var holder := CenterContainer.new()
	holder.name = "Center"
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	var book := TextureRect.new()
	book.name = "Book"
	book.texture = tex("spread")
	book.custom_minimum_size = SPREAD
	book.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	book.pivot_offset = SPREAD * 0.5
	holder.add_child(book)
	var ribbon := TextureRect.new()
	ribbon.name = "Ribbon"
	ribbon.texture = tex("ribbon")
	ribbon.position = Vector2(SPREAD.x * 0.5 + 8 * K, SPREAD.y - 6 * K)
	ribbon.pivot_offset = Vector2(4 * K, 0)
	book.add_child(ribbon)
	return book


## Раскрытие книги: короткий «разворот» по горизонтали и покачивание закладки.
static func open_anim(book: Control) -> void:
	book.scale = Vector2(0.92, 1.0)
	book.modulate.a = 0.0
	var tw := book.create_tween().set_parallel()
	tw.tween_property(book, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(book, "modulate:a", 1.0, 0.12)
	var rib := book.get_node_or_null(^"Ribbon") as Control
	if rib:
		rib.rotation = 0.12
		var rt := rib.create_tween()
		rt.tween_property(rib, "rotation", -0.05, 0.35).set_trans(Tween.TRANS_SINE)
		rt.tween_property(rib, "rotation", 0.0, 0.4).set_trans(Tween.TRANS_SINE)


## Чернильная подпись на странице.
static func ink(text: String, size := 16, color := INK, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Заголовок страницы (как «Снаряжение» / «Инвентарь» на референсе).
static func title(page: Rect2, text: String, parent: Control) -> Label:
	var l := ink(text, 32, INK)
	l.position = Vector2(page.position.x, TITLE_Y)
	l.size = Vector2(page.size.x, 48)
	parent.add_child(l)
	return l


## Ячейка (9-slice), state: "", "hover", "selected".
static func slot_box(state := "") -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex("slot" + ("_" + state if state != "" else ""))
	for s in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		sb.set_texture_margin(s, 5 * K)
		sb.set_content_margin(s, 4 * K)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return sb


## Кнопка в стиле ячейки: тёмная, с золотистой рамкой.
static func button(text: String, cb: Callable, size := 16, min_w := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_stylebox_override(&"normal", slot_box())
	b.add_theme_stylebox_override(&"hover", slot_box("hover"))
	b.add_theme_stylebox_override(&"pressed", slot_box("selected"))
	b.add_theme_stylebox_override(&"focus", slot_box("hover"))
	b.add_theme_stylebox_override(&"disabled", slot_box())
	b.add_theme_font_size_override(&"font_size", size)
	b.add_theme_color_override(&"font_color", PARCH)
	b.add_theme_color_override(&"font_hover_color", GOLD)
	b.add_theme_color_override(&"font_disabled_color", Color(PARCH, 0.35))
	b.custom_minimum_size = Vector2(min_w, 14 * K)
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_page", 0.05, -8.0)
		cb.call())
	return b


## Страница-контейнер: Control на месте левой или правой страницы.
static func page(book: Control, right: bool) -> Control:
	var r := RIGHT_PAGE if right else LEFT_PAGE
	var c := Control.new()
	c.name = "RightPage" if right else "LeftPage"
	c.position = r.position
	c.size = r.size
	book.add_child(c)
	return c
