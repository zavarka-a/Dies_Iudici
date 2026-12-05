extends Control
## Меню настроек (этап 06) — из главного меню и из паузы. Книжный разворот: слева разделы,
## справа их параметры. Всё применяется сразу и хранится в user://settings.cfg (Settings).
## Переназначение: нажать на клавишу действия → нажать новую (Esc — отмена). Если клавиша
## занята, можно заменить (у другого действия она снимется) или отменить.

const SECTIONS := [["controls", "Управление"], ["audio", "Звук"], ["video", "Графика"], ["ui", "Интерфейс"], ["game", "Игровой процесс"]]

var _open := false
var _book: Control
var _tabs: VBoxContainer
var _body: VBoxContainer
var _sec := "controls"
var _waiting: StringName = &""
var _wait_btn: Button
var _pending: InputEvent
var _status: Label


func _ready() -> void:
	add_to_group(&"settings_ui")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_book = BookUI.make_spread(self)
	var lp := BookUI.page(_book, false)
	var rp := BookUI.page(_book, true)
	BookUI.title(BookUI.LEFT_PAGE, "Настройки", _book)
	_tabs = VBoxContainer.new()
	_tabs.size = Vector2(lp.size.x, 300)
	_tabs.add_theme_constant_override(&"separation", 8)
	lp.add_child(_tabs)
	_status = BookUI.ink("", 16, BookUI.INK_RED, true)
	_status.position = Vector2(0, lp.size.y - 110)
	_status.size = Vector2(lp.size.x, 100)
	lp.add_child(_status)
	var scroll := ScrollContainer.new()
	scroll.size = rp.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rp.add_child(scroll)
	_body = VBoxContainer.new()
	_body.custom_minimum_size.x = rp.size.x - 18
	_body.add_theme_constant_override(&"separation", 6)
	scroll.add_child(_body)
	var hint := BookUI.ink("Esc — закрыть", 16, Color(BookUI.PARCH, 0.75))
	hint.position = Vector2(BookUI.SPREAD.x - 200, BookUI.SPREAD.y + 4)
	_book.add_child(hint)


func open() -> void:
	_open = true
	visible = true
	_waiting = &""
	_status.text = ""
	BookUI.open_anim(_book)
	AudioManager.play_sfx(&"book_open", 0.05, -4.0)
	_refresh()


func close() -> void:
	_open = false
	visible = false


func is_open() -> bool:
	return _open


func _refresh() -> void:
	for c in _tabs.get_children():
		c.queue_free()
	for s in SECTIONS:
		var sid: String = s[0]
		var b := BookUI.button(("▸ " if sid == _sec else "") + String(s[1]), func() -> void:
			_sec = sid
			_waiting = &""
			_status.text = ""
			_refresh(), 16, BookUI.LEFT_PAGE.size.x - 40)
		_tabs.add_child(b)
	for c in _body.get_children():
		c.queue_free()
	match _sec:
		"controls": _build_controls()
		"audio":
			for pair in [[&"vol_master", "Общая громкость"], [&"vol_music", "Музыка"], [&"vol_sfx", "Звуковые эффекты"], [&"vol_ambience", "Звуки окружения"], [&"vol_ui", "Интерфейс"]]:
				_slider(pair[0], pair[1], 0.0, 1.0, 0.05, "%d%%", 100.0)
		"video":
			_check(&"fullscreen", "Полноэкранный режим")
			_options(&"resolution", "Разрешение окна", Settings.RESOLUTIONS.map(func(r: Vector2i) -> String: return "%d × %d" % [r.x, r.y]))
			_check(&"vsync", "Вертикальная синхронизация")
			_options(&"max_fps", "Ограничение FPS", Settings.FPS_LIMITS.map(func(f: int) -> String: return "без ограничения" if f == 0 else str(f)))
			_slider(&"shake", "Дрожание камеры", 0.0, 1.0, 0.1, "%d%%", 100.0)
			_check(&"reduce_flashes", "Уменьшить яркие вспышки")
			_check(&"post_dither", "Дизеринг мира (выключите, если в игре чёрный экран)")
			_options(&"atmosphere", "Атмосферные эффекты", ["минимум", "средне", "полностью"])
		"ui":
			_slider(&"ui_scale", "Масштаб интерфейса", 0.75, 1.5, 0.05, "%d%%", 100.0)
			_check(&"minimap_visible", "Показывать мини-карту")
			_slider(&"minimap_scale", "Масштаб мини-карты", 0.75, 1.5, 0.05, "%d%%", 100.0)
			_slider(&"dialogue_text_scale", "Размер текста диалогов", 0.75, 1.5, 0.25, "%d%%", 100.0)
			_slider(&"text_speed", "Скорость появления текста", 0.0, 120.0, 5.0, "%d", 1.0)
			_body.add_child(BookUI.ink("0 — текст появляется сразу.", 16, BookUI.INK_SOFT, true))
		"game":
			_check(&"tutorial_hints", "Контекстные подсказки")
			_check(&"ledge_auto_climb", "Подтягиваться, удерживая направление к уступу")


func _row_label(text: String) -> Label:
	var l := BookUI.ink(text, 16, BookUI.INK)
	l.custom_minimum_size.x = 250
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _slider(key: StringName, text: String, lo: float, hi: float, step: float, fmt: String, mul: float) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 8)
	h.add_child(_row_label(text))
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size = Vector2(170, 24)
	s.value = float(Settings.get_value(key))
	var val := BookUI.ink(fmt % int(roundf(s.value * mul)), 16, BookUI.INK_SOFT)
	s.value_changed.connect(func(v: float) -> void:
		val.text = fmt % int(roundf(v * mul))
		Settings.set_value(key, v))
	h.add_child(s)
	h.add_child(val)
	_body.add_child(h)


func _check(key: StringName, text: String) -> void:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = bool(Settings.get_value(key))
	c.add_theme_font_size_override(&"font_size", 16)
	for st in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		c.add_theme_color_override(st, BookUI.INK)
	c.toggled.connect(func(on: bool) -> void: Settings.set_value(key, on))
	_body.add_child(c)


func _options(key: StringName, text: String, items: Array) -> void:
	var h := HBoxContainer.new()
	h.add_child(_row_label(text))
	var o := OptionButton.new()
	for it in items:
		o.add_item(String(it))
	o.selected = clampi(int(Settings.get_value(key)), 0, items.size() - 1)
	o.add_theme_font_size_override(&"font_size", 16)
	o.item_selected.connect(func(i: int) -> void: Settings.set_value(key, i))
	h.add_child(o)
	_body.add_child(h)


# ---------------------------------------------------------------- переназначение

func _build_controls() -> void:
	for pair in Settings.REBINDABLE:
		var a: StringName = pair[0]
		var h := HBoxContainer.new()
		h.add_child(_row_label(String(pair[1])))
		var b := BookUI.button(InputGlyphs.action_label(a), func() -> void: pass, 16, 200)
		b.pressed.connect(func() -> void: _start_wait(a, b))
		h.add_child(b)
		_body.add_child(h)
	_body.add_child(BookUI.button("Восстановить по умолчанию", func() -> void:
		Settings.reset_bindings()
		_status.text = "Управление по умолчанию восстановлено."
		_refresh(), 16))


func _start_wait(a: StringName, b: Button) -> void:
	_waiting = a
	_wait_btn = b
	_pending = null
	b.text = "нажмите клавишу…"
	_status.text = "Нажмите новую клавишу или кнопку мыши. Esc — отмена."


func _confirm_conflict(ev: InputEvent, clash: StringName) -> void:
	_pending = ev
	var name := String(clash)
	for p in Settings.REBINDABLE:
		if p[0] == clash:
			name = p[1]
	_status.text = "«%s» уже назначена: %s.\nНажмите её ещё раз, чтобы заменить, или Esc — отменить." % [InputGlyphs.event_label(ev), name]


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if _waiting != &"":
		if not event.is_pressed() or event.is_echo():
			return
		if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
			return
		get_viewport().set_input_as_handled()
		if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE and _waiting != &"pause":
			_waiting = &""
			_status.text = "Отменено."
			_refresh()
			return
		var ev := _clean(event)
		var clash := Settings.conflict_for(_waiting, ev)
		if clash != &"" and (_pending == null or not Settings._same(_pending, ev)):
			_confirm_conflict(ev, clash)
			return
		Settings.rebind(_waiting, ev, true)
		_status.text = "Готово: %s." % InputGlyphs.event_label(ev) + ("" if clash == &"" else " У прежнего действия клавиша снята.")
		_waiting = &""
		_refresh()
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## Копия события без модификаторов и состояния — так она хранится в InputMap.
func _clean(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var k := InputEventKey.new()
		k.physical_keycode = (event as InputEventKey).physical_keycode
		if k.physical_keycode == KEY_NONE:
			k.keycode = (event as InputEventKey).keycode
		return k
	if event is InputEventMouseButton:
		var m := InputEventMouseButton.new()
		m.button_index = (event as InputEventMouseButton).button_index
		return m
	var j := InputEventJoypadButton.new()
	j.button_index = (event as InputEventJoypadButton).button_index
	return j
