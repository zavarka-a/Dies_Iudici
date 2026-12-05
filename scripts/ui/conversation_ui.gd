class_name ConversationUI
extends CanvasLayer
## Разговор с NPC (этап 06): минималистичная полоса внизу экрана — имя говорящего, реплика,
## варианты ответа. Без портретов и большого окна. Данные — data/dialogue/<id>.json
## (формат описан в scripts/npc/world_state.gd и docs/NPC_DIALOGUE.md).
##
## Управление: E / Enter / Пробел / ЛКМ — дальше (первое нажатие дописывает строку),
## W/S или ↑/↓ и 1–4 — выбор, Esc — закончить разговор в любой момент.
##   await ui.run(data, npc)   # вернёт управление, когда разговор закончится

signal closed
signal shop_requested(shop_id: String)

const P := preload("res://scripts/core/gothic_palette.gd")
const GOLD := Color(0.86, 0.69, 0.42)
const HERO_COL := Color(0.80, 0.84, 0.88)
const TEXT_COL := Color(0.93, 0.88, 0.78)

var _root: Control
var _panel: PanelContainer
var _name: Label
var _text: Label
var _more: Label
var _choices: VBoxContainer
var _buttons: Array[Button] = []
var _sel := 0
var _visible_chars := 0.0
var _typing := false
var _advance := false
var _picked := -1
var _quit := false
var _armed_at := 0
var _shop := false


func _ready() -> void:
	layer = 16
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	# тонкая тёмная полоса снизу, без рамки-окна
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.035, 0.05, 0.82)
	sb.border_color = Color(0.55, 0.42, 0.25, 0.55)
	sb.border_width_top = 2
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 14
	sb.content_margin_bottom = 16
	_panel.add_theme_stylebox_override(&"panel", sb)
	_panel.anchor_left = 0.12
	_panel.anchor_right = 0.88
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_top = -190
	_panel.offset_bottom = -28
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 8)
	_panel.add_child(v)
	_name = Label.new()
	_name.add_theme_color_override(&"font_color", GOLD)
	v.add_child(_name)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(0, 64)
	v.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override(&"separation", 2)
	v.add_child(_choices)
	_more = Label.new()
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more.add_theme_color_override(&"font_color", Color(GOLD, 0.7))
	v.add_child(_more)
	_apply_sizes()


func _apply_sizes() -> void:
	var k: float = Settings.get_value(&"dialogue_text_scale", 1.0)
	_name.add_theme_font_size_override(&"font_size", int(roundf(16 * k)))
	_text.add_theme_font_size_override(&"font_size", int(roundf(24 * k)))
	_more.add_theme_font_size_override(&"font_size", 16)


## Провести разговор. data — словарь из JSON NPC.
func run(data: Dictionary, npc: Node) -> void:
	_apply_sizes()
	visible = true
	_quit = false
	_shop = false
	_armed_at = Time.get_ticks_msec() + 180
	var nodes: Dictionary = data.get("nodes", {})
	var node_id := _greeting(data)
	var asked := {}
	while not _quit:
		if node_id != "" and node_id != "topics" and node_id != "end":
			var node: Dictionary = nodes.get(node_id, {})
			WorldState.apply(node.get("do", []))
			for l in node.get("lines", []):
				var who := ""
				var text := ""
				if l is Array:
					who = String(l[0])
					text = String(l[1])
				elif l is Dictionary:
					if not WorldState.check(l.get("if")):
						continue
					who = String(l.get("who", ""))
					text = String(l.get("text", ""))
				await _line(who, text)
				if _quit:
					break
			if _quit:
				break
			var choices: Array = node.get("choices", []).filter(func(c: Dictionary) -> bool: return WorldState.check(c.get("if")))
			if not choices.is_empty():
				var labels: Array = choices.map(func(c: Dictionary) -> String: return String(c.text))
				var i := await _choose(labels)
				if i < 0:
					break
				if WorldState.apply(choices[i].get("do", [])):
					_shop = true
					break
				node_id = String(choices[i].get("node", "topics"))
				continue
			var then := String(node.get("then", "topics"))
			if then == "end":
				break
			asked[node_id] = true
		if node_id == "end":
			break
		# необязательные ветки
		var topics: Array = data.get("topics", []).filter(func(t: Dictionary) -> bool:
			return WorldState.check(t.get("if")) and not asked.has(String(t.get("node", "_"))))
		if topics.is_empty():
			break
		var labels2: Array = topics.map(func(t: Dictionary) -> String: return String(t.text))
		labels2.append("Уйти")
		_name.text = String(data.get("name", ""))
		_text.text = ""
		var j := await _choose(labels2)
		if j < 0 or j >= topics.size():
			break
		if WorldState.apply(topics[j].get("do", [])):
			_shop = true
			break
		node_id = String(topics[j].get("node", "end"))
	visible = false
	_clear_choices()
	closed.emit()
	if _shop:
		shop_requested.emit(String(data.get("shop", data.get("id", ""))))


func _greeting(data: Dictionary) -> String:
	for g in data.get("greetings", []):
		if WorldState.check(g.get("if")):
			return String(g.node)
	return "end"


func _line(who: String, text: String) -> void:
	_clear_choices()
	_name.visible = who != "" and who != "Герой"
	_name.text = who
	_text.text = ("— " + text) if who != "" else text
	var col := TEXT_COL if who != "Герой" else HERO_COL
	if who == "":
		col = Color(0.62, 0.62, 0.66)   # ремарка: «Эдгар достаёт мешочек.»
	_text.add_theme_color_override(&"font_color", col)
	_more.text = ""
	var speed: float = Settings.get_value(&"text_speed", 45.0)
	_visible_chars = 0.0
	_typing = speed > 0.0
	_text.visible_characters = 0 if _typing else -1
	_advance = false
	while _typing and not _quit:
		await get_tree().process_frame
		_visible_chars += speed * get_process_delta_time()
		_text.visible_characters = int(_visible_chars)
		if _visible_chars >= _text.get_total_character_count():
			_typing = false
		if _advance:
			_typing = false
			_advance = false
	_text.visible_characters = -1
	if who != "" and who != "Герой":
		AudioManager.play_sfx(&"ui_page", 0.1, -16.0)
	_more.text = "▸ %s" % InputGlyphs.action_label(&"interact")
	_advance = false
	while not _advance and not _quit:
		await get_tree().process_frame


func _choose(labels: Array) -> int:
	_clear_choices()
	_more.text = "Esc — закончить разговор"
	for i in labels.size():
		var b := Button.new()
		b.text = "%d. %s" % [i + 1, labels[i]]
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override(&"font_size", int(roundf(20 * float(Settings.get_value(&"dialogue_text_scale", 1.0)))))
		b.add_theme_color_override(&"font_color", Color(0.75, 0.72, 0.66))
		b.add_theme_color_override(&"font_hover_color", GOLD)
		b.add_theme_color_override(&"font_focus_color", GOLD)
		b.focus_mode = Control.FOCUS_NONE
		var idx := i
		b.pressed.connect(func() -> void: _picked = idx)
		b.mouse_entered.connect(func() -> void: _select(idx))
		_choices.add_child(b)
		_buttons.append(b)
	_sel = 0
	_select(0)
	_picked = -1
	while _picked < 0 and not _quit:
		await get_tree().process_frame
	var r := -1 if _quit else _picked
	_clear_choices()
	return r


func _select(i: int) -> void:
	_sel = clampi(i, 0, _buttons.size() - 1)
	for k in _buttons.size():
		_buttons[k].add_theme_color_override(&"font_color", GOLD if k == _sel else Color(0.75, 0.72, 0.66))
		_buttons[k].text = ("▸ " if k == _sel else "   ") + _buttons[k].text.trim_prefix("▸ ").trim_prefix("   ")


func _clear_choices() -> void:
	for b in _buttons:
		b.queue_free()
	_buttons.clear()


func is_open() -> bool:
	return visible


func _input(event: InputEvent) -> void:
	if not visible or Time.get_ticks_msec() < _armed_at:
		return
	if not event.is_pressed() or event.is_echo():
		return
	var handled := true
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		_quit = true
	elif not _buttons.is_empty():
		if event.is_action_pressed(&"move_up") or event.is_action_pressed(&"ui_up"):
			_select(_sel - 1)
		elif event.is_action_pressed(&"move_down") or event.is_action_pressed(&"ui_down"):
			_select(_sel + 1)
		elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"jump"):
			_picked = _sel
		elif event is InputEventKey and (event as InputEventKey).keycode >= KEY_1 and (event as InputEventKey).keycode <= KEY_9:
			var n := int((event as InputEventKey).keycode - KEY_1)
			if n < _buttons.size():
				_picked = n
		else:
			handled = event is InputEventKey
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"jump") \
			or event.is_action_pressed(&"dialogue_next") or (event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		_advance = true
	else:
		handled = event is InputEventKey
	if handled:
		get_viewport().set_input_as_handled()
