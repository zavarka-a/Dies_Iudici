extends Control
## Титр конца первого уровня: «DIES MORTIS — Первый уровень завершён».
## Переход к следующему уровню предусмотрен (next_level), но пока не реализован.

const P := preload("res://scripts/core/gothic_palette.gd")
const UI_FONT := "res://assets/fonts/DiesIudiciPixel-Regular.ttf"
## Сцена следующего уровня (этап 04+). Пусто — показываем финальный титр демо.
@export_file("*.tscn") var next_level := ""

var _stats: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	if ResourceLoader.exists(UI_FONT):
		var th := Theme.new()
		th.default_font = load(UI_FONT)
		theme = th
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.02, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.offset_left = -500
	v.offset_right = 500
	v.offset_top = -200
	v.offset_bottom = 200
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override(&"separation", 14)
	add_child(v)
	var t := Label.new()
	t.text = "DIES MORTIS"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override(&"font_size", 84)
	t.add_theme_color_override(&"font_color", P.MOONLIGHT)
	v.add_child(t)
	var s := Label.new()
	s.text = "Первый уровень завершён"
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_font_size_override(&"font_size", 30)
	s.add_theme_color_override(&"font_color", P.CANDLELIGHT)
	v.add_child(s)
	_stats = Label.new()
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats.add_theme_font_size_override(&"font_size", 18)
	_stats.add_theme_color_override(&"font_color", Color(P.PARCHMENT, 0.7))
	v.add_child(_stats)
	var c := Label.new()
	c.text = "Продолжение следует.\nPixel art: Luis Zuno (@ansimuz), CC0  ·  Golem: Admurin — admurin.itch.io (Enemy Galore I), CC-BY 4.0, перекрашен\nUI: Kenney (kenney.nl), CC0  ·  Иконки: Henrique Lazarini (7Soul1), CC0"
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_theme_font_size_override(&"font_size", 15)
	c.add_theme_color_override(&"font_color", Color(P.PARCHMENT, 0.45))
	v.add_child(c)
	GameEvents.level_completed.connect(show_screen)


func show_screen() -> void:
	visible = true
	modulate.a = 0.0
	var secrets := int(Progress.has(&"sigillum_antiquum")) + int(Progress.is_learned(&"noctis"))
	_stats.text = "Время: %s     Поражений: %d     Тайны: %d / 2     Заклинаний изучено: %d / 2" % [Progress.elapsed_text(), Progress.deaths, secrets, Progress.learned.size()]
	create_tween().tween_property(self, "modulate:a", 1.0, 2.5)
