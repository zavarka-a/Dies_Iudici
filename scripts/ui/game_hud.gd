extends Control
## Минимальный технический HUD этапа 02: подсказка взаимодействия, уведомления
## и полоски Vita / Aether / Stamina. Полноценный HUD — на этапе UI.

const P := preload("res://scripts/core/gothic_palette.gd")

var _prompt: Label
var _notice: Label
var _bars := {}
var _notice_tw: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt = _label(20, P.PARCHMENT)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_top = -86
	_prompt.offset_bottom = -56
	_prompt.offset_left = -300
	_prompt.offset_right = 300
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice = _label(18, P.PARCHMENT)
	_notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_notice.offset_top = 24
	_notice.offset_bottom = 54
	_notice.offset_left = -420
	_notice.offset_right = 420
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.modulate.a = 0.0
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	box.offset_left = 20
	box.offset_top = -92
	box.offset_right = 240
	box.offset_bottom = -16
	add_child(box)
	for k in [["vita", P.CRIMSON_CLOTH], ["aether", P.AETHER], ["stamina", P.CANDLELIGHT]]:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(220, 14)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(P.ABYSS_BLACK, 0.85)
		bg.border_color = P.AGED_GOLD
		bg.set_border_width_all(1)
		var fg := StyleBoxFlat.new()
		fg.bg_color = k[1]
		bar.add_theme_stylebox_override(&"background", bg)
		bar.add_theme_stylebox_override(&"fill", fg)
		box.add_child(bar)
		_bars[k[0]] = bar
	box.visible = false
	_bars["box"] = box
	_prompt.text = ""
	GameEvents.notify.connect(show_notice)


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", P.ABYSS_BLACK)
	l.add_theme_constant_override(&"outline_size", 6)
	add_child(l)
	return l


func bind_player(player: PlayerController) -> void:
	_bars["box"].visible = true
	player.interaction_target_changed.connect(func(t: Interactable) -> void:
		_prompt.text = "[E]  %s" % t.get_interaction_text() if t else "")
	var s := player.stats
	s.health_changed.connect(func(c: float, m: float, _d: float) -> void: _set_bar("vita", c, m))
	s.aether_changed.connect(func(c: float, m: float) -> void: _set_bar("aether", c, m))
	s.stamina_changed.connect(func(c: float, m: float) -> void: _set_bar("stamina", c, m))
	_set_bar("vita", s.current_health, s.max_health)
	_set_bar("aether", s.current_aether, s.max_aether)
	_set_bar("stamina", s.current_stamina, s.max_stamina)


func _set_bar(key: String, value: float, maximum: float) -> void:
	var bar: ProgressBar = _bars[key]
	bar.max_value = maximum
	bar.value = value


func show_notice(text: String) -> void:
	_notice.text = text
	if _notice_tw:
		_notice_tw.kill()
	_notice_tw = create_tween()
	_notice_tw.tween_property(_notice, "modulate:a", 1.0, 0.15)
	_notice_tw.tween_interval(2.6)
	_notice_tw.tween_property(_notice, "modulate:a", 0.0, 0.6)
