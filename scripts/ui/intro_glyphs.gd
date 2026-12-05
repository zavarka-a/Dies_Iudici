extends Node2D
## Буквы древнего шифра для вступления: всплывают из темноты, кружат и стягиваются в круг.

const AB := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
var _letters: Array = []
var _t := 0.0


func _ready() -> void:
	for i in 26:
		_letters.append({"ch": AB[i], "a": TAU * i / 26.0, "r0": randf_range(120.0, 200.0), "d": randf() * 2.0})


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var k := clampf((_t - 1.0) / 6.0, 0.0, 1.0)
	for l in _letters:
		var a: float = l.a + _t * 0.25
		var r := lerpf(l.r0, 70.0, smoothstep(0.0, 1.0, k))
		var alpha := clampf((_t - float(l.d)) / 1.5, 0.0, 1.0)
		var p := Vector2(cos(a), sin(a)) * r
		var glow := 0.6 + 0.4 * sin(_t * 3.0 + float(l.d) * 5.0)
		draw_string(font, p + Vector2(-4, 4), l.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.8 * glow + 0.2, 0.45, alpha * 0.9))
