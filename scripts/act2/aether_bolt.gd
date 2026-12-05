class_name AetherBolt
extends Projectile
## Магический снаряд второго акта (этап 07), нарисованный кодом: сфера хора, копьё света LANCEA,
## осколок нимба, элемент CORONA. Отражаемые снаряды обведены золотой каймой (общее правило игры).
##   var b := AetherBolt.make(&"spear", Color(1, 0.9, 0.6), true)
##   b.direction = dir; b.speed = 200; b.damage = 14; parent.add_child(b)

var style: StringName = &"orb"
var color := Color(1.0, 0.92, 0.7)
var radius := 4.0
## Задержка перед стартом (снаряд висит и мерцает), с.
var hold := 0.0
var _t := 0.0
var _trail: Array[Vector2] = []


static func make(style_: StringName, col: Color, can_deflect: bool, r := 4.0) -> AetherBolt:
	var b := AetherBolt.new()
	b.style = style_
	b.color = col
	b.deflectable = can_deflect
	b.radius = r
	return b


func _init() -> void:
	collision_layer = 0
	collision_mask = 1 | (1 << 4)   # стены и герой
	kind = &"bolt"
	lifetime = 4.0
	knockback = Vector2(90, -40)
	var s := AnimatedSprite2D.new()
	s.name = "Sprite"
	s.sprite_frames = SpriteFrames.new()
	s.sprite_frames.add_animation(&"fly")
	add_child(s)
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var c := CircleShape2D.new()
	c.radius = 4.0
	cs.shape = c
	add_child(cs)


func _ready() -> void:
	(get_node(^"CollisionShape2D") as CollisionShape2D).shape.set(&"radius", radius if style != &"spear" else 3.0)
	z_index = 4
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	var l := PointLight2D.new()
	l.texture = LumenBeam._dot()
	l.color = color
	l.energy = 0.7
	l.texture_scale = 0.35
	add_child(l)
	add_to_group(&"hazard")
	super._ready()


func _physics_process(delta: float) -> void:
	_t += delta
	if hold > 0.0:
		hold -= delta
		rotation = direction.angle()
		queue_redraw()
		return
	_trail.push_front(global_position)
	if _trail.size() > 6:
		_trail.pop_back()
	super._physics_process(delta)
	queue_redraw()


func _draw() -> void:
	var flick := 0.85 + 0.15 * sin(_t * 30.0)
	if hold > 0.0:
		flick *= 0.6 + 0.4 * sin(_t * 18.0)
	for i in _trail.size():
		var p := to_local(_trail[i])
		var a := 0.35 * (1.0 - float(i) / _trail.size())
		draw_circle(p, radius * (1.0 - float(i) / 8.0), Color(color.r, color.g, color.b, a))
	if deflectable and not deflected:
		draw_arc(Vector2.ZERO, radius + 3.0, 0, TAU, 16, Color(1.0, 0.78, 0.3, 0.9), 1.5)
	match style:
		&"spear":
			var pts := PackedVector2Array([Vector2(10, 0), Vector2(-2, -3), Vector2(-14, 0), Vector2(-2, 3)])
			draw_colored_polygon(pts, Color(color.r, color.g, color.b, 0.55 * flick))
			draw_line(Vector2(-12, 0), Vector2(9, 0), Color(1, 1, 0.95, flick), 1.5)
		&"shard":
			var pts2 := PackedVector2Array([Vector2(6, 0), Vector2(0, -3), Vector2(-5, 0), Vector2(0, 3)])
			draw_colored_polygon(pts2, Color(color.r, color.g, color.b, 0.9 * flick))
		_:
			draw_circle(Vector2.ZERO, radius + 2.0, Color(color.r, color.g, color.b, 0.35 * flick))
			draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, 0.85 * flick))
			draw_circle(Vector2.ZERO, radius * 0.45, Color(1, 1, 1, flick))
