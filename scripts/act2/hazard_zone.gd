class_name HazardZone
extends Node2D
## Предупреждённая магическая зона (этап 07): печать SIGILLUM, столб синего пламени FLAMMA,
## место падения RUINA, гимн хоровой сестры, световой столб аколита, узор ULTIMA GRATIA.
## Сначала видны ТОЧНЫЕ границы будущего удара (контур + нарастающая заливка), затем короткая
## активная фаза — только она ранит. Позиция фиксируется при создании и больше не меняется.
## Узел стоит в точке пола (низ зоны — position.y).

@export var size := Vector2(48, 96)
@export var warn := 1.0
@export var active := 0.5
@export var damage := 14.0
## seal | pillar | blue | slam | hymn | sunbeam
@export var style: StringName = &"seal"
@export var knockback := Vector2(80, -160)

var color := Color(1.0, 0.85, 0.45)
var _t := 0.0
var _hb: Hitbox
var _fired := false


func _ready() -> void:
	add_to_group(&"hazard")
	z_index = 3
	match style:
		&"blue": color = Color(0.45, 0.7, 1.0)
		&"slam": color = Color(0.75, 0.8, 1.0)
		&"hymn": color = Color(0.95, 0.85, 1.0)
		&"sunbeam": color = Color(1.0, 0.95, 0.7)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	_hb = Hitbox.new()
	_hb.collision_layer = 0
	_hb.collision_mask = 1 << 4
	_hb.damage = damage
	_hb.knockback = knockback
	_hb.kind = &"wave"
	add_child(_hb)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(size.x - 4.0, size.y)
	cs.shape = r
	cs.position = Vector2(0, -size.y * 0.5)
	_hb.add_child(cs)
	if style in [&"seal", &"blue", &"slam", &"sunbeam", &"hymn"]:
		AudioManager.play_sfx(&"pillar_warn", 0.08, -8.0)


func _process(delta: float) -> void:
	_t += delta
	if not _fired and _t >= warn:
		_fired = true
		_hb.activate(active)
		AudioManager.play_sfx(&"pillar_burst" if style != &"hymn" else &"choir_hit", 0.08, -4.0)
		if style == &"slam":
			CombatFX.shake(0.4)
			CombatFX.dust(global_position, 1.2)
		elif not Settings.get_value(&"reduce_flashes", false):
			CombatFX.shake(0.12)
	if _t >= warn + active + 0.35:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var dim := 0.6 if Settings.get_value(&"reduce_flashes", false) else 1.0
	if _t < warn:
		var k := _t / warn
		# точные границы: контур по всей высоте + знак на полу
		var a := 0.25 + 0.5 * k
		draw_rect(Rect2(-w * 0.5, -h, w, h), Color(color.r, color.g, color.b, 0.08 + 0.18 * k), true)
		draw_rect(Rect2(-w * 0.5, -h, w, h), Color(color.r, color.g, color.b, a), false, 1.0)
		var rr := w * 0.45
		draw_arc(Vector2(0, -2), rr, 0, TAU, 24, Color(color.r, color.g, color.b, a), 1.0)
		draw_arc(Vector2(0, -2), rr * (1.0 - k * 0.6), 0, TAU, 24, Color(color.r, color.g, color.b, a * 0.7), 1.0)
		for i in 6:
			var ang := TAU * i / 6.0 + _t * 1.5
			draw_line(Vector2(0, -2), Vector2(cos(ang), sin(ang) * 0.3) * rr - Vector2(0, 2), Color(color.r, color.g, color.b, a * 0.5), 1.0)
	elif _t < warn + active:
		var u := (_t - warn) / active
		var pulse := (1.0 - u * 0.5) * dim
		draw_rect(Rect2(-w * 0.5, -h, w, h), Color(color.r, color.g, color.b, 0.55 * pulse), true)
		draw_rect(Rect2(-w * 0.2, -h, w * 0.4, h), Color(1, 1, 1, 0.6 * pulse), true)
	else:
		var f := 1.0 - (_t - warn - active) / 0.35
		draw_rect(Rect2(-w * 0.5, -h, w, h), Color(color.r, color.g, color.b, 0.3 * f * dim), true)
