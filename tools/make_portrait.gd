extends SceneTree
## Портрет героя для диалогов из эталонного рисунка команды (ref04, правая половина — голова).
##   godot --headless --path . --script res://tools/make_portrait.gd
## Кадрирование + мягкое растворение краёв (рисунок остаётся на своей бумаге). Без пиксельной обработки.

const SRC := "res://assets/references/characters/ref04_main_character.webp"
const DST := "res://assets/portraits/protagonist/hero_neutral.png"


func _initialize() -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(SRC))
	if img == null:
		push_error("no source")
		quit(1)
		return
	print("source ", img.get_size())
	var w := img.get_width()
	var h := img.get_height()
	var region := Rect2i(int(w * 0.5), 0, int(w * 0.5), h)
	var out := img.get_region(region)
	out.convert(Image.FORMAT_RGBA8)
	var ow := out.get_width()
	var oh := out.get_height()
	for y in oh:
		for x in ow:
			var c := out.get_pixel(x, y)
			var a := 1.0
			# мягкое растворение к краям кадра
			var ex := minf(x - ow * 0.06, ow - 1 - x) / (ow * 0.14)
			var ey := minf((oh - 1 - y) / (oh * 0.2), y / (oh * 0.08))
			a *= clampf(minf(ex, ey), 0.0, 1.0)
			c.a = a
			out.set_pixel(x, y, c)
	out.resize(ow / 2, oh / 2, Image.INTERPOLATE_LANCZOS)
	var err := out.save_png(ProjectSettings.globalize_path(DST))
	print("saved ", DST, " ", out.get_size(), " -> ", err)
	quit(0 if err == OK else 1)
