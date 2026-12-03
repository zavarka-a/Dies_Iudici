class_name PlayerMovement
extends Node
## Расчёт скорости с ускорением и замедлением. Вызывается из _physics_process
## контроллера, поэтому не зависит от FPS. Диагональ не быстрее прямой:
## вектор ввода нормализован (Input.get_vector), а скорость ограничена max_speed.

@export var max_speed := 100.0          ## px/s
@export var acceleration := 1000.0      ## px/s²
@export var deceleration := 1400.0      ## px/s²
@export_group("Dodge")
@export var dodge_speed := 230.0        ## px/s, рывок уклонения
@export var dodge_time := 0.22          ## с

var _dodge_left := 0.0
var _dodge_dir := Vector2.ZERO


func step(velocity: Vector2, input_dir: Vector2, delta: float) -> Vector2:
	if _dodge_left > 0.0:
		_dodge_left -= delta
		var k := clampf(_dodge_left / dodge_time, 0.0, 1.0)
		return _dodge_dir * dodge_speed * (0.35 + 0.65 * k)
	var target := input_dir.limit_length(1.0) * max_speed
	var rate := acceleration if input_dir != Vector2.ZERO else deceleration
	return velocity.move_toward(target, rate * delta)


func start_dodge(dir: Vector2) -> void:
	_dodge_dir = dir.normalized() if dir != Vector2.ZERO else Vector2.DOWN
	_dodge_left = dodge_time


func is_dodging() -> bool:
	return _dodge_left > 0.0


func cancel() -> void:
	_dodge_left = 0.0
