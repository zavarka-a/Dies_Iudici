extends Node2D
## След клинка: светящийся серп по дуге удара, гаснет за ~0.18 с. Рисуется кодом (свой эффект, не ассет).
## dir — 1/−1 (куда смотрит герой); arc — угол дуги; radius — размер; tint — цвет ядра.

var dir := 1.0
var radius := 26.0
var thickness := 9.0
var arc_from := -1.9
var arc_to := 0.9
var tint := Color(0.85, 1.0, 0.97)
var life := 0.18
var _t := 0.0


func _ready() -> void:
	z_index = 25
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / life
	var a1 := lerpf(arc_from, arc_to, minf(1.0, k * 2.2))  # дуга «прорастает» за первую половину жизни
	var a0 := lerpf(arc_from, arc_to, maxf(0.0, k * 1.6 - 0.6))
	if a1 - a0 < 0.05:
		return
	var steps := 14
	for layer in 2:
		var th := thickness * (1.0 if layer == 0 else 0.45)
		var col := Color(tint, (1.0 - k) * (0.55 if layer == 0 else 1.0))
		if layer == 1:
			col = Color(1, 1, 1, (1.0 - k) * 0.9)
		var pts := PackedVector2Array()
		for i in steps + 1:
			var a := lerpf(a0, a1, float(i) / steps)
			# толщина серпа: тоньше на концах
			var w := th * sin(PI * float(i) / steps)
			pts.append(Vector2(cos(a) * dir, sin(a)) * (radius + w * 0.5))
		for i in range(steps, -1, -1):
			var a := lerpf(a0, a1, float(i) / steps)
			var w := th * sin(PI * float(i) / steps)
			pts.append(Vector2(cos(a) * dir, sin(a)) * (radius - w * 0.5))
		draw_colored_polygon(pts, col)
