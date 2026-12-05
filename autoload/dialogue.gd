extends Node
## Реплики и разговоры (autoload "Dialogue", этапы 05–06). say() — короткие субтитры внизу экрана
## (речь Хранителя); converse() — разговор с NPC в ConversationUI (данные data/dialogue/*.json).
## Внутренних монологов героя с этапа 06 нет.
## реплики — короткие субтитры внизу экрана, появляются и исчезают плавно, игру не останавливают
## (GameState не меняется). Enter — пропустить реплику.
##   Dialogue.say_hero(["Холодно…", "Надо идти."])        # не блокирует управление
##   await Dialogue.say_hero([...])                        # дождаться, пока строки отзвучат

signal finished
signal line_shown(speaker: String, text: String)

const HERO := "Герой"
const UI_FONT := "res://assets/fonts/DiesIudiciPixel-Regular.ttf"
## Время на строку: база + за символ, с.
const BASE_TIME := 1.6
const PER_CHAR := 0.045

var active := false
## Совместимость с этапом 03 (окно диалога больше не используется).
var box: Node = null

var _layer: CanvasLayer
var _label: Label
var _name: Label
var _conv: ConversationUI
var _queue: Array = []
var _left := 0.0
var _skip := false
var _tw: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 15
	add_child(_layer)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.anchor_left = 0.5
	_label.anchor_right = 0.5
	_label.anchor_top = 1.0
	_label.anchor_bottom = 1.0
	_label.offset_left = -460
	_label.offset_right = 460
	_label.offset_top = -150
	_label.offset_bottom = -64
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(UI_FONT):
		_label.add_theme_font_override(&"font", load(UI_FONT))
	_label.add_theme_font_size_override(&"font_size", 24)
	_label.add_theme_color_override(&"font_color", Color(0.93, 0.88, 0.78))
	_label.add_theme_color_override(&"font_outline_color", Color(0.02, 0.02, 0.03, 0.95))
	_label.add_theme_constant_override(&"outline_size", 8)
	_label.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.6))
	_label.add_theme_constant_override(&"shadow_offset_y", 2)
	_label.modulate.a = 0.0
	_layer.add_child(_label)
	_name = Label.new()
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.anchor_left = 0.5
	_name.anchor_right = 0.5
	_name.anchor_top = 1.0
	_name.anchor_bottom = 1.0
	_name.offset_left = -300
	_name.offset_right = 300
	_name.offset_top = -178
	_name.offset_bottom = -152
	_name.add_theme_font_size_override(&"font_size", 16)
	_name.add_theme_color_override(&"font_color", Color(0.86, 0.69, 0.42))
	_name.add_theme_color_override(&"font_outline_color", Color(0.02, 0.02, 0.03, 0.95))
	_name.add_theme_constant_override(&"outline_size", 6)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_name)
	_conv = ConversationUI.new()
	add_child(_conv)


## Реплики: [["Герой", "текст"], ...]. Не меняет GameState; await — до конца показа.
func say(lines: Array) -> void:
	if lines.is_empty():
		return
	_queue.append_array(lines)
	if active:
		while active:
			await finished
		return
	active = true
	while not _queue.is_empty():
		var l: Array = _queue.pop_front()
		await _show(String(l[0]), String(l[1]))
	active = false
	finished.emit()


## Этап 06: внутренние монологи героя убраны из игры. Функция оставлена пустой,
## чтобы старые вызовы (если где-то остались) ничего не показывали.
func say_hero(_texts: Array) -> void:
	pass


func is_showing() -> bool:
	return active


## Скрыть всё сразу (смена сцены, главное меню).
func clear() -> void:
	_queue.clear()
	_skip = true


func _show(speaker: String, text: String) -> void:
	_label.text = text if speaker == HERO or speaker == "" else "— " + text
	_name.text = "" if speaker == HERO else speaker
	_label.add_theme_color_override(&"font_color", Color(0.93, 0.88, 0.78))
	line_shown.emit(speaker, text)
	_fade(1.0, 0.35)
	create_tween().tween_property(_name, "modulate:a", 1.0, 0.35)
	_left = BASE_TIME + PER_CHAR * text.length()
	_skip = false
	while _left > 0.0 and not _skip:
		await get_tree().process_frame
		if not get_tree().paused:
			_left -= get_process_delta_time()
	_fade(0.0, 0.3)
	create_tween().tween_property(_name, "modulate:a", 0.0, 0.3)
	await get_tree().create_timer(0.32, true).timeout


func _fade(to: float, t: float) -> void:
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(_label, "modulate:a", to, t)


func _process(_delta: float) -> void:
	_layer.visible = not get_tree().paused
	if active and (GameState.is_action_just_pressed(&"monologue_skip")):
		_skip = true


# ---------------------------------------------------------------- разговоры с NPC (этап 06)

signal conversation_ended(npc_id: String)

var _data_cache: Dictionary = {}


static func load_data(npc_id: String) -> Dictionary:
	var path := "res://data/dialogue/%s.json" % npc_id
	if not ResourceLoader.exists(path):
		return {}
	var j: Variant = load(path)
	return j.data if j is JSON and j.data is Dictionary else {}


func in_conversation() -> bool:
	return _conv != null and _conv.is_open()


## Разговор с NPC: игра стоит в состоянии DIALOGUE, герой не двигается. Возвращает id лавки,
## если игрок выбрал «Торговать» (её открывает вызывающий), иначе "".
func converse(npc_id: String, npc: Node = null) -> String:
	if in_conversation():
		return ""
	if not _data_cache.has(npc_id):
		_data_cache[npc_id] = load_data(npc_id)
	var data: Dictionary = _data_cache[npc_id]
	if data.is_empty():
		push_warning("Нет диалога для %s" % npc_id)
		return ""
	var shop := [""]
	var cb := func(id: String) -> void: shop[0] = id
	_conv.shop_requested.connect(cb, CONNECT_ONE_SHOT)
	GameState.change_state(GameState.State.DIALOGUE)
	await _conv.run(data, npc)
	if _conv.shop_requested.is_connected(cb):
		_conv.shop_requested.disconnect(cb)
	if GameState.is_state(GameState.State.DIALOGUE):
		GameState.change_state(GameState.State.GAMEPLAY)
	conversation_ended.emit(npc_id)
	return shop[0]
