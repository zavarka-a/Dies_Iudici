extends Control
## Архив (этап 06): книжный разворот. Слева — разделы и записи раздела, справа — текст записи.
## Показываются только открытые записи; у раздела — счётчик «найдено N из M». Книги и записки
## можно перечитать целиком (кнопка «Читать» открывает окно чтения).

var _open := false
var _book: Control
var _cats: VBoxContainer
var _list: VBoxContainer
var _title: Label
var _text: RichTextLabel
var _read_btn: Button
var _cat := ""
var _sel: StringName = &""


func _ready() -> void:
	add_to_group(&"archive_ui")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_book = BookUI.make_spread(self)
	var lp := BookUI.page(_book, false)
	var rp := BookUI.page(_book, true)
	BookUI.title(BookUI.LEFT_PAGE, "Архив", _book)
	var split := HBoxContainer.new()
	split.size = lp.size
	split.add_theme_constant_override(&"separation", 8)
	lp.add_child(split)
	var s1 := ScrollContainer.new()
	s1.custom_minimum_size = Vector2(230, lp.size.y - 10)
	s1.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(s1)
	_cats = VBoxContainer.new()
	_cats.add_theme_constant_override(&"separation", 2)
	s1.add_child(_cats)
	var s2 := ScrollContainer.new()
	s2.custom_minimum_size = Vector2(lp.size.x - 238, lp.size.y - 10)
	s2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(s2)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override(&"separation", 2)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s2.add_child(_list)
	_title = BookUI.ink("", 24, BookUI.INK, true)
	_title.position = Vector2(BookUI.RIGHT_PAGE.position.x, BookUI.TITLE_Y)
	_title.size = Vector2(BookUI.RIGHT_PAGE.size.x, 60)
	_book.add_child(_title)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.size = Vector2(rp.size.x, rp.size.y - 60)
	_text.add_theme_font_size_override(&"normal_font_size", 16)
	_text.add_theme_color_override(&"default_color", BookUI.INK)
	_text.add_theme_constant_override(&"line_separation", 4)
	rp.add_child(_text)
	_read_btn = BookUI.button("Читать", _read, 16, 160)
	_read_btn.position = Vector2(0, rp.size.y - 50)
	rp.add_child(_read_btn)
	var hint := BookUI.ink("Esc — закрыть", 16, Color(BookUI.PARCH, 0.75))
	hint.position = Vector2(BookUI.SPREAD.x - 200, BookUI.SPREAD.y + 4)
	_book.add_child(hint)


func open() -> void:
	_open = true
	visible = true
	BookUI.open_anim(_book)
	AudioManager.play_sfx(&"book_open", 0.05, -4.0)
	var cats := _cats_with_entries()
	if _cat == "" or not cats.has(_cat):
		_cat = cats[0] if not cats.is_empty() else ""
	_sel = &""
	_refresh()


func close() -> void:
	_open = false
	visible = false


func is_open() -> bool:
	return _open


func _unlocked(cat: String) -> Array:
	return ArchiveData.ids_in(cat).filter(func(id: StringName) -> bool: return Progress.archive.has(id))


func _cats_with_entries() -> Array:
	var out := []
	for c in ArchiveData.CATEGORIES:
		if not _unlocked(c[0]).is_empty():
			out.append(c[0])
	return out


func _refresh() -> void:
	for c in _cats.get_children():
		c.queue_free()
	for c in _list.get_children():
		c.queue_free()
	for c in ArchiveData.CATEGORIES:
		var got := _unlocked(c[0]).size()
		if got == 0:
			continue
		var total := ArchiveData.ids_in(c[0]).size()
		var cid: String = c[0]
		var b := _entry_btn("%s  %d/%d" % [c[1], got, total], cid == _cat, func() -> void:
			_cat = cid
			_sel = &""
			AudioManager.play_sfx(&"page_turn", 0.08, -8.0)
			_refresh())
		_cats.add_child(b)
	if _cats.get_child_count() == 0:
		_cats.add_child(BookUI.ink("Пока пусто.", 16, BookUI.INK_SOFT))
	var ids := _unlocked(_cat)
	if _sel == &"" and not ids.is_empty():
		_sel = ids[0]
	for id in ids:
		var e := ArchiveData.entry(id)
		var sid: StringName = id
		_list.add_child(_entry_btn(String(e.get("title", "")), sid == _sel, func() -> void:
			_sel = sid
			_refresh()))
	var cur := ArchiveData.entry(_sel) if _sel != &"" else {}
	_title.text = String(cur.get("title", ""))
	_text.text = String(cur.get("text", "")).replace("\\n", "\n")
	_read_btn.visible = cur.has("book")


func _entry_btn(text: String, on: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override(&"font_size", 16)
	b.add_theme_color_override(&"font_color", BookUI.INK_RED if on else BookUI.INK)
	b.add_theme_color_override(&"font_hover_color", BookUI.INK_RED)
	b.add_theme_color_override(&"font_pressed_color", BookUI.INK_RED)
	b.pressed.connect(cb)
	return b


func _read() -> void:
	var e := ArchiveData.entry(_sel)
	if not e.has("book"):
		return
	var reader := get_tree().get_first_node_in_group(&"book_reader")
	if reader:
		visible = false
		await reader.open_book(String(e.book))
		visible = _open


func _input(event: InputEvent) -> void:
	if not _open or not visible:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
