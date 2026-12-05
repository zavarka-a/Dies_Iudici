extends Control
## Инвентарь (B) — этап 06: раскрытая книга, как на референсе. Игра на паузе (состояние INVENTORY).
##
## Левая страница «Снаряжение»: живой предпросмотр героя (те же слои, что и в мире, анимация покоя),
## вокруг — слоты: броня (комплект целиком — отдельных шлема и поножей нет), основное и запасное
## оружие, гримуар, амулет, кольцо. Ниже — уровень, полоса опыта, характеристики героя и очки
## характеристик. Отдельного ресурса «души» нет: опыт — единственная валюта роста.
##
## Правая страница «Инвентарь»: сетка 6×4 (24 ячейки, счётчик «занято/всего»; больше — листается),
## золото в мешочках, стопки со счётчиком, отметка «надето», подсветка при наведении.
## Под сеткой — карточка предмета: описание, характеристики, сравнение с надетым и действия.
## Клик по слоту слева выделяет его: в сетке остаются яркими только подходящие вещи.
## Снятие кольца или амулета сразу пересчитывает характеристики (CharacterStats слушает
## Progress.equipment_changed) — цифры на левой странице обновляются тут же.

const MOD_TEXT := {
	"max_health_pct": "Здоровье", "max_stamina_pct": "Выносливость", "max_aether_pct": "Эфир",
	"phys_damage_pct": "Физический урон", "magic_damage_pct": "Магический урон", "phys_defense": "Физическая защита",
	"aether_regen_pct": "Восстановление эфира", "stamina_regen_pct": "Восстановление выносливости",
	"attack_speed_pct": "Скорость атаки",
}
const COLS := 6
const ROWS := 4
const CELL := 60.0
const GAP := 6.0
const SLOT_W := 150.0
const SLOT_H := 70.0
const LEFT_SLOTS: Array[StringName] = [&"armor", &"weapon", &"weapon_off"]
const RIGHT_SLOTS: Array[StringName] = [&"grimoire", &"amulet", &"ring"]

var _open := false
var _book: Control
var _lp: Control
var _rp: Control
var _equip_box: Control
var _stats_box: VBoxContainer
var _grid: GridContainer
var _count: Label
var _gold: HBoxContainer
var _pager: HBoxContainer
var _card_scroll: ScrollContainer
var _card: VBoxContainer
var _preview: HeroPreview
var _sel: StringName = &""          # выбранный предмет (id)
var _sel_slot: StringName = &""     # выбранный слот снаряжения
var _hover: StringName = &""
var _page := 0


func _ready() -> void:
	add_to_group(&"inventory_ui")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build()
	for sig in [Progress.equipment_changed, Progress.attributes_changed]:
		sig.connect(func(_a: Variant = null) -> void:
			if _open:
				_refresh.call_deferred())
	Progress.inventory_changed.connect(func(_i: StringName, _c: int) -> void:
		if _open:
			_refresh.call_deferred())


# ================================================================ построение

func _build() -> void:
	_book = BookUI.make_spread(self)
	_lp = BookUI.page(_book, false)
	_rp = BookUI.page(_book, true)
	BookUI.title(BookUI.LEFT_PAGE, "Снаряжение", _book)
	BookUI.title(BookUI.RIGHT_PAGE, "Инвентарь", _book)
	_count = BookUI.ink("", 16, BookUI.INK_SOFT)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.position = Vector2(BookUI.RIGHT_PAGE.position.x, BookUI.TITLE_Y + 14)
	_count.size = Vector2(BookUI.RIGHT_PAGE.size.x, 24)
	_book.add_child(_count)
	# левая страница: слоты вокруг героя
	_equip_box = Control.new()
	_equip_box.size = Vector2(_lp.size.x, 4 + 3 * (SLOT_H + 8))
	_lp.add_child(_equip_box)
	var frame := Panel.new()
	frame.add_theme_stylebox_override(&"panel", BookUI.slot_box())
	frame.position = Vector2(SLOT_W + 12, 0)
	frame.size = Vector2(_lp.size.x - (SLOT_W + 12) * 2, _equip_box.size.y - 8)
	_equip_box.add_child(frame)
	_preview = HeroPreview.new()
	_preview.position = frame.position + Vector2(4, 4)
	_preview.size = frame.size - Vector2(8, 8)
	_equip_box.add_child(_preview)
	_stats_box = VBoxContainer.new()
	_stats_box.position = Vector2(0, _equip_box.size.y + 4)
	_stats_box.size = Vector2(_lp.size.x, _lp.size.y - _equip_box.size.y - 4)
	_stats_box.add_theme_constant_override(&"separation", 2)
	_lp.add_child(_stats_box)
	# правая страница: сетка, золото, карточка
	_grid = GridContainer.new()
	_grid.columns = COLS
	_grid.add_theme_constant_override(&"h_separation", int(GAP))
	_grid.add_theme_constant_override(&"v_separation", int(GAP))
	_grid.position = Vector2((_rp.size.x - (COLS * CELL + (COLS - 1) * GAP)) * 0.5, 0)
	_rp.add_child(_grid)
	var row_y := ROWS * CELL + (ROWS - 1) * GAP + 6
	_gold = HBoxContainer.new()
	_gold.position = Vector2(_grid.position.x, row_y)
	_gold.add_theme_constant_override(&"separation", 4)
	_rp.add_child(_gold)
	_pager = HBoxContainer.new()
	_pager.position = Vector2(_rp.size.x - 170, row_y - 4)
	_pager.size = Vector2(170, 30)
	_pager.alignment = BoxContainer.ALIGNMENT_END
	_rp.add_child(_pager)
	_card_scroll = ScrollContainer.new()
	_card_scroll.position = Vector2(0, row_y + 34)
	_card_scroll.size = Vector2(_rp.size.x, _rp.size.y - row_y - 34)
	_card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rp.add_child(_card_scroll)
	_card = VBoxContainer.new()
	_card.custom_minimum_size.x = _rp.size.x - 16
	_card.add_theme_constant_override(&"separation", 4)
	_card_scroll.add_child(_card)
	var hint := BookUI.ink("", 16, Color(BookUI.PARCH, 0.75))
	hint.name = "Hint"
	hint.position = Vector2(BookUI.SPREAD.x - 320, BookUI.SPREAD.y + 4)
	hint.size = Vector2(320, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_book.add_child(hint)


# ================================================================ открытие

func is_open() -> bool:
	return _open


func open() -> void:
	_open = true
	visible = true
	_sel = &""
	_sel_slot = &""
	_hover = &""
	_page = 0
	GameState.change_state(GameState.State.INVENTORY)
	BookUI.open_anim(_book)
	AudioManager.play_sfx(&"book_open", 0.08, -4.0)
	(_book.get_node(^"Hint") as Label).text = InputGlyphs.format("{inventory} / Esc — закрыть")
	_refresh()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	AudioManager.play_sfx(&"ui_page", 0.05, -8.0)
	if GameState.is_state(GameState.State.INVENTORY):
		GameState.change_state(GameState.State.GAMEPLAY)


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		if event.is_action_pressed(&"inventory") and GameState.is_state(GameState.State.GAMEPLAY):
			open()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"inventory") or event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _player() -> PlayerController:
	var main := get_tree().get_first_node_in_group(&"main")
	return main.get_player() as PlayerController if main else null


# ================================================================ содержимое

## Всё, что лежит в сумке: снаряжение (и надетое — с отметкой), расходники, материалы, ключевые
## предметы, зашифрованные страницы. Одна запись — одна ячейка; стопки — со счётчиком.
func entries() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in Progress.owned_equipment:
		if Progress.get_equipment(id):
			out.append(id)
	for kind in ["consumable", "material", "key"]:
		for id in Progress.items:
			var info: Dictionary = Progress.ITEMS.get(id, {})
			if info.get("kind", "") == kind and Progress.count(id) > 0:
				out.append(id)
	for pid in Progress.pages_found:
		out.append(pid)
	return out


func _refresh() -> void:
	if not _open:
		return
	_build_slots()
	_build_stats()
	_build_grid()
	_show_card(_hover if _hover != &"" else _sel)
	_preview.refresh()


func _build_slots() -> void:
	for c in _equip_box.get_children():
		if c is Button:
			c.queue_free()
	for i in 3:
		_equip_box.add_child(_slot_button(LEFT_SLOTS[i], Vector2(0, i * (SLOT_H + 8))))
		_equip_box.add_child(_slot_button(RIGHT_SLOTS[i], Vector2(_lp.size.x - SLOT_W, i * (SLOT_H + 8))))


func _slot_button(s: StringName, at: Vector2) -> Button:
	var e := Progress.equipped_item(s)
	var b := Button.new()
	b.position = at
	b.size = Vector2(SLOT_W, SLOT_H)
	var st := "selected" if s == _sel_slot else ""
	b.add_theme_stylebox_override(&"normal", BookUI.slot_box(st))
	b.add_theme_stylebox_override(&"hover", BookUI.slot_box("hover"))
	b.add_theme_stylebox_override(&"pressed", BookUI.slot_box("selected"))
	b.add_theme_stylebox_override(&"focus", BookUI.slot_box("hover"))
	b.tooltip_text = ""
	b.pressed.connect(func() -> void:
		_sel_slot = &"" if _sel_slot == s else s
		_sel = e.id if e and _sel_slot != &"" else &""
		AudioManager.play_sfx(&"ui_select", 0.05, -8.0)
		_refresh())
	b.mouse_entered.connect(func() -> void:
		if e:
			_hover_item(e.id))
	b.mouse_exited.connect(func() -> void: _hover_item(&""))
	var cap := BookUI.ink(Progress.SLOT_NAMES[s], 16, Color(BookUI.PARCH, 0.6))
	cap.position = Vector2(8, 4)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(cap)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = Vector2(6, 24)
	row.size = Vector2(SLOT_W - 12, SLOT_H - 28)
	row.add_theme_constant_override(&"separation", 4)
	b.add_child(row)
	var ic := _icon_rect(e.icon() if e else UISkin.icon(&"empty_slot", 2), Vector2(36, 36))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if e == null:
		ic.modulate.a = 0.35
	row.add_child(ic)
	var n := BookUI.ink(e.display_name if e else "пусто", 16, BookUI.GOLD if e else Color(BookUI.PARCH, 0.4), true)
	n.custom_minimum_size.x = SLOT_W - 12 - 40
	n.max_lines_visible = 2
	n.size_flags_vertical = Control.SIZE_FILL
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(n)
	return b


func _build_stats() -> void:
	for c in _stats_box.get_children():
		c.queue_free()
	# уровень и опыт
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 10)
	h.add_child(BookUI.ink("Уровень %d" % Progress.level, 24, BookUI.INK))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(230, 12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.max_value = maxi(Progress.xp_needed(), 1)
	bar.value = Progress.xp
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.32, 0.25, 0.17, 0.45)
	bg.border_color = BookUI.INK_SOFT
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.62, 0.42, 0.16)
	bar.add_theme_stylebox_override(&"background", bg)
	bar.add_theme_stylebox_override(&"fill", fill)
	h.add_child(bar)
	h.add_child(BookUI.ink("опыт %d / %d" % [Progress.xp, Progress.xp_needed()], 16, BookUI.INK_SOFT))
	_stats_box.add_child(h)
	# характеристики героя (после экипировки)
	var pl := _player()
	if pl:
		var s := pl.stats
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override(&"h_separation", 24)
		g.add_theme_constant_override(&"v_separation", 0)
		for line in [
			"Здоровье: %d" % s.max_health, "Эфир: %d" % s.max_aether,
			"Выносливость: %d" % s.max_stamina, "Защита: %d%%" % roundi(s.phys_defense * 100.0),
			"Физ. урон: ×%.2f" % s.phys_damage_mult, "Маг. урон: ×%.2f" % s.magic_damage_mult,
			"Скорость атаки: ×%.2f" % s.attack_speed_mult, "Прыжков в воздухе: %d" % (pl.movement.base_air_jumps + s.extra_air_jumps),
		]:
			var l := BookUI.ink(line, 16, BookUI.INK)
			l.custom_minimum_size.x = 240
			g.add_child(l)
		_stats_box.add_child(g)
	# очки характеристик
	var pts := BookUI.ink("Очки характеристик: %d" % Progress.attr_points, 16, BookUI.INK_RED if Progress.attr_points > 0 else BookUI.INK_SOFT)
	_stats_box.add_child(pts)
	var ag := GridContainer.new()
	ag.columns = 2
	ag.add_theme_constant_override(&"h_separation", 24)
	ag.add_theme_constant_override(&"v_separation", 0)
	for k in CharacterStats.ATTRIBUTE_INFO:
		var info: Array = CharacterStats.ATTRIBUTE_INFO[k]
		var row := HBoxContainer.new()
		row.custom_minimum_size.x = 240
		var l2 := BookUI.ink("%s: %d" % [info[0], Progress.attributes[k]], 16, BookUI.INK)
		l2.tooltip_text = String(info[1])
		l2.mouse_filter = Control.MOUSE_FILTER_PASS
		l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l2)
		if Progress.attr_points > 0:
			var key: StringName = k
			var plus := BookUI.button("+", func() -> void:
				if Progress.spend_attribute(key):
					AudioManager.play_sfx(&"level_up", 0.05, -10.0)
					_refresh(), 16, 30.0)
			plus.custom_minimum_size = Vector2(30, 24)
			row.add_child(plus)
		ag.add_child(row)
	_stats_box.add_child(ag)


func _build_grid() -> void:
	for c in _grid.get_children():
		c.queue_free()
	for c in _gold.get_children():
		c.queue_free()
	for c in _pager.get_children():
		c.queue_free()
	var all := entries()
	var per := COLS * ROWS
	var pages := maxi(1, int(ceil(all.size() / float(per))))
	_page = clampi(_page, 0, pages - 1)
	_count.text = "%d / %d" % [all.size(), per * pages]
	for i in per:
		var idx := _page * per + i
		_grid.add_child(_cell(all[idx] if idx < all.size() else &""))
	# золото в мешочках по 100
	var pouches := Progress.gold_pouches()
	for n in mini(pouches.size(), 6):
		var ic := _icon_rect(UISkin.icon(&"coin_pouch", 2), Vector2(24, 24))
		ic.tooltip_text = "%d монет" % pouches[n]
		ic.mouse_filter = Control.MOUSE_FILTER_PASS
		_gold.add_child(ic)
	_gold.add_child(BookUI.ink("Золото: %d" % Progress.gold, 16, BookUI.INK))
	if pages > 1:
		_pager.add_child(BookUI.button("<", func() -> void: _flip(-1), 16, 34.0))
		_pager.add_child(BookUI.ink(" %d/%d " % [_page + 1, pages], 16, BookUI.INK_SOFT))
		_pager.add_child(BookUI.button(">", func() -> void: _flip(1), 16, 34.0))


func _flip(d: int) -> void:
	_page += d
	AudioManager.play_sfx(&"page_turn", 0.08, -6.0)
	_refresh()


func _cell(id: StringName) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(CELL, CELL)
	var st := "selected" if id != &"" and id == _sel else ""
	b.add_theme_stylebox_override(&"normal", BookUI.slot_box(st))
	b.add_theme_stylebox_override(&"hover", BookUI.slot_box("hover"))
	b.add_theme_stylebox_override(&"pressed", BookUI.slot_box("selected"))
	b.add_theme_stylebox_override(&"focus", BookUI.slot_box("hover"))
	b.add_theme_stylebox_override(&"disabled", BookUI.slot_box())
	if id == &"":
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
		return b
	var e := Progress.get_equipment(id)
	var pg := Progress.get_page(id) if e == null else null
	var tex: Texture2D = e.icon() if e else (UISkin.icon(&"cipher_page", 2) if pg else UISkin.icon(Progress.item_icon_id(id), 2))
	var ic := _icon_rect(tex, Vector2(CELL - 16, CELL - 16))
	b.add_child(ic)
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:
		ic.set_offset(side, 8.0)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		ic.set_offset(side, -8.0)
	if e == null and pg == null and Progress.count(id) > 1:
		var n := BookUI.ink(str(Progress.count(id)), 16, BookUI.PARCH)
		n.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.02))
		n.add_theme_constant_override(&"outline_size", 4)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.position = Vector2(4, CELL - 24)
		n.size = Vector2(CELL - 10, 20)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(n)
	if e and _equipped_slot(id) != &"":
		# отметка «надето»: золотой уголок
		var mark := Polygon2D.new()
		mark.polygon = PackedVector2Array([Vector2(3, 3), Vector2(22, 3), Vector2(3, 22)])
		mark.color = Color(0.98, 0.78, 0.36)
		var edge := Line2D.new()
		edge.points = PackedVector2Array([Vector2(22, 3), Vector2(3, 22)])
		edge.width = 2.0
		edge.default_color = Color(0.2, 0.12, 0.06)
		mark.add_child(edge)
		b.add_child(mark)
	# выбран слот — подходящие вещи яркие, остальные приглушены
	if _sel_slot != &"" and not (e and _fits(e, _sel_slot)):
		b.modulate = Color(1, 1, 1, 0.35)
	b.pressed.connect(func() -> void:
		_sel = &"" if _sel == id else id
		AudioManager.play_sfx(&"ui_select", 0.05, -8.0)
		_refresh())
	b.mouse_entered.connect(func() -> void: _hover_item(id))
	b.mouse_exited.connect(func() -> void: _hover_item(&""))
	b.focus_entered.connect(func() -> void: _hover_item(id))
	return b


func _icon_rect(tex: Texture2D, sz: Vector2) -> TextureRect:
	var ic := TextureRect.new()
	ic.texture = tex
	ic.custom_minimum_size = sz
	ic.size = sz
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ic


func _hover_item(id: StringName) -> void:
	if _hover == id:
		return
	_hover = id
	_show_card(id if id != &"" else _sel)


func _fits(e: EquipmentData, slot: StringName) -> bool:
	return Progress.default_slot(e) == slot or (slot == &"weapon_off" and e is WeaponData)


func _equipped_slot(id: StringName) -> StringName:
	for s in Progress.EQUIP_SLOTS:
		if Progress.equipped.get(s, &"") == id:
			return s
	return &""


# ================================================================ карточка

func _show_card(id: StringName) -> void:
	for c in _card.get_children():
		c.queue_free()
	if id == &"":
		var t := "Выбери слот слева — подходящие вещи останутся яркими." if _sel_slot == &"" else \
			"%s: выбери подходящую вещь в сетке." % Progress.SLOT_NAMES[_sel_slot]
		_card.add_child(BookUI.ink(t, 16, BookUI.INK_SOFT, true))
		return
	var e := Progress.get_equipment(id)
	if e:
		_equipment_card(e)
	elif Progress.get_page(id):
		_page_card(Progress.get_page(id))
	else:
		_item_card(id)


func _head(tex: Texture2D, title: String, sub: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 8)
	h.add_child(_icon_rect(tex, Vector2(48, 48)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 0)
	var t := BookUI.ink(title, 24, BookUI.INK, true)
	t.custom_minimum_size.x = _card.custom_minimum_size.x - 60
	v.add_child(t)
	v.add_child(BookUI.ink(sub, 16, BookUI.INK_SOFT))
	h.add_child(v)
	_card.add_child(h)


func _text(s: String, color := BookUI.INK) -> void:
	if s.strip_edges() == "":
		return
	_card.add_child(BookUI.ink(InputGlyphs.format(s), 16, color, true))


func _equipment_card(e: EquipmentData) -> void:
	var type := (e as WeaponData).kind_name() if e is WeaponData else e.slot_name()
	_head(e.icon(), e.display_name, "%s · %s" % [type, e.rarity_name()])
	_text(e.description)
	_text(_stat_lines(e), BookUI.INK_SOFT)
	for b in e.bonus_lines:
		_text("+ " + b, Color(0.18, 0.36, 0.16))
	for m in e.malus_lines:
		_text("− " + m, BookUI.INK_RED)
	if e.required_level > 1:
		_text("Требуется уровень %d" % e.required_level, BookUI.INK_RED if Progress.level < e.required_level else BookUI.INK_SOFT)
	var where := _equipped_slot(e.id)
	var slot := _sel_slot if _sel_slot != &"" and _fits(e, _sel_slot) else Progress.default_slot(e)
	if where == &"":
		var cmp := _comparison(e, Progress.equipped_item(slot))
		if cmp != "":
			_text("Сравнение с надетым: " + cmp, BookUI.INK_SOFT)
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override(&"separation", 8)
	_card.add_child(acts)
	if where == &"":
		acts.add_child(BookUI.button("Экипировать", func() -> void: _equip(e.id, slot), 16, 150.0))
		if e is WeaponData and slot != &"weapon_off":
			acts.add_child(BookUI.button("Во 2-ю руку", func() -> void: _equip(e.id, &"weapon_off"), 16, 150.0))
	else:
		acts.add_child(BookUI.ink("Надето: " + Progress.SLOT_NAMES[where], 16, Color(0.18, 0.36, 0.16)))
		if where != &"weapon":
			acts.add_child(BookUI.button("Снять", func() -> void:
				Progress.unequip(where)
				AudioManager.play_sfx(&"equip", 0.05)
				if _preview:
					_preview.flash(), 16, 110.0))


func _equip(id: StringName, slot: StringName) -> void:
	var e := Progress.get_equipment(id)
	if e and Progress.level < e.required_level:
		GameEvents.message("Нужен уровень %d." % e.required_level)
		return
	if Progress.equip(id, slot):
		AudioManager.play_sfx(&"equip", 0.05)
		if _preview:
			_preview.flash()


func _stat_lines(e: EquipmentData) -> String:
	var out := []
	if e is WeaponData:
		var w := e as WeaponData
		out.append("Урон %d · выносливость %d за удар · скорость ×%.1f · связка из %d" % [w.base_damage, w.stamina_cost, w.attack_speed, w.moveset.size()])
	if e is GrimoireData:
		out.append("Слотов заклинаний: %d" % (e as GrimoireData).spell_slots)
	if e is AccessoryData and (e as AccessoryData).extra_air_jumps > 0:
		out.append("Дополнительный прыжок в воздухе: +%d" % (e as AccessoryData).extra_air_jumps)
	for k in e.modifiers:
		var v := float(e.modifiers[k])
		out.append("%s %s%d%%" % [MOD_TEXT.get(k, k), "+" if v >= 0 else "−", roundi(absf(v) * 100.0)])
	return "\n".join(out)


## Сравнение предмета с надетым в том же слоте: разница числовых показателей.
func _comparison(e: EquipmentData, cur: EquipmentData) -> String:
	if cur == null or cur == e:
		return "слот пуст — только плюсы." if cur == null else ""
	var out := []
	if e is WeaponData and cur is WeaponData:
		var a := e as WeaponData
		var b := cur as WeaponData
		out.append("урон %+d" % roundi(a.base_damage - b.base_damage))
		out.append("скорость %+.1f" % (a.attack_speed - b.attack_speed))
		out.append("выносливость %+d" % roundi(a.stamina_cost - b.stamina_cost))
	var keys := {}
	for k in e.modifiers:
		keys[k] = true
	for k in cur.modifiers:
		keys[k] = true
	for k in keys:
		var dv := float(e.modifiers.get(k, 0.0)) - float(cur.modifiers.get(k, 0.0))
		if absf(dv) > 0.001:
			out.append("%s %+d%%" % [MOD_TEXT.get(k, k), roundi(dv * 100.0)])
	return " · ".join(out)


func _page_card(pg: GrimoirePage) -> void:
	_head(UISkin.icon(&"cipher_page", 2), pg.label, "расшифрована" if Progress.is_page_solved(pg.id) else "зашифрованная страница")
	_text(pg.cipher_title, BookUI.INK_RED)
	_text(pg.hint, BookUI.INK_SOFT)
	_card.add_child(BookUI.button("Открыть в гримуаре", func() -> void:
		close()
		var g := get_tree().get_first_node_in_group(&"grimoire_ui")
		if g:
			g.open(pg.id), 16, 230.0))


func _item_card(id: StringName) -> void:
	var info: Dictionary = Progress.ITEMS.get(id, {})
	var kinds := {"consumable": "расходник", "material": "материал", "key": "ключевой предмет"}
	_head(UISkin.icon(Progress.item_icon_id(id), 2), String(info.get("name", String(id))),
		"%s · × %d" % [kinds.get(info.get("kind", ""), "предмет"), Progress.count(id)])
	_text(String(info.get("desc", "")))
	if info.get("kind", "") == "consumable":
		_card.add_child(BookUI.button("Использовать", func() -> void: _use(id), 16, 160.0))


func _use(id: StringName) -> void:
	var pl := _player()
	if pl == null:
		return
	match id:
		&"bandage":
			pl.combat.use_bandage()
		&"mephirite":
			if pl.stats.current_aether >= pl.stats.max_aether:
				GameEvents.message("Эфир и так полон.")
			elif Progress.remove_item(&"mephirite"):
				pl.stats.restore_aether(25.0)
				AudioManager.play_sfx(&"aether_restore", 0.05)
		&"herb_bundle":
			if pl.stats.current_health >= pl.stats.max_health:
				GameEvents.message("Здоровье и так полное.")
			elif Progress.remove_item(&"herb_bundle"):
				pl.stats.heal(20.0)
				AudioManager.play_sfx(&"bandage", 0.05)
		_:
			GameEvents.message("Этот предмет нельзя использовать.")
	_refresh()


# ================================================================ предпросмотр героя

## Живой предпросмотр: те же слои, что и в мире (плащ, тело, руны, оружие), анимация покоя.
## Меняется сразу при смене брони или оружия.
class HeroPreview extends Control:
	var _root: Node2D
	var _body: AnimatedSprite2D
	var _cloak: AnimatedSprite2D
	var _runes: AnimatedSprite2D
	var _weapon: Sprite2D

	func _ready() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root = Node2D.new()
		_root.scale = Vector2(3, 3)
		add_child(_root)
		_cloak = _layer()
		_body = _layer()
		_runes = _layer()
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_runes.material = m
		_weapon = Sprite2D.new()
		_weapon.centered = false
		_weapon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_root.add_child(_weapon)
		resized.connect(func() -> void: _root.position = Vector2(size.x * 0.5, size.y - 8))
		_root.position = Vector2(size.x * 0.5, size.y - 8)
		refresh()

	func _layer() -> AnimatedSprite2D:
		var s := AnimatedSprite2D.new()
		s.offset = Vector2(0, -44)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_root.add_child(s)
		return s

	func refresh() -> void:
		if _root == null:
			return
		var armor := Progress.equipped_item(&"armor") as ArmorData
		var set_id := String(armor.appearance) if armor else "traveler"
		_body.sprite_frames = load("res://resources/characters/hero_body_%s.tres" % set_id)
		_cloak.sprite_frames = load("res://resources/characters/hero_cloak_%s.tres" % set_id)
		_runes.sprite_frames = load("res://resources/characters/hero_runes.tres")
		_runes.visible = armor != null and armor.rune_layer
		_runes.modulate = Color(0.6, 0.8, 1.8, 0.6)
		for s in [_body, _cloak, _runes]:
			if not s.is_playing():
				s.play(&"idle")
		var w := Progress.equipped_item(&"weapon") as WeaponData
		_weapon.visible = w != null and ResourceLoader.exists(w.sprite_path)
		if _weapon.visible:
			var tex: Texture2D = load(w.sprite_path)
			_weapon.texture = tex
			_weapon.offset = Vector2(-w.grip.x, -tex.get_height() * 0.5 + w.grip.y)
			_weapon.position = Vector2(14, -17)
			var st: Dictionary = CharacterAppearanceController.STANCES[CharacterAppearanceController.stance_of(w)]
			_weapon.rotation = float(st["idle"])

	func flash() -> void:
		refresh()
		_root.modulate = Color(1.8, 1.6, 1.2)
		create_tween().tween_property(_root, "modulate", Color.WHITE, 0.4)
