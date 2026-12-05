extends Control
## Игровой интерфейс (этап 05, UIManager-часть HUD). Минимальный: без портрета — только тонкие
## полосы здоровья, эфира (маны) и выносливости, маленький индикатор оружия, индикатор
## выбранного заклинания, компактная полоса опыта внизу с уровнем персонажа.
## Плюс подсказка взаимодействия, сообщения, подсказки обучения, полоса босса, окно чтения,
## эффект «LEVEL UP» и отметка о сохранении. Всё обновляется по сигналам, без опроса.

const P := preload("res://scripts/core/gothic_palette.gd")
const UI_FONT := "res://assets/fonts/DiesIudiciPixel-Regular.ttf"

var _prompt: Label
var _notice: Label
var _notice_tw: Tween
var _bars := {}
var _ghost: TextureProgressBar
var _status: Control
var _weapon_icon: TextureRect
var _weapon_off: TextureRect
var _spell: SpellIndicator
var _xp_bar: TextureProgressBar
var _xp_label: Label
var _hint: PanelContainer
var _hint_label: RichTextLabel
var _hint_tw: Tween
var _toasts: VBoxContainer
var _boss_box: VBoxContainer
var _boss_bar: TextureProgressBar
var _boss_name: Label
var _banner: Label
var _levelup: Label
var _saved: Label
var _reading: PanelContainer
var _reading_title: Label
var _reading_text: RichTextLabel
var _reading_open := false
var _player: PlayerController
var _font: Font


func _ready() -> void:
	add_to_group(&"hud")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(UI_FONT):
		_font = load(UI_FONT)
		var th := Theme.new()
		th.default_font = _font
		theme = th
	_build_status()
	_build_xp()
	_build_texts()
	_build_boss()
	_build_reading()
	# этап 06: мини-карта (верхний правый угол); всплывающие сообщения — под ней
	var mm := Minimap.new()
	add_child(mm)
	GameEvents.notify.connect(show_notice)
	GameEvents.hint_requested.connect(show_hint)
	GameEvents.hint_hidden.connect(hide_hint)
	GameEvents.item_picked.connect(_on_item)
	GameEvents.boss_started.connect(_on_boss_started)
	GameEvents.boss_health.connect(func(c: float, m: float) -> void:
		_boss_bar.max_value = m
		_boss_bar.value = c)
	GameEvents.boss_ended.connect(func() -> void:
		create_tween().tween_property(_boss_box, "modulate:a", 0.0, 1.0))
	GameEvents.game_saved.connect(_on_saved)
	GameEvents.xp_gained.connect(_on_xp_gained)
	Progress.xp_changed.connect(_on_xp_changed)
	Progress.level_up.connect(_on_level_up)
	Progress.equipment_changed.connect(func(_s: StringName) -> void: _update_weapon())
	Progress.slots_changed.connect(func() -> void: _spell.queue_redraw())
	Progress.spell_learned.connect(func(_s: StringName) -> void: _spell.queue_redraw())
	GameState.state_changed.connect(func(_a: GameState.State, cur: GameState.State) -> void:
		var show := cur in [GameState.State.GAMEPLAY, GameState.State.DIALOGUE, GameState.State.CUTSCENE]
		_status.visible = show and _player != null and cur != GameState.State.CUTSCENE
		_xp_bar.get_parent().visible = _status.visible
		_prompt.visible = cur == GameState.State.GAMEPLAY
		_hint.visible = show)
	_on_xp_changed(Progress.xp, Progress.xp_needed(), Progress.level)
	_update_weapon()


# ================================================================ построение

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", P.ABYSS_BLACK)
	l.add_theme_constant_override(&"outline_size", 5)
	return l


## Полоса из текстур Kenney RPG (kind: vita / aether / stamina / boss).
func _bar(kind: String, w: float, h: float, k := 1) -> TextureProgressBar:
	var bar := TextureProgressBar.new()
	bar.custom_minimum_size = Vector2(w, h)
	bar.size = Vector2(w, h)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.step = 0.0
	UISkin.style_bar(bar, kind, k)
	return bar


func _build_status() -> void:
	_status = Control.new()
	_status.position = Vector2(18, 16)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.visible = false
	add_child(_status)
	# тонкие полосы: здоровье длиннее, эфир и выносливость — короче
	var y := 0.0
	for e in [["vita", 260.0, 16.0], ["aether", 210.0, 11.0], ["stamina", 210.0, 11.0]]:
		if e[0] == "vita":
			_ghost = _bar("boss", e[1], e[2])
			_ghost.position = Vector2(0, y)
			_ghost.modulate = Color(1.0, 0.85, 0.7, 0.55)
			_status.add_child(_ghost)
		var b := _bar(e[0], e[1], e[2])
		b.position = Vector2(0, y)
		_status.add_child(b)
		_bars[e[0]] = b
		y += e[2] + 5.0
	# индикатор оружия: основное + маленькое запасное
	var ws := PanelContainer.new()
	ws.add_theme_stylebox_override(&"panel", UISkin.frame("slot", 1, 3))
	ws.position = Vector2(0, y + 4)
	ws.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.add_child(ws)
	_weapon_icon = TextureRect.new()
	_weapon_icon.custom_minimum_size = Vector2(34, 34)
	_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ws.add_child(_weapon_icon)
	_weapon_off = TextureRect.new()
	_weapon_off.custom_minimum_size = Vector2(20, 20)
	_weapon_off.size = Vector2(20, 20)
	_weapon_off.position = Vector2(38, y + 26)
	_weapon_off.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_off.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weapon_off.modulate = Color(1, 1, 1, 0.6)
	_status.add_child(_weapon_off)
	var rk := _label("R", 12, Color(P.PARCHMENT, 0.6))
	rk.position = Vector2(42, y + 4)
	_status.add_child(rk)
	_spell = SpellIndicator.new()
	_spell.position = Vector2(66, y + 4)
	_spell.size = Vector2(230, 44)
	_status.add_child(_spell)


func _build_xp() -> void:
	var box := Control.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_top = -26
	box.offset_bottom = -8
	box.offset_left = 18
	box.offset_right = -18
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.visible = false
	add_child(box)
	_xp_label = _label("Ур. 1", 16, P.CANDLELIGHT)
	_xp_label.position = Vector2(0, -3)
	box.add_child(_xp_label)
	_xp_bar = _bar("stamina", 1170, 8)
	_xp_bar.position = Vector2(64, 5)
	_xp_bar.modulate = Color(1.15, 0.95, 0.6)
	box.add_child(_xp_bar)


func _build_texts() -> void:
	_prompt = _label("", 20, P.PARCHMENT)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_top = -190
	_prompt.offset_bottom = -160
	_prompt.offset_left = -300
	_prompt.offset_right = 300
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_prompt)
	_notice = _label("", 19, P.PARCHMENT)
	_notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_notice.offset_top = 24
	_notice.offset_bottom = 56
	_notice.offset_left = -440
	_notice.offset_right = 440
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.modulate.a = 0.0
	add_child(_notice)
	_hint = PanelContainer.new()
	_hint.add_theme_stylebox_override(&"panel", UISkin.frame("plate", 2, 16))
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.offset_left = -300
	_hint.offset_right = 300
	_hint.offset_top = 64
	_hint.offset_bottom = 112
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.modulate.a = 0.0
	add_child(_hint)
	_hint_label = RichTextLabel.new()
	_hint_label.bbcode_enabled = true
	_hint_label.fit_content = true
	_hint_label.scroll_active = false
	_hint_label.add_theme_font_size_override(&"normal_font_size", 19)
	_hint_label.add_theme_color_override(&"default_color", P.PARCHMENT)
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_child(_hint_label)
	_toasts = VBoxContainer.new()
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_toasts.offset_left = -360
	_toasts.offset_right = -20
	_toasts.offset_top = 190
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)
	_levelup = _label("LEVEL UP", 56, Color(1.0, 0.86, 0.45))
	_levelup.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_levelup.offset_left = -400
	_levelup.offset_right = 400
	_levelup.offset_top = -200
	_levelup.offset_bottom = -120
	_levelup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_levelup.add_theme_constant_override(&"outline_size", 12)
	_levelup.modulate.a = 0.0
	_levelup.pivot_offset = Vector2(400, 40)
	add_child(_levelup)
	_saved = _label("Игра сохранена", 16, Color(P.MOONLIGHT, 0.85))
	_saved.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_saved.offset_left = -220
	_saved.offset_top = -60
	_saved.offset_right = -20
	_saved.offset_bottom = -36
	_saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_saved.modulate.a = 0.0
	add_child(_saved)


func _build_boss() -> void:
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_boss_box.offset_left = -360
	_boss_box.offset_right = 360
	_boss_box.offset_top = -100
	_boss_box.offset_bottom = -44
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_theme_constant_override(&"separation", 4)
	add_child(_boss_box)
	_boss_name = _label("", 22, Color(0.82, 1.0, 0.95))
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_name)
	var bf := PanelContainer.new()
	bf.add_theme_stylebox_override(&"panel", UISkin.frame("plate", 2, 8))
	bf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar = _bar("boss", 700, 18, 2)
	bf.add_child(_boss_bar)
	_boss_box.add_child(bf)
	_boss_box.visible = false
	_banner = _label("", 46, P.MOONLIGHT)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_banner.offset_left = -600
	_banner.offset_right = 600
	_banner.offset_top = -140
	_banner.offset_bottom = -60
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_constant_override(&"outline_size", 10)
	_banner.modulate.a = 0.0
	add_child(_banner)


func _build_reading() -> void:
	_reading = PanelContainer.new()
	_reading.add_theme_stylebox_override(&"panel", UISkin.frame("window_double", 2, 44))
	_reading.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_reading.offset_left = -420
	_reading.offset_right = 420
	_reading.offset_top = -220
	_reading.offset_bottom = 220
	add_child(_reading)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 14)
	_reading.add_child(v)
	_reading_title = _label("", 26, P.CANDLELIGHT)
	_reading_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_reading_title)
	v.add_child(UISkin.divider(420))
	_reading_text = RichTextLabel.new()
	_reading_text.bbcode_enabled = true
	_reading_text.fit_content = true
	_reading_text.custom_minimum_size = Vector2(720, 160)
	_reading_text.add_theme_font_size_override(&"normal_font_size", 22)
	_reading_text.add_theme_color_override(&"default_color", P.PARCHMENT)
	v.add_child(_reading_text)
	var close := _label("E / Enter — закрыть", 14, Color(P.PARCHMENT, 0.55))
	close.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(close)
	_reading.visible = false


# ================================================================ привязка к герою

func bind_player(player: PlayerController) -> void:
	_player = player
	_status.visible = true
	_xp_bar.get_parent().visible = true
	_spell.player = player
	player.interaction_target_changed.connect(func(t: Interactable) -> void:
		_prompt.text = "[%s] %s" % [InputGlyphs.action_label(&"interact"), t.get_interaction_text()] if t else "")
	var s := player.stats
	s.health_changed.connect(func(c: float, m: float, d: float) -> void:
		_set_bar("vita", c, m)
		if d < 0.0:
			var tw := create_tween()
			tw.tween_interval(0.35)
			tw.tween_property(_ghost, "value", c, 0.4)
		else:
			_ghost.max_value = m
			_ghost.value = c)
	s.aether_changed.connect(func(c: float, m: float) -> void: _set_bar("aether", c, m))
	s.stamina_changed.connect(func(c: float, m: float) -> void: _set_bar("stamina", c, m))
	s.stats_recalculated.connect(_resize_bars)
	_set_bar("vita", s.current_health, s.max_health)
	_ghost.max_value = s.max_health
	_ghost.value = s.current_health
	_set_bar("aether", s.current_aether, s.max_aether)
	_set_bar("stamina", s.current_stamina, s.max_stamina)
	_resize_bars()
	player.magic.cooldowns_changed.connect(_spell.queue_redraw)
	_update_weapon()


## Длина полос растёт с максимумом (уровни и экипировка видны сразу).
func _resize_bars() -> void:
	if _player == null:
		return
	var s := _player.stats
	var w := clampf(160.0 + s.max_health, 200.0, 360.0)
	_bars["vita"].size.x = w
	_ghost.size.x = w
	_bars["aether"].size.x = clampf(120.0 + s.max_aether * 1.1, 160.0, 300.0)
	_bars["stamina"].size.x = clampf(110.0 + s.max_stamina, 160.0, 300.0)
	_set_bar("aether", s.current_aether, s.max_aether)


func _set_bar(key: String, value: float, maximum: float) -> void:
	var bar: Range = _bars[key]
	bar.max_value = maximum
	bar.value = value
	if key == "aether" and _player:
		bar.modulate.a = 1.0 if _player.stats.has_grimoire else 0.3


func _update_weapon() -> void:
	if _weapon_icon == null:
		return
	var w := Progress.equipped_item(&"weapon")
	var o := Progress.equipped_item(&"weapon_off")
	_weapon_icon.texture = w.icon() if w else UISkin.icon(&"empty_slot", 1)
	_weapon_off.texture = o.icon() if o else null
	if _player and _bars.has("aether"):
		_set_bar("aether", _player.stats.current_aether, _player.stats.max_aether)


# ================================================================ опыт и уровень

func _on_xp_changed(xp: int, need: int, lvl: int) -> void:
	_xp_bar.max_value = need
	create_tween().tween_property(_xp_bar, "value", float(xp), 0.35)
	_xp_label.text = "Ур. %d" % lvl


func _on_xp_gained(amount: int, _reason: String) -> void:
	if amount <= 0 or _player == null:
		return
	var l := _label("+%d опыта" % amount, 15, Color(1.0, 0.86, 0.5, 0.9))
	l.position = Vector2(64, size.y - 52)
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 18, 1.0)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.0)
	tw.tween_callback(l.queue_free)


func _on_level_up(lvl: int) -> void:
	_levelup.text = "LEVEL UP  ·  %d" % lvl
	_levelup.scale = Vector2(0.6, 0.6)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_levelup, "modulate:a", 1.0, 0.25)
	tw.tween_property(_levelup, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(1.6)
	tw.chain().tween_property(_levelup, "modulate:a", 0.0, 0.8)
	AudioManager.play_sfx(&"level_up", 0.0)
	if _player:
		CombatFX.burst(_player.global_position + Vector2(0, -20), Color(1.0, 0.85, 0.4), 40, 110.0, -40.0, 1.1)
		CombatFX.air_ring(_player.global_position, Color(1.0, 0.85, 0.45), true)
	show_hint("Новый уровень: очко характеристик ({inventory}).", 4.0)


func _on_saved(auto: bool) -> void:
	_saved.text = "Автосохранение" if auto else "Игра сохранена"
	var tw := create_tween()
	tw.tween_property(_saved, "modulate:a", 1.0, 0.3)
	tw.tween_interval(1.6)
	tw.tween_property(_saved, "modulate:a", 0.0, 0.6)


# ================================================================ сообщения

func show_notice(text: String) -> void:
	_notice.text = InputGlyphs.format(text)
	if _notice_tw:
		_notice_tw.kill()
	_notice_tw = create_tween()
	_notice_tw.tween_property(_notice, "modulate:a", 1.0, 0.15)
	_notice_tw.tween_interval(2.8)
	_notice_tw.tween_property(_notice, "modulate:a", 0.0, 0.6)


## Подсказка обучения: клавиши подсвечиваются.
func show_hint(text: String, duration := 5.0) -> void:
	if not bool(Settings.get_value(&"tutorial_hints", true)):
		return   # настройка «Контекстные подсказки» выключена
	text = InputGlyphs.format(text)
	var rx := RegEx.create_from_string("(ЛКМ|ПКМ|Shift|Пробел|Space|Tab|Enter|Esc|\\b[ABDEFGQRI]\\b|\\b[1-4]\\b)")
	_hint_label.text = "[center]" + rx.sub(text, "[color=#be8544][b]$1[/b][/color]", true) + "[/center]"
	if _hint_tw:
		_hint_tw.kill()
	_hint_tw = create_tween()
	_hint_tw.tween_property(_hint, "modulate:a", 1.0, 0.3)
	if duration > 0.0:
		_hint_tw.tween_interval(duration)
		_hint_tw.tween_property(_hint, "modulate:a", 0.0, 0.8)
	AudioManager.play_sfx(&"ui_hint", 0.0, -10.0)


func hide_hint() -> void:
	if _hint_tw:
		_hint_tw.kill()
	_hint_tw = create_tween()
	_hint_tw.tween_property(_hint, "modulate:a", 0.0, 0.5)


func _on_item(id: StringName, amount: int) -> void:
	var l := HBoxContainer.new()
	l.alignment = BoxContainer.ALIGNMENT_END
	l.add_theme_constant_override(&"separation", 6)
	var txt := "+%d  золота" % amount if id == &"gold" else "+%s  %s" % [str(amount) if amount > 1 else "", Progress.item_name(id)]
	var tx := _label(txt, 19, Color(1.0, 0.84, 0.4) if id == &"gold" else P.MOONLIGHT)
	l.add_child(tx)
	var ict := UISkin.icon(&"gold_coin" if id == &"gold" else Progress.item_icon_id(id), 1)
	if ict:
		var ic := TextureRect.new()
		ic.texture = ict
		ic.custom_minimum_size = Vector2(30, 30)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		l.add_child(ic)
	_toasts.add_child(l)
	l.modulate.a = 0.0
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.2)
	tw.tween_interval(3.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)


func _on_boss_started(_boss: Node, title: String) -> void:
	_boss_name.text = title
	_boss_box.visible = true
	_boss_box.modulate.a = 0.0
	_boss_bar.value = _boss_bar.max_value
	create_tween().tween_property(_boss_box, "modulate:a", 1.0, 0.8)
	show_banner(title.split(" — ")[0], P.MOONLIGHT)


## Крупная надпись по центру (имя босса, смена фазы).
func show_banner(text: String, color := Color(0.6, 0.8, 1.0)) -> void:
	_banner.text = text
	_banner.add_theme_color_override(&"font_color", color)
	var tw := create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.5)
	tw.tween_interval(1.4)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.9)


# ================================================================ окно чтения

func show_reading(title: String, text: String) -> void:
	_reading_title.text = title
	_reading_text.text = text
	_reading.visible = true
	_reading.modulate.a = 0.0
	create_tween().tween_property(_reading, "modulate:a", 1.0, 0.2)
	var prev := GameState.current
	GameState.change_state(GameState.State.INVENTORY)
	_reading_open = true
	while _reading_open:
		await get_tree().process_frame
	_reading.visible = false
	if GameState.is_state(GameState.State.INVENTORY):
		GameState.change_state(prev if prev != GameState.State.INVENTORY else GameState.State.GAMEPLAY)


func is_reading() -> bool:
	return _reading_open


func _unhandled_input(event: InputEvent) -> void:
	if _reading_open and _reading.modulate.a > 0.6 and (event.is_action_pressed(&"interact") or event.is_action_pressed(&"dialogue_next") or event.is_action_pressed(&"pause")):
		_reading_open = false
		get_viewport().set_input_as_handled()


# ================================================================ индикатор заклинания

## Иконка активного заклинания (крупно), второй слот — мелко; затемнение перезарядки, стоимость.
class SpellIndicator extends Control:
	const PP := preload("res://scripts/core/gothic_palette.gd")
	var player: PlayerController
	var _box: StyleBoxTexture

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box = UISkin.frame("slot", 1, 3)

	func _draw() -> void:
		var font := get_theme_default_font()
		var active := Progress.active_slot
		var small_i := 0
		for i in Progress.slots.size():
			var big := i == active
			var r := Rect2(Vector2.ZERO, Vector2(42, 42))
			if not big:
				r = Rect2(Vector2(48.0 + 28.0 * small_i, 18), Vector2(24, 24))
				small_i += 1
			draw_style_box(_box, r)
			var id: StringName = Progress.slots[i]
			var spell := Progress.get_spell(id) if id != &"" else null
			if spell:
				var t := UISkin.icon(spell.icon_id, 1)
				if t:
					draw_texture_rect(t, r.grow(-4), false, Color(1, 1, 1, 1.0 if big else 0.6))
				if player:
					var cd := player.magic.cooldown_ratio(id)
					if cd > 0.0:
						var h := (r.size.y - 8) * cd
						draw_rect(Rect2(r.position + Vector2(4, r.size.y - 4 - h), Vector2(r.size.x - 8, h)), Color(0, 0, 0, 0.6))
					if not player.stats.has_grimoire:
						draw_rect(r.grow(-4), Color(0.1, 0.05, 0.1, 0.6))
			draw_string(font, r.position + Vector2(3, 12), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(PP.PARCHMENT, 0.8))
		var aid := Progress.active_spell()
		var sp := Progress.get_spell(aid) if aid != &"" else null
		var txt := "F  %s · %d эфира" % [sp.display_name.split(" — ")[0], int(Progress.spell_cost(sp))] if sp else "F — заклинание не выбрано"
		draw_string(font, Vector2(108, 14), txt, HORIZONTAL_ALIGNMENT_LEFT, 200, 13, Color(PP.PARCHMENT, 0.85))

	func _process(_d: float) -> void:
		if player and player.magic.cooldown_left(Progress.active_spell()) > 0.0:
			queue_redraw()
