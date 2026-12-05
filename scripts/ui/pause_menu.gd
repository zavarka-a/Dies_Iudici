extends Control
## Меню паузы (Esc, этап 05): Продолжить, Сохранить, Загрузить, Архив, Настройки, Управление,
## В главное меню. Архив (ArchiveSystem, интерфейс) — категории слева, открытые записи и текст
## справа; ещё не встреченное не раскрывается (только счётчик «найдено N из M»).
## Настройки громкости и полноэкранного режима сохраняются в user://settings.cfg.

const P := preload("res://scripts/core/gothic_palette.gd")
const UI_FONT := "res://assets/fonts/DiesIudiciPixel-Regular.ttf"
const SETTINGS := "user://settings.cfg"
const CONTROLS_TEXT := """A / D — идти и бежать          Ctrl — медленный шаг
Пробел — прыжок; в воздухе ещё раз — двойной прыжок (с Кольцом третьего неба — тройной)
Shift — уклонение; в прыжке — рывок в воздухе
ЛКМ — атака (связка оружия), в прыжке — удар в воздухе
ПКМ — нажать в момент удара: парирование / отбить снаряд с золотой каймой; удерживать — блок
F — произнести выбранное заклинание (прицел — мышь)          1 / 2 — выбрать слот заклинания
R — сменить основное и запасное оружие          Q — повязка
E — взаимодействие          B — инвентарь и снаряжение          G — гримуар (расшифровка)
Enter — пропустить мысль героя          Esc — пауза          F11 — полный экран"""

var _panel: PanelContainer
var _menu: VBoxContainer
var _sub: PanelContainer
var _sub_box: VBoxContainer
var _status: Label
var _font: Font


func _ready() -> void:
	add_to_group(&"pause_menu")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	if ResourceLoader.exists(UI_FONT):
		_font = load(UI_FONT)
		var th := Theme.new()
		th.default_font = _font
		theme = th
	_build()
	load_settings()
	GameState.state_changed.connect(func(_a: GameState.State, cur: GameState.State) -> void:
		var show := cur == GameState.State.PAUSED
		if show and not visible:
			_show()
		elif not show and visible:
			visible = false)


func _lbl(text: String, size: int, color: Color = P.PARCHMENT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", P.ABYSS_BLACK)
	l.add_theme_constant_override(&"outline_size", 4)
	return l


func _btn(text: String, cb: Callable, size := 22, w := 300.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 50)
	UISkin.style_button(b, size, 1)
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_page", 0.05, -4.0)
		cb.call())
	b.mouse_entered.connect(b.grab_focus)
	return b


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(P.ABYSS_BLACK, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override(&"panel", UISkin.frame("window_double", 2, 32))
	_panel.position = Vector2(60, 70)
	_panel.size = Vector2(380, 580)
	add_child(_panel)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override(&"separation", 10)
	_panel.add_child(_menu)
	var t := _lbl("ПАУЗА", 40, P.CANDLELIGHT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(t)
	_menu.add_child(_btn("Продолжить", resume))
	_menu.add_child(_btn("Сохранить", _on_save))
	_menu.add_child(_btn("Загрузить", _on_load))
	_menu.add_child(_btn("Архив", _open_overlay.bind(&"archive_ui")))
	_menu.add_child(_btn("Настройки", _open_overlay.bind(&"settings_ui")))
	_menu.add_child(_btn("В главное меню", _on_main_menu))
	_status = _lbl("", 15, Color(P.MOONLIGHT, 0.85))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu.add_child(_status)
	_sub = PanelContainer.new()
	_sub.add_theme_stylebox_override(&"panel", UISkin.frame("window", 2, 24))
	_sub.position = Vector2(460, 70)
	_sub.size = Vector2(760, 580)
	_sub.visible = false
	add_child(_sub)
	_sub_box = VBoxContainer.new()
	_sub_box.add_theme_constant_override(&"separation", 10)
	_sub.add_child(_sub_box)


func _show() -> void:
	visible = true
	_sub.visible = false
	_status.text = "Время в пути: %s · уровень %d · %d золота" % [Progress.elapsed_text(), Progress.level, Progress.gold]
	(_menu.get_child(1) as Button).grab_focus()


## Архив и настройки — отдельные книжные окна поверх паузы (этап 06).
func _open_overlay(group: StringName) -> void:
	var ui := get_tree().get_first_node_in_group(group)
	if ui:
		ui.open()


func _overlay_open() -> bool:
	for g in [&"archive_ui", &"settings_ui", &"book_reader"]:
		var ui := get_tree().get_first_node_in_group(g)
		if ui and ui.is_open():
			return true
	return false


func resume() -> void:
	if GameState.is_state(GameState.State.PAUSED):
		GameState.restore_previous()


func _unhandled_input(event: InputEvent) -> void:
	if visible and _sub.visible and event.is_action_pressed(&"pause"):
		_sub.visible = false
		get_viewport().set_input_as_handled()


func _clear_sub(title: String) -> void:
	for c in _sub_box.get_children():
		c.queue_free()
	_sub.visible = true
	_sub_box.add_child(_lbl(title, 30, P.CANDLELIGHT))
	_sub_box.add_child(UISkin.divider(680, 1))


# ================================================================ сохранение

func _on_save() -> void:
	var main := get_tree().get_first_node_in_group(&"main")
	if main and main.get(&"boss_active"):
		_status.text = "Во время боя с Хранителем сохраниться нельзя."
		return
	_status.text = "Игра сохранена." if SaveSystem.save_game(false) else "Не удалось сохранить."


func _on_load() -> void:
	if not SaveSystem.has_save():
		_status.text = "Сохранений пока нет."
		return
	GameState.change_state(GameState.State.GAMEPLAY)
	SaveSystem.load_game()


func _on_main_menu() -> void:
	Dialogue.clear()
	get_tree().paused = false
	GameState.change_state(GameState.State.MAIN_MENU)
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


# ================================================================ архив

var _arch_cat := "history"
var _arch_sel: StringName = &""


func _show_archive() -> void:
	_clear_sub("Архив")
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 12)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sub_box.add_child(h)
	var cats := VBoxContainer.new()
	cats.add_theme_constant_override(&"separation", 4)
	h.add_child(cats)
	for c in ArchiveData.CATEGORIES:
		var ids := ArchiveData.ids_in(c[0])
		var n := ids.filter(func(id: StringName) -> bool: return Progress.archive.has(id)).size()
		var b := _btn("%s  %d/%d" % [c[1], n, ids.size()], func() -> void:
			_arch_cat = c[0]
			_arch_sel = &""
			_show_archive(), 16, 220.0)
		b.custom_minimum_size.y = 40
		if c[0] == _arch_cat:
			b.add_theme_color_override(&"font_color", P.CANDLELIGHT)
		cats.add_child(b)
	var entries := VBoxContainer.new()
	entries.add_theme_constant_override(&"separation", 4)
	entries.custom_minimum_size.x = 200
	h.add_child(entries)
	var shown := 0
	for id in ArchiveData.ids_in(_arch_cat):
		if not Progress.archive.has(id):
			continue
		shown += 1
		var e := ArchiveData.entry(id)
		var b := Button.new()
		b.text = e.title
		b.clip_text = true
		b.custom_minimum_size = Vector2(200, 34)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override(&"font_size", 15)
		b.add_theme_stylebox_override(&"normal", UISkin.frame("cell", 1, 4))
		b.add_theme_stylebox_override(&"hover", UISkin.frame("slot", 1, 4))
		b.add_theme_stylebox_override(&"focus", UISkin.frame("slot", 1, 4))
		b.add_theme_color_override(&"font_color", P.CANDLELIGHT if id == _arch_sel else P.PARCHMENT)
		b.pressed.connect(func() -> void:
			_arch_sel = id
			AudioManager.play_sfx(&"page_turn", 0.08, -6.0)
			_show_archive())
		entries.add_child(b)
	var total := ArchiveData.ids_in(_arch_cat).size()
	if total - shown > 0:
		entries.add_child(_lbl("…и ещё %d неизвестных записей" % (total - shown), 13, Color(P.PARCHMENT, 0.5)))
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.custom_minimum_size = Vector2(280, 420)
	text.add_theme_font_size_override(&"normal_font_size", 17)
	text.add_theme_color_override(&"default_color", P.PARCHMENT)
	if _arch_sel != &"":
		var e := ArchiveData.entry(_arch_sel)
		text.text = "[color=#be8544][font_size=22]%s[/font_size][/color]\n\n%s" % [e.title, e.text]
	else:
		text.text = "[color=#59777b]Выбери запись. Архив пополняется сам: встречи, находки, расшифровки и места.[/color]"
	h.add_child(text)


# ================================================================ настройки

func _show_settings() -> void:
	_clear_sub("Настройки")
	for bus in [["Master", "Общая громкость"], ["Music", "Музыка"], ["SFX", "Звуки"], ["Ambience", "Окружение"]]:
		var idx := AudioServer.get_bus_index(bus[0])
		if idx < 0:
			continue
		var h := HBoxContainer.new()
		h.add_theme_constant_override(&"separation", 12)
		var l := _lbl(bus[1], 19)
		l.custom_minimum_size.x = 220
		h.add_child(l)
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.custom_minimum_size = Vector2(380, 30)
		s.value = db_to_linear(AudioServer.get_bus_volume_db(idx))
		s.value_changed.connect(func(v: float) -> void:
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
			save_settings())
		h.add_child(s)
		_sub_box.add_child(h)
	var fs := CheckButton.new()
	fs.text = "Полный экран (F11)"
	fs.add_theme_font_size_override(&"font_size", 19)
	fs.add_theme_color_override(&"font_color", P.PARCHMENT)
	fs.button_pressed = get_window().mode == Window.MODE_FULLSCREEN
	fs.toggled.connect(func(on: bool) -> void:
		get_window().mode = Window.MODE_FULLSCREEN if on else Window.MODE_WINDOWED
		save_settings())
	_sub_box.add_child(fs)


func save_settings() -> void:
	var cf := ConfigFile.new()
	for bus in ["Master", "Music", "SFX", "Ambience"]:
		var idx := AudioServer.get_bus_index(bus)
		if idx >= 0:
			cf.set_value("audio", bus, AudioServer.get_bus_volume_db(idx))
	cf.set_value("video", "fullscreen", get_window().mode == Window.MODE_FULLSCREEN)
	cf.save(SETTINGS)


func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS) != OK:
		return
	for bus in ["Master", "Music", "SFX", "Ambience"]:
		var idx := AudioServer.get_bus_index(bus)
		if idx >= 0 and cf.has_section_key("audio", bus):
			AudioServer.set_bus_volume_db(idx, float(cf.get_value("audio", bus)))


# ================================================================ управление

func _show_controls() -> void:
	_clear_sub("Управление")
	var l := _lbl(CONTROLS_TEXT, 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 700
	l.add_theme_constant_override(&"line_spacing", 6)
	_sub_box.add_child(l)
