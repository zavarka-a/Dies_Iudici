extends Control
## Гримуар (GrimoireSystem + интерфейс, этап 05). Открывается клавишей G. Выглядит как раскрытая
## старая книга: слева — список найденных страниц и сама страница (зашифрованное название,
## формула, иллюстрация, подсказка, сведения о шифре), справа — инструмент расшифровки
## (кольцо алфавита со сдвигом для Цезаря, зеркальный алфавит для Атбаша, разворот строки),
## поле ответа, кнопка «Проверить» и статус заклинания; ниже — назначение заклинаний в слоты.
## Неверный ответ ничего не отнимает. Верный — символы вспыхивают, текст превращается
## в расшифрованный, звучит успех, заклинание выучено и сразу доступно для экипировки.
## Магию нельзя получить. Магию необходимо понять.

const P := preload("res://scripts/core/gothic_palette.gd")
const UI_FONT := "res://assets/fonts/DiesIudiciPixel-Regular.ttf"
const INK := Color("#2b1d14")
const INK_SOFT := Color("#5a4632")
const PAPER := Color("#d8c49c")
const PAPER_DARK := Color("#b89f74")
const GOLD := Color("#a8741f")

var _open := false
var _page_id: StringName = &""
var _shift := 0
var _list: VBoxContainer
var _title: Label
var _formula: Label
var _illus: TextureRect
var _hint: Label
var _cinfo: RichTextLabel
var _tool: Control
var _ring: CipherRing
var _shift_label: Label
var _preview: Label
## Этап 07: инструмент Виженера — ключ-слово и таблица шагов.
var _vig_box: VBoxContainer
var _vig_key: LineEdit
var _vig_grid: GridContainer
var _answer: LineEdit
var _check: Button
var _status: Label
var _slots_box: HBoxContainer
var _learned_box: VBoxContainer
var _book: Control
var _glow: CPUParticles2D
var _font: Font
var _transforming := false


func _ready() -> void:
	add_to_group(&"grimoire_ui")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	if ResourceLoader.exists(UI_FONT):
		_font = load(UI_FONT)
		var th := Theme.new()
		th.default_font = _font
		theme = th
	_build()
	Progress.page_found.connect(func(_id: StringName) -> void:
		if _open:
			_refresh())


# ================================================================ построение

func _paper(color: Color, border: Color, bw := 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(4)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	sb.set_content_margin_all(22)
	return sb


func _lbl(text: String, size: int, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	return l


func _btn(text: String, cb: Callable, size := 18) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	var n := _paper(PAPER_DARK, INK_SOFT, 2)
	n.set_content_margin_all(6)
	n.shadow_size = 0
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color("#e6d2a6")
	h.border_color = GOLD
	b.add_theme_stylebox_override(&"normal", n)
	b.add_theme_stylebox_override(&"hover", h)
	b.add_theme_stylebox_override(&"focus", h)
	b.add_theme_stylebox_override(&"pressed", h)
	b.add_theme_stylebox_override(&"disabled", n)
	b.add_theme_font_size_override(&"font_size", size)
	for c in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color"]:
		b.add_theme_color_override(c, INK)
	b.add_theme_color_override(&"font_disabled_color", Color(INK, 0.4))
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_page", 0.05, -6.0)
		cb.call())
	return b


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_book = Control.new()
	_book.position = Vector2(70, 34)
	_book.size = Vector2(1140, 652)
	add_child(_book)
	# переплёт
	var cover := Panel.new()
	cover.add_theme_stylebox_override(&"panel", _paper(Color("#3b1f1a"), Color("#1d0e0c"), 4))
	cover.size = _book.size
	_book.add_child(cover)
	var left := PanelContainer.new()
	left.add_theme_stylebox_override(&"panel", _paper(PAPER, PAPER_DARK, 2))
	left.position = Vector2(16, 16)
	left.size = Vector2(546, 620)
	_book.add_child(left)
	var right := PanelContainer.new()
	right.add_theme_stylebox_override(&"panel", _paper(PAPER, PAPER_DARK, 2))
	right.position = Vector2(578, 16)
	right.size = Vector2(546, 620)
	_book.add_child(right)
	var spine := ColorRect.new()
	spine.color = Color(0.1, 0.05, 0.03, 0.35)
	spine.position = Vector2(562, 16)
	spine.size = Vector2(16, 620)
	_book.add_child(spine)

	# ---- левая страница
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override(&"separation", 8)
	left.add_child(lv)
	lv.add_child(_lbl("ГРИМУАР", 30, Color("#5b2318"), HORIZONTAL_ALIGNMENT_CENTER))
	var pages_row := HBoxContainer.new()
	pages_row.add_theme_constant_override(&"separation", 8)
	lv.add_child(pages_row)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override(&"separation", 4)
	_list.custom_minimum_size = Vector2(170, 0)
	pages_row.add_child(_list)
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 6)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages_row.add_child(page)
	_title = _lbl("", 34, Color("#6b1d12"), HORIZONTAL_ALIGNMENT_CENTER)
	_title.pivot_offset = Vector2(160, 20)
	page.add_child(_title)
	_illus = TextureRect.new()
	_illus.custom_minimum_size = Vector2(96, 96)
	_illus.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_illus.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_illus.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	page.add_child(_illus)
	_formula = _lbl("", 20, INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	page.add_child(_formula)
	_hint = _lbl("", 18, INK)
	page.add_child(_hint)
	_cinfo = RichTextLabel.new()
	_cinfo.bbcode_enabled = true
	_cinfo.fit_content = true
	_cinfo.scroll_active = false
	_cinfo.add_theme_font_size_override(&"normal_font_size", 15)
	_cinfo.add_theme_color_override(&"default_color", INK_SOFT)
	page.add_child(_cinfo)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(spacer)
	lv.add_child(_lbl("Выученные заклинания и слоты (1 / 2 — выбор, F — произнести):", 15, INK_SOFT))
	_learned_box = VBoxContainer.new()
	_learned_box.add_theme_constant_override(&"separation", 4)
	lv.add_child(_learned_box)
	_slots_box = HBoxContainer.new()
	_slots_box.add_theme_constant_override(&"separation", 10)
	lv.add_child(_slots_box)

	# ---- правая страница: инструмент
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override(&"separation", 10)
	right.add_child(rv)
	rv.add_child(_lbl("Расшифровка", 26, Color("#5b2318"), HORIZONTAL_ALIGNMENT_CENTER))
	_tool = VBoxContainer.new()
	(_tool as VBoxContainer).add_theme_constant_override(&"separation", 8)
	rv.add_child(_tool)
	_ring = CipherRing.new()
	_ring.custom_minimum_size = Vector2(500, 230)
	_ring.font = _font
	_tool.add_child(_ring)
	var sh := HBoxContainer.new()
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.add_theme_constant_override(&"separation", 12)
	_tool.add_child(sh)
	sh.add_child(_btn("◀  назад", func() -> void: _set_shift(_shift + 1), 18))
	_shift_label = _lbl("Сдвиг: 0", 20, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_shift_label.custom_minimum_size = Vector2(130, 0)
	sh.add_child(_shift_label)
	sh.add_child(_btn("вперёд  ▶", func() -> void: _set_shift(_shift - 1), 18))
	_preview = _lbl("", 22, Color("#2c4a3e"), HORIZONTAL_ALIGNMENT_CENTER)
	_tool.add_child(_preview)
	_build_vigenere()
	rv.add_child(_lbl("Ответ — название заклинания латиницей:", 16, INK_SOFT))
	var ah := HBoxContainer.new()
	ah.add_theme_constant_override(&"separation", 10)
	rv.add_child(ah)
	_answer = LineEdit.new()
	_answer.custom_minimum_size = Vector2(330, 44)
	_answer.add_theme_font_size_override(&"font_size", 22)
	_answer.add_theme_color_override(&"font_color", INK)
	_answer.add_theme_color_override(&"caret_color", INK)
	var le := _paper(Color("#efe2c2"), INK_SOFT, 2)
	le.set_content_margin_all(8)
	le.shadow_size = 0
	_answer.add_theme_stylebox_override(&"normal", le)
	_answer.add_theme_stylebox_override(&"focus", le)
	_answer.placeholder_text = "например: FIREBALL"
	_answer.text_submitted.connect(func(_t: String) -> void: _on_check())
	ah.add_child(_answer)
	_check = _btn("Проверить", _on_check, 20)
	_check.custom_minimum_size = Vector2(150, 44)
	ah.add_child(_check)
	_status = _lbl("", 18, INK)
	rv.add_child(_status)
	var sp2 := Control.new()
	sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(sp2)
	rv.add_child(_lbl("G / Esc — закрыть книгу. Неверный ответ ничем не грозит.", 14, Color(INK_SOFT, 0.8), HORIZONTAL_ALIGNMENT_RIGHT))

	_glow = CPUParticles2D.new()
	_glow.emitting = false
	_glow.one_shot = true
	_glow.amount = 60
	_glow.lifetime = 1.2
	_glow.explosiveness = 0.85
	_glow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_glow.emission_rect_extents = Vector2(160, 20)
	_glow.direction = Vector2(0, -1)
	_glow.spread = 60.0
	_glow.initial_velocity_min = 40.0
	_glow.initial_velocity_max = 120.0
	_glow.gravity = Vector2(0, 40)
	_glow.scale_amount_min = 2.0
	_glow.scale_amount_max = 4.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.9, 0.5, 1.0))
	g.set_color(1, Color(1.0, 0.6, 0.2, 0.0))
	_glow.color_ramp = g
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	_glow.position = Vector2(400, 150)
	_book.add_child(_glow)


# ================================================================ открытие

func is_open() -> bool:
	return _open


func open(page_id: StringName = &"") -> void:
	if not (Progress.has(&"novice_grimoire") or Progress.grimoire() != null):
		GameEvents.message("Гримуара у тебя пока нет.")
		return
	_open = true
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	GameState.change_state(GameState.State.ALCHEMY)
	AudioManager.play_sfx(&"grimoire_open", 0.05)
	var pend := Progress.pending_pages()
	if page_id != &"":
		_page_id = page_id
	elif _page_id == &"" or Progress.get_page(_page_id) == null:
		_page_id = pend[0].id if not pend.is_empty() else (Progress.pages_found[0] if not Progress.pages_found.is_empty() else &"")
	_shift = 0
	if _vig_key:
		_vig_key.text = ""
	_answer.text = ""
	_status.text = ""
	_refresh()


func close() -> void:
	if not _open:
		return
	_open = false
	AudioManager.play_sfx(&"ui_page", 0.05, -4.0)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func() -> void: visible = false)
	if GameState.is_state(GameState.State.ALCHEMY):
		GameState.change_state(GameState.State.GAMEPLAY)


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		if event.is_action_pressed(&"grimoire") and GameState.is_state(GameState.State.GAMEPLAY):
			open()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"pause") or (event.is_action_pressed(&"grimoire") and not _answer.has_focus()):
		close()
		get_viewport().set_input_as_handled()


# ================================================================ содержимое

func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	for pid in Progress.pages_found:
		var pg := Progress.get_page(pid)
		var solved := Progress.is_page_solved(pid)
		var b := _btn(("✓ " if solved else "✎ ") + pg.label, func() -> void: _select(pid), 15)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(170, 34)
		b.clip_text = true
		if pid == _page_id:
			b.add_theme_color_override(&"font_color", Color("#6b1d12"))
		_list.add_child(b)
	if Progress.pages_found.is_empty():
		_list.add_child(_lbl("Страниц пока нет. Ищи обгоревшие листы в подземелье.", 15, INK_SOFT))
	_show_page()
	_refresh_slots()


func _select(pid: StringName) -> void:
	_page_id = pid
	_shift = 0
	_answer.text = ""
	_status.text = ""
	AudioManager.play_sfx(&"page_turn", 0.08)
	_refresh()


func _show_page() -> void:
	var pg := Progress.get_page(_page_id)
	_tool.visible = pg != null
	_answer.editable = pg != null and not Progress.is_page_solved(_page_id)
	_check.disabled = not _answer.editable
	if pg == null:
		_title.text = ""
		_formula.text = ""
		_hint.text = ""
		_cinfo.text = ""
		_illus.texture = null
		return
	var solved := Progress.is_page_solved(_page_id)
	var c := pg.cipher()
	var known := pg.cipher_id in Progress.known_ciphers
	# этап 07: письмо с ключом-словом читает только гримуар, который его поддерживает
	var g := Progress.grimoire()
	var held := g == null or String(pg.cipher_id) in g.ciphers
	known = known and held
	_answer.editable = _answer.editable and held
	_check.disabled = not _answer.editable
	_title.text = pg.answer if solved else pg.cipher_title
	_formula.text = pg.decoded_formula() if solved else pg.cipher_formula
	_hint.text = pg.hint
	var tex := UISkin.icon(pg.glyph_icon, 3)
	_illus.texture = tex
	_illus.modulate = Color(1, 1, 1) if solved else Color(0.35, 0.25, 0.2, 0.75)
	if known and c:
		_cinfo.text = "[b]Метод:[/b] %s. %s" % [c.title(), c.tutorial()]
	else:
		_cinfo.text = "[b]Метод:[/b] неизвестен. Где-то в подземелье должно быть объяснение этого письма." if held else "[b]Метод:[/b] этот гримуар не удерживает такое письмо: буквы расплываются. Нужен гримуар, который читает ключ-слово."
	_ring.visible = known
	_ring.mode = c.id() if c else &"none"
	_ring.cipher_text = pg.cipher_title
	_ring.shift = _shift
	_ring.queue_redraw()
	var shift_ui := known and c and c.key_kind == &"shift"
	var word_ui := known and c and c.key_kind == &"word"
	_vig_box.visible = word_ui
	_ring.visible = known and not word_ui
	if word_ui:
		_fill_vigenere(pg)
	_shift_label.get_parent().visible = shift_ui
	var d := posmod(-_shift + 13, 26) - 13  # шаги: минус — назад по алфавиту
	_shift_label.text = "Сдвиг: %+d" % d if d != 0 else "Сдвиг: 0"
	if known and c:
		if word_ui:
			_preview.text = "Проба: " + c.decode(pg.cipher_title, _vig_key.text) if Cipher.normalize(_vig_key.text) != "" else "Впиши ключ — таблица покажет каждый шаг."
		else:
			_preview.text = "Проба: " + (c.decode(pg.cipher_title, _shift) if shift_ui else c.decode(pg.cipher_title))
	else:
		_preview.text = ""
	if solved:
		var sp := Progress.get_spell(pg.spell_id)
		_status.text = "Расшифровано: %s. Заклинание выучено." % (sp.display_name if sp else String(pg.spell_id))
		_status.add_theme_color_override(&"font_color", Color("#2c4a3e"))


## Виженер: строка «Ключ» и таблица — буква шифра, буква ключа, сдвиг назад, исходная буква.
## Ключ вписывает сам игрок (он указан на странице), таблица считает шаги вместо него.
func _build_vigenere() -> void:
	_vig_box = VBoxContainer.new()
	_vig_box.add_theme_constant_override(&"separation", 6)
	_tool.add_child(_vig_box)
	var kh := HBoxContainer.new()
	kh.alignment = BoxContainer.ALIGNMENT_CENTER
	kh.add_theme_constant_override(&"separation", 10)
	_vig_box.add_child(kh)
	kh.add_child(_lbl("Ключ:", 20, INK))
	_vig_key = LineEdit.new()
	_vig_key.custom_minimum_size = Vector2(160, 40)
	_vig_key.max_length = 12
	_vig_key.placeholder_text = "слово-ключ"
	_vig_key.add_theme_font_size_override(&"font_size", 20)
	_vig_key.text_changed.connect(func(_t: String) -> void:
		AudioManager.play_sfx(&"ring_click", 0.1, -10.0)
		_show_page())
	kh.add_child(_vig_key)
	_vig_grid = GridContainer.new()
	_vig_grid.add_theme_constant_override(&"h_separation", 14)
	_vig_grid.add_theme_constant_override(&"v_separation", 4)
	var cc := CenterContainer.new()
	cc.add_child(_vig_grid)
	_vig_box.add_child(cc)
	_vig_box.add_child(_lbl("Под каждой буквой шифра стоит буква ключа. A — сдвиг 0, B — 1, C — 2… Верни букву шифра на столько шагов назад. Ключ повторяется.", 14, INK_SOFT))
	_vig_box.visible = false


func _fill_vigenere(pg: GrimoirePage) -> void:
	for ch in _vig_grid.get_children():
		ch.queue_free()
	var key := Cipher.normalize(_vig_key.text)
	var text := Cipher.normalize(pg.cipher_title)
	_vig_grid.columns = text.length() + 1
	var rows := [["Шифр"], ["Ключ"], ["Шагов назад"], ["Буква"]]
	var steps: Array = (pg.cipher() as VigenereCipher).steps(text, key) if key != "" else []
	for i in text.length():
		var st: Array = steps[i] if i < steps.size() else [text[i], "·", "·", "?"]
		rows[0].append(String(st[0]))
		rows[1].append(String(st[1]))
		rows[2].append(str(st[2]))
		rows[3].append(String(st[3]))
	for r in rows.size():
		for j in rows[r].size():
			var col := INK_SOFT if j == 0 else (Color("#2c4a3e") if r == 3 else INK)
			_vig_grid.add_child(_lbl(String(rows[r][j]), 14 if j == 0 else 20, col, HORIZONTAL_ALIGNMENT_CENTER))


func _set_shift(v: int) -> void:
	_shift = posmod(v, 26)
	AudioManager.play_sfx(&"ring_click", 0.1, -6.0)
	_show_page()


func _refresh_slots() -> void:
	for c in _learned_box.get_children():
		c.queue_free()
	for c in _slots_box.get_children():
		c.queue_free()
	var nslots := Progress.slots.size()
	for sid in Progress.learned:
		var sp := Progress.get_spell(sid)
		if sp == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 6)
		var ic := TextureRect.new()
		ic.texture = UISkin.icon(sp.icon_id, 1)
		ic.custom_minimum_size = Vector2(28, 28)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		row.add_child(ic)
		var l := _lbl("%s  (%d эфира, %.1f с)" % [sp.display_name, int(Progress.spell_cost(sp)), sp.cooldown], 15, INK)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		for i in nslots:
			var b := _btn("→ %d" % (i + 1), func() -> void:
				Progress.assign_slot(i, sid)
				_refresh_slots(), 14)
			if Progress.slots[i] == sid:
				b.disabled = true
			row.add_child(b)
		_learned_box.add_child(row)
	for i in nslots:
		var sid: StringName = Progress.slots[i]
		var sp := Progress.get_spell(sid) if sid != &"" else null
		_slots_box.add_child(_lbl("Слот %d: %s" % [i + 1, sp.display_name.split(" — ")[0] if sp else "—"], 16, Color("#5b2318") if i == Progress.active_slot else INK))


# ================================================================ проверка ответа

func _on_check() -> void:
	if _transforming or _page_id == &"" or Progress.is_page_solved(_page_id):
		return
	var pg := Progress.get_page(_page_id)
	if Progress.solve_page(_page_id, _answer.text):
		_success(pg)
	else:
		_status.text = "Символы молчат. Попробуй ещё раз — ошибка ничего не стоит."
		_status.add_theme_color_override(&"font_color", Color("#7a2a1a"))
		AudioManager.play_sfx(&"formula_fail", 0.05, -6.0)
		var tw := create_tween()
		var x := _answer.position.x
		for k in [8.0, -8.0, 5.0, -5.0, 0.0]:
			tw.tween_property(_answer, "position:x", x + k, 0.04)


## Успех: символы вспыхивают, шифр превращается в имя заклинания буква за буквой.
func _success(pg: GrimoirePage) -> void:
	_transforming = true
	AudioManager.play_sfx(&"decipher_success", 0.0)
	_glow.restart()
	_glow.emitting = true
	var from := pg.cipher_title
	var to := pg.answer
	var n := maxi(from.length(), to.length())
	for i in n + 1:
		var s := ""
		for j in n:
			if j < i:
				s += to[j] if j < to.length() else ""
			else:
				s += String.chr(65 + randi() % 26) if j < from.length() else ""
		_title.text = s
		_title.add_theme_color_override(&"font_color", Color(1.0, 0.75, 0.25).lerp(Color("#6b1d12"), float(i) / n))
		await get_tree().create_timer(0.06, true).timeout
	var tw := create_tween()
	_title.scale = Vector2(1.25, 1.25)
	tw.tween_property(_title, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK)
	_illus.modulate = Color(2.0, 1.6, 0.8)
	create_tween().tween_property(_illus, "modulate", Color.WHITE, 0.8)
	var sp := Progress.get_spell(pg.spell_id)
	_status.text = "Пламя понято. %s выучено и назначено в слот." % (sp.display_name if sp else "Заклинание")
	_status.add_theme_color_override(&"font_color", Color("#2c4a3e"))
	_transforming = false
	_refresh()
	if sp:
		GameEvents.hint("Изучено: %s. {cast} — произнести." % sp.display_name, 6.0)


# ================================================================ кольцо алфавита

## Инструмент расшифровки: два кольца алфавита. Внешнее — буквы шифра, внутреннее — открытый
## текст со сдвигом (Цезарь). Для Атбаша — зеркальные пары, для обратного письма — стрелка.
class CipherRing extends Control:
	const AB := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	var mode: StringName = &"caesar"
	var shift := 0
	var cipher_text := ""
	var font: Font

	func _draw() -> void:
		var f := font if font else get_theme_default_font()
		var c := size * 0.5
		var ink := Color("#2b1d14")
		var red := Color("#7a2a1a")
		match mode:
			&"caesar":
				var r1 := 104.0
				var r2 := 78.0
				draw_arc(c, r1 + 12, 0, TAU, 64, Color(ink, 0.5), 2.0)
				draw_arc(c, (r1 + r2) * 0.5, 0, TAU, 64, Color(ink, 0.25), 1.0)
				draw_arc(c, r2 - 12, 0, TAU, 64, Color(ink, 0.5), 2.0)
				var used := {}
				for ch in cipher_text:
					used[ch] = true
				for i in 26:
					var a := -PI * 0.5 + TAU * i / 26.0
					var p1 := c + Vector2(cos(a), sin(a)) * r1
					var p2 := c + Vector2(cos(a), sin(a)) * r2
					var hot := used.has(AB[i])
					draw_string(f, p1 + Vector2(-6, 7), AB[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, red if hot else ink)
					var plain := AB[posmod(i - shift, 26)]
					draw_string(f, p2 + Vector2(-5, 6), plain, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#2c4a3e") if hot else Color(ink, 0.6))
				draw_string(f, c + Vector2(-60, 6), "шифр → текст", HORIZONTAL_ALIGNMENT_LEFT, 120, 14, Color(ink, 0.6))
			&"atbash":
				for i in 13:
					var x := 20.0 + i * 37.0
					draw_string(f, Vector2(x, c.y - 30), AB[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
					draw_line(Vector2(x + 6, c.y - 22), Vector2(x + 6, c.y + 8), Color(ink, 0.35), 1.0)
					draw_string(f, Vector2(x, c.y + 28), AB[25 - i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, red)
				draw_string(f, Vector2(20, c.y + 70), "Алфавит сложен пополам: верхняя буква ↔ нижняя.", HORIZONTAL_ALIGNMENT_LEFT, 480, 15, Color(ink, 0.7))
			&"reverse":
				draw_string(f, Vector2(20, c.y - 10), cipher_text, HORIZONTAL_ALIGNMENT_LEFT, 480, 26, red)
				draw_string(f, Vector2(20, c.y + 30), "◀ читай справа налево", HORIZONTAL_ALIGNMENT_LEFT, 480, 16, Color(ink, 0.7))
