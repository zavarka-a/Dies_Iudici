extends Node2D
## Мелкая живность (этап 06): крыса, что иногда перебегает пол, или мотылёк у света.
## Нарисована кодом, без столкновений; разбегается, когда герой рядом. Отключается при
## «Атмосферные эффекты: минимум».
##   kind = "rat"  — бегает по полу между x_min и x_max (локальная Y = 0 — поверхность пола);
##   kind = "moth" — кружит вокруг точки появления.

@export var kind := "rat"
@export var x_min := -80.0
@export var x_max := 80.0

var _body: Polygon2D
var _t := 0.0
var _wait := 3.0
var _dir := 1.0
var _run := false
var _home := Vector2.ZERO


func _ready() -> void:
	_body = Polygon2D.new()
	if kind == "rat":
		_body.polygon = PackedVector2Array([Vector2(-3, 0), Vector2(-3, -2), Vector2(-1, -3), Vector2(2, -3), Vector2(3, -2), Vector2(3, 0)])
		_body.color = Color(0.16, 0.13, 0.12)
		var tail := Line2D.new()
		tail.points = PackedVector2Array([Vector2(-3, -1), Vector2(-6, -1), Vector2(-7, 0)])
		tail.width = 1.0
		tail.default_color = Color(0.3, 0.22, 0.2)
		_body.add_child(tail)
	else:
		_body.polygon = PackedVector2Array([Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0), Vector2(0, 1)])
		_body.color = Color(0.85, 0.8, 0.65, 0.8)
	add_child(_body)
	_home = position
	_wait = randf_range(1.0, 6.0)
	if kind == "rat":
		_body.visible = false


func _process(delta: float) -> void:
	visible = int(Settings.get_value(&"atmosphere", 2)) > 0
	if not visible:
		return
	_t += delta
	if kind == "moth":
		position = _home + Vector2(sin(_t * 1.7) * 10.0, sin(_t * 2.9) * 5.0 + cos(_t * 1.1) * 3.0)
		_body.scale.x = 1.0 if fmod(_t * 12.0, 2.0) < 1.0 else 0.4
		return
	# крыса: ждёт в «норе», потом перебегает пол
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if not _run:
		_wait -= delta
		if _wait <= 0.0:
			_run = true
			_body.visible = true
			_dir = 1.0 if randf() < 0.5 else -1.0
			_body.position.x = x_min if _dir > 0.0 else x_max
		return
	var speed := 55.0
	if player and absf(player.global_position.x - (global_position.x + _body.position.x)) < 40.0 \
			and absf(player.global_position.y - global_position.y) < 32.0:
		speed = 110.0
	_body.position.x += _dir * speed * delta
	_body.position.y = -absf(sin(_t * 30.0)) * 0.6
	_body.scale.x = _dir
	if (_dir > 0.0 and _body.position.x >= x_max) or (_dir < 0.0 and _body.position.x <= x_min):
		_run = false
		_body.visible = false
		_wait = randf_range(5.0, 14.0)
