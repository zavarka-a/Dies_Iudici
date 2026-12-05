class_name VesperWave
extends Node2D
## VESPER (§35): эфирная волна по нижней части арены. Сначала у ног Люция светится гребень
## (warn), затем волна высотой 20 px проходит от from_x до to_x за travel секунд.
## Перепрыгивается обычным прыжком — кольцо третьего неба не нужно.

var dir := 1.0
var warn := 0.95
var travel := 1.3
var damage := 16.0
var from_x := 0.0
var to_x := 0.0
var _t := 0.0
var _hb: Hitbox
const HEIGHT := 20.0


func _ready() -> void:
	z_index = 3
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	_hb = Hitbox.new()
	_hb.collision_layer = 0
	_hb.collision_mask = 1 << 4
	_hb.damage = damage
	_hb.knockback = Vector2(160, -140)
	_hb.kind = &"wave"
	add_child(_hb)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(18, HEIGHT)
	cs.shape = r
	cs.position = Vector2(0, -HEIGHT * 0.5)
	_hb.add_child(cs)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= warn and _t - delta < warn:
		_hb.activate(travel + 0.05)
		AudioManager.play_sfx(&"wave", 0.05)
	if _t >= warn:
		var k := clampf((_t - warn) / travel, 0.0, 1.0)
		global_position.x = lerpf(from_x, to_x, k)
	if _t >= warn + travel + 0.2:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var c := Color(0.55, 0.75, 1.0)
	if _t < warn:
		var k := _t / warn
		draw_rect(Rect2(-10, -HEIGHT, 20, HEIGHT), Color(c.r, c.g, c.b, 0.15 + 0.3 * k), true)
		draw_line(Vector2(0, -2), Vector2(dir * 60.0 * k, -2), Color(c.r, c.g, c.b, 0.6 * k), 2.0)
	else:
		for i in 5:
			var x := -dir * i * 7.0
			var h := HEIGHT * (1.0 - i * 0.16)
			draw_rect(Rect2(x - 4, -h, 8, h), Color(c.r, c.g, c.b, 0.7 - i * 0.12), true)
		draw_rect(Rect2(-2, -HEIGHT, 4, HEIGHT), Color(1, 1, 1, 0.8), true)
