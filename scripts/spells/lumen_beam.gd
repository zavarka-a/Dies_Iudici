class_name LumenBeam
extends Node2D
## LUMEN — Свет откровения (этап 07). Направленный поток света от руки героя:
##   • раскрывает ложные изображения и скрытые надписи (IllusionReveal), зажигает световые символы
##     (SpellMechanism с element = &"light");
##   • наносит умеренный урон и сбивает устойчивость «светобоязненных» противников (аколиты);
##   • раскрывает ложную проекцию Люция во второй фазе.
## Луч упирается в стену (рэйкаст по слою World) и действует 0.7 с; цели задеваются один раз.

const LIGHT := Color(1.0, 0.93, 0.66)

var direction := Vector2.RIGHT
var damage := 18.0
var reach := 150.0
var duration := 0.7
var source: Node
var width := 14.0

var _len := 0.0
var _t := 0.0
var _touched: Array = []
var _glyphs: Array = []
var _light: PointLight2D


func _ready() -> void:
	z_index = 6
	top_level = true
	direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	_len = _clip_length()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	for i in 7:
		_glyphs.append([randf(), "LUMEN"[i % 5], randf_range(-0.5, 0.5)])
	_light = PointLight2D.new()
	_light.texture = _dot()
	_light.color = LIGHT
	_light.energy = 0.0
	_light.texture_scale = maxf(_len / 48.0, 1.0)
	_light.position = direction * _len * 0.5
	add_child(_light)
	create_tween().tween_property(_light, "energy", 1.1, 0.12)
	AudioManager.play_sfx(&"lumen", 0.06, -2.0)
	_sweep()


## Длина луча до первой стены.
func _clip_length() -> float:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + direction * reach, 1)
	var r := space.intersect_ray(q)
	return global_position.distance_to(r.position) if not r.is_empty() else reach


## Всё, что попало в прямоугольник луча: враги (слой 4), механизмы и иллюзии (слой 8).
func _sweep() -> void:
	var space := get_world_2d().direct_space_state
	var shape := RectangleShape2D.new()
	shape.size = Vector2(_len, width)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(direction.angle(), global_position + direction * _len * 0.5)
	q.collision_mask = (1 << 3) | (1 << 7)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	for r in space.intersect_shape(q, 32):
		var a: Object = r.collider
		if a in _touched or not is_instance_valid(a):
			continue
		_touched.append(a)
		if a.has_method(&"on_spell"):
			a.call(&"on_spell", &"light", self)
		elif a is Hurtbox:
			var hit := {"damage": damage, "kind": &"spell", "element": &"light", "source": source,
				"position": (a as Node2D).global_position, "knockback": Vector2(signf(direction.x) * 60.0, -30.0)}
			if (a as Hurtbox).receive(hit):
				CombatFX.spark((a as Node2D).global_position + Vector2(0, -10), LIGHT, 0.8)
	for n in get_tree().get_nodes_in_group(&"lumen_reveal"):
		if n is Node2D and _in_beam((n as Node2D).global_position) and n not in _touched:
			_touched.append(n)
			n.call(&"reveal_by_light")


func _in_beam(p: Vector2) -> bool:
	var rel := p - global_position
	var along := rel.dot(direction)
	return along > -8.0 and along < _len + 8.0 and absf(rel.cross(direction)) < width * 2.5


func _process(delta: float) -> void:
	_t += delta
	if _t > 0.12 and _t - delta <= 0.12:
		_sweep()   # второй проход: цели, вошедшие в луч сразу после вспышки
	if _t >= duration:
		set_process(false)
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.18)
		tw.parallel().tween_property(_light, "energy", 0.0, 0.18)
		tw.tween_callback(queue_free)
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / 0.1, 0.0, 1.0)
	var fade := 1.0 - clampf((_t - duration * 0.6) / (duration * 0.4), 0.0, 1.0)
	var n := direction.orthogonal()
	var end := direction * _len * k
	# три слоя потока: широкий мягкий, средний и белая сердцевина
	for layer in [[width * 0.9, 0.18], [width * 0.5, 0.35], [width * 0.18, 0.9]]:
		var w: float = layer[0] * (0.85 + 0.15 * sin(_t * 40.0))
		var pts := PackedVector2Array([n * w * 0.35, end + n * w, end - n * w, -n * w * 0.35])
		draw_colored_polygon(pts, Color(LIGHT.r, LIGHT.g, LIGHT.b, float(layer[1]) * fade))
	# буквы заклинания плывут вдоль потока
	var font := ThemeDB.fallback_font
	for g in _glyphs:
		var u := fmod(float(g[0]) + _t * 1.4, 1.0)
		var p: Vector2 = end * u + n * float(g[2]) * width
		draw_string(font, p + Vector2(-2, 3), String(g[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 1, 0.85, 0.8 * fade * sin(u * PI)))
	# вспышка на конце луча
	draw_circle(end, 3.0 + 2.0 * sin(_t * 30.0), Color(1, 1, 0.9, 0.7 * fade))


static var _tex: Texture2D
static func _dot() -> Texture2D:
	if _tex == null:
		var g := GradientTexture2D.new()
		g.width = 64
		g.height = 64
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		var gr := Gradient.new()
		gr.set_color(0, Color.WHITE)
		gr.set_color(1, Color(1, 1, 1, 0))
		g.gradient = gr
		_tex = g
	return _tex
