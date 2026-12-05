extends Control
## Окно чтения книг и записок (этап 06): раскрытая книга, название, автор, номера страниц,
## перелистывание. Игра на паузе, пока книга открыта.
## Управление: D / → / колесо вниз / ЛКМ по правой странице — дальше; A / ← / колесо вверх /
## ЛКМ по левой — назад; Esc / E / B — закрыть.
##   await reader.open_book("b1_forgotten_world")

signal book_closed

const TEXT_SIZE := 24
const HEADER_H := 150.0

var _open := false
var _book: Control
var _pages: Array[String] = []   # страницы после разбивки под размер
var _spread := 0
var _left: RichTextLabel
var _right: RichTextLabel
var _num_l: Label
var _num_r: Label
var _head: VBoxContainer
var _title: Label
var _author: Label
var _hint: Label
var _data: Dictionary = {}
var _was_paused := false


func _ready() -> void:
	add_to_group(&"book_reader")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_book = BookUI.make_spread(self)
	var lp := BookUI.page(_book, false)
	var rp := BookUI.page(_book, true)
	_head = VBoxContainer.new()
	_head.position = Vector2(BookUI.LEFT_PAGE.position.x, 10)
	_head.size = Vector2(BookUI.LEFT_PAGE.size.x, HEADER_H)
	_head.add_theme_constant_override(&"separation", 2)
	_book.add_child(_head)
	_title = BookUI.ink("", 32, BookUI.INK, true)
	_title.size.x = BookUI.LEFT_PAGE.size.x
	_head.add_child(_title)
	_author = BookUI.ink("", 16, BookUI.INK_SOFT, true)
	_head.add_child(_author)
	_left = _text_box(lp)
	_right = _text_box(rp)
	_num_l = _num(lp)
	_num_r = _num(rp)
	_hint = BookUI.ink("", 16, Color(BookUI.PARCH, 0.75))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(0, BookUI.SPREAD.y + 4)
	_hint.size = Vector2(BookUI.SPREAD.x, 24)
	_book.add_child(_hint)


func _text_box(page: Control) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = false
	r.scroll_active = false
	r.size = Vector2(page.size.x, page.size.y - 30)
	r.add_theme_font_size_override(&"normal_font_size", TEXT_SIZE)
	r.add_theme_font_size_override(&"italics_font_size", TEXT_SIZE)
	r.add_theme_color_override(&"default_color", BookUI.INK)
	r.add_theme_constant_override(&"line_separation", 4)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(r)
	return r


func _num(page: Control) -> Label:
	var l := BookUI.ink("", 16, BookUI.INK_SOFT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, page.size.y - 22)
	l.size = Vector2(page.size.x, 22)
	page.add_child(l)
	return l


func is_open() -> bool:
	return _open


## Открыть книгу (и отметить прочитанной). Возвращается, когда окно закрыто.
func open_book(book_id: String) -> void:
	_data = LoreBooks.get_book(book_id)
	if _data.is_empty():
		return
	LoreBooks.mark_read(book_id)
	_title.text = String(_data.get("title", ""))
	var meta := []
	if String(_data.get("author", "")) != "":
		meta.append("Автор: " + String(_data.author))
	if String(_data.get("period", "")) != "":
		meta.append(String(_data.period))
	_author.text = "\n".join(meta)
	_paginate()
	_spread = 0
	_open = true
	visible = true
	_was_paused = get_tree().paused
	get_tree().paused = true
	BookUI.open_anim(_book)
	AudioManager.play_sfx(&"book_open", 0.05, -2.0)
	_show()
	await book_closed


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	get_tree().paused = _was_paused
	AudioManager.play_sfx(&"ui_page", 0.05, -8.0)
	book_closed.emit()


## Разбить страницы книги так, чтобы текст помещался крупным шрифтом. Абзацы не режутся,
## пока это возможно; первая страница короче — над ней заголовок.
func _paginate() -> void:
	_pages.clear()
	var font := get_theme_default_font()
	var w := BookUI.LEFT_PAGE.size.x
	var line_h := font.get_height(TEXT_SIZE) + 4
	var full_h := BookUI.LEFT_PAGE.size.y - 34
	for src in _data.get("pages", []):
		var paras := String(src).split("\n\n")
		var cur := ""
		for p in paras:
			var cand := p if cur == "" else cur + "\n\n" + p
			var limit := full_h - (HEADER_H - 30.0 if _pages.is_empty() else 0.0)
			if cur != "" and _text_h(font, cand, w, line_h) > limit:
				_pages.append(cur)
				cur = p
			else:
				cur = cand
		if cur != "":
			_pages.append(cur)


func _text_h(font: Font, bb: String, w: float, line_h: float) -> float:
	var plain := RegEx.create_from_string("\\[/?[a-z]+\\]").sub(bb, "", true)
	var lines := 0
	for para in plain.split("\n"):
		var sz := font.get_multiline_string_size(para if para != "" else " ", HORIZONTAL_ALIGNMENT_LEFT, w, TEXT_SIZE)
		lines += maxi(1, int(roundf(sz.y / font.get_height(TEXT_SIZE))))
	return lines * line_h


func _show() -> void:
	var li := _spread * 2
	var first := _spread == 0
	_head.visible = first
	_left.position.y = HEADER_H - 30.0 if first else 0.0
	_left.size.y = BookUI.LEFT_PAGE.size.y - 30 - _left.position.y
	_left.text = _pages[li] if li < _pages.size() else ""
	_right.text = _pages[li + 1] if li + 1 < _pages.size() else ""
	_num_l.text = str(li + 1) if li < _pages.size() else ""
	_num_r.text = str(li + 2) if li + 1 < _pages.size() else ""
	var last := (_spread + 1) * 2 >= _pages.size()
	_hint.text = "%s%sEsc — закрыть" % ["← назад   " if _spread > 0 else "", "→ дальше   " if not last else ""]


func _flip(d: int) -> void:
	var max_spread := maxi(0, int(ceil(_pages.size() / 2.0)) - 1)
	var n := clampi(_spread + d, 0, max_spread)
	if n == _spread:
		return
	_spread = n
	AudioManager.play_sfx(&"page_turn", 0.08, -4.0)
	var side := _right if d > 0 else _left
	side.modulate.a = 0.0
	create_tween().tween_property(side, "modulate:a", 1.0, 0.15)
	_show()


func _input(event: InputEvent) -> void:
	if not _open or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interact") or event.is_action_pressed(&"inventory"):
		close()
	elif event.is_action_pressed(&"move_right") or event.is_action_pressed(&"ui_right"):
		_flip(1)
	elif event.is_action_pressed(&"move_left") or event.is_action_pressed(&"ui_left"):
		_flip(-1)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_flip(1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_flip(-1)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_flip(1 if mb.position.x > get_viewport_rect().size.x * 0.5 else -1)
	else:
		return
	get_viewport().set_input_as_handled()
