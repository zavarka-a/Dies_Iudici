extends CanvasLayer
## Кинорежим (этап 04): чёрные полосы сверху и снизу, крупный титул, вспышка экрана, пропуск сцены.
## Живёт в main (слой 15: над HUD, под окном диалога). Используется вступлением CUSTOS.
##   await main.cinematic.bars(true)
##   await main.cinematic.title_card("CUSTOS", "Хранитель забытого прохода")
## skipped — игрок нажал Ctrl (dialogue_skip) во время сцены.

signal skip_requested

const P := preload("res://scripts/core/gothic_palette.gd")
const BAR_H := 92.0

var skipped := false
var active := false
var _top: ColorRect
var _bottom: ColorRect
var _flash: ColorRect
var _title_box: VBoxContainer
var _title: Label
var _subtitle: Label
var _divider: TextureRect
var _skip_hint: Label


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_flash = _rect(Color(0.85, 1.0, 0.97, 0.0))
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_top = _rect(Color(0.01, 0.01, 0.015))
	_top.position = Vector2(0, -BAR_H)
	_top.size = Vector2(1280, BAR_H)
	_bottom = _rect(Color(0.01, 0.01, 0.015))
	_bottom.position = Vector2(0, 720)
	_bottom.size = Vector2(1280, BAR_H)

	_title_box = VBoxContainer.new()
	_title_box.position = Vector2(140, 250)
	_title_box.size = Vector2(1000, 220)
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.add_theme_constant_override(&"separation", 6)
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_box.modulate.a = 0.0
	add_child(_title_box)
	_title = _label(86, Color(0.82, 1.0, 0.95))
	_title.add_theme_constant_override(&"outline_size", 14)
	_title.add_theme_color_override(&"font_outline_color", Color(0.02, 0.06, 0.07))
	_title_box.add_child(_title)
	_divider = TextureRect.new()
	_divider.texture = load("res://assets/adapted/ui/frames/divider.png")
	_divider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_divider.stretch_mode = TextureRect.STRETCH_SCALE
	_divider.custom_minimum_size = Vector2(0, 14)
	_divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_divider.custom_minimum_size.x = 520
	_title_box.add_child(_divider)
	_subtitle = _label(30, P.CANDLELIGHT)
	_subtitle.add_theme_constant_override(&"outline_size", 8)
	_subtitle.add_theme_color_override(&"font_outline_color", Color(0.03, 0.02, 0.02))
	_title_box.add_child(_subtitle)

	_skip_hint = _label(15, Color(P.PARCHMENT, 0.55))
	_skip_hint.text = "Ctrl — пропустить"
	_skip_hint.position = Vector2(1100, 720 - 34)
	_skip_hint.size = Vector2(160, 20)
	_skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_hint.modulate.a = 0.0
	add_child(_skip_hint)


func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _label(sz: int, c: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Начать / закончить кинорежим (полосы выезжают за 0.6 с).
func bars(on: bool, time := 0.6) -> void:
	active = on
	if on:
		skipped = false
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_top, "position:y", 0.0 if on else -BAR_H, time)
	tw.tween_property(_bottom, "position:y", 720.0 - BAR_H if on else 720.0, time)
	tw.tween_property(_skip_hint, "modulate:a", 1.0 if on else 0.0, time)
	await tw.finished


## Крупный титул по центру: появляется, держится hold секунд, гаснет.
func title_card(title: String, subtitle: String, hold := 1.8) -> void:
	_title.text = title
	_subtitle.text = subtitle
	_title_box.scale = Vector2(1.08, 1.08)
	_title_box.pivot_offset = _title_box.size * 0.5
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_title_box, "modulate:a", 1.0, 0.5)
	tw.tween_property(_title_box, "scale", Vector2.ONE, 0.9)
	await tw.finished
	await wait(hold)
	var tw2 := create_tween()
	tw2.tween_property(_title_box, "modulate:a", 0.0, 0.6)
	await tw2.finished


## Вспышка всего экрана (пробуждение, удар).
func flash(strength := 0.8, time := 0.5) -> void:
	if Settings.get_value(&"reduce_flashes", false):
		strength *= 0.3
	_flash.color.a = strength
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, time)


## Пауза внутри сцены, прерываемая пропуском.
func wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds and not skipped:
		await get_tree().process_frame
		t += get_process_delta_time()


func _unhandled_input(event: InputEvent) -> void:
	if active and not skipped and event.is_action_pressed(&"dialogue_skip"):
		skipped = true
		skip_requested.emit()
		get_viewport().set_input_as_handled()


## Сбросить всё мгновенно (пропуск, поражение).
func clear() -> void:
	active = false
	_top.position.y = -BAR_H
	_bottom.position.y = 720.0
	_title_box.modulate.a = 0.0
	_skip_hint.modulate.a = 0.0
	_flash.color.a = 0.0
