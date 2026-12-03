class_name PlayerMovement
extends Node
## Параметры и расчёт движения героя (вид сбоку). Все значения правятся в инспекторе.
## Сам компонент героя не двигает: возвращает скорость, которую применяет контроллер.

@export_group("Run / Walk")
## Скорость бега (основной режим), px/s.
@export var run_speed := 150.0
## Скорость шага (удержание Ctrl или слабый наклон стика), px/s.
@export var walk_speed := 70.0
@export var acceleration := 1200.0       ## px/s², на земле
@export var deceleration := 1500.0       ## px/s², на земле
## Доля разгона/торможения в воздухе (меньше 1 — инерция прыжка).
@export_range(0.0, 1.0) var air_control := 0.8

@export_group("Jump / Gravity")
@export var gravity := 900.0             ## px/s²
@export var jump_velocity := 300.0       ## начальная скорость прыжка вверх, px/s
@export var max_fall_speed := 600.0      ## px/s
## Гравитация при падении сильнее — прыжок не «ватный».
@export var fall_gravity_multiplier := 1.35
## Отпустил прыжок на взлёте — скорость вверх режется (прыжок переменной высоты).
@export_range(0.0, 1.0) var jump_cut := 0.45
@export var coyote_time := 0.10          ## с: прыжок ещё возможен после схода с края
@export var jump_buffer := 0.12          ## с: нажатие до приземления запоминается

@export_group("Dodge (заготовка этапа 03)")
@export var dodge_speed := 220.0
@export var dodge_time := 0.25

var _coyote := 0.0
var _buffer := 0.0
var _dodge_left := 0.0
var _dodge_dir := 1.0


## Вызывается раз в физический кадр до расчёта скорости.
func tick(delta: float, on_floor: bool, jump_pressed: bool) -> void:
	_coyote = coyote_time if on_floor else maxf(_coyote - delta, 0.0)
	_buffer = jump_buffer if jump_pressed else maxf(_buffer - delta, 0.0)
	_dodge_left = maxf(_dodge_left - delta, 0.0)


## Есть запомненное нажатие и герой может оттолкнуться (земля или «койот»).
func can_jump() -> bool:
	return _buffer > 0.0 and _coyote > 0.0


## Использовать прыжок: обнуляет буфер и койота (второй раз из воздуха нельзя).
func consume_jump() -> float:
	_buffer = 0.0
	_coyote = 0.0
	return -jump_velocity


func horizontal(vx: float, axis: float, walking: bool, on_floor: bool, delta: float) -> float:
	var top := walk_speed if walking or absf(axis) < 0.5 else run_speed
	var target := signf(axis) * top if absf(axis) > 0.1 else 0.0
	var rate := acceleration if target != 0.0 and (signf(target) == signf(vx) or vx == 0.0) else deceleration
	if not on_floor:
		rate *= air_control
	return move_toward(vx, target, rate * delta)


func vertical(vy: float, jump_held: bool, delta: float) -> float:
	var g := gravity * (fall_gravity_multiplier if vy > 0.0 else 1.0)
	vy += g * delta
	if vy < 0.0 and not jump_held:
		vy = maxf(vy, -jump_velocity * jump_cut)
	return minf(vy, max_fall_speed)


func start_dodge(dir: float) -> void:
	_dodge_dir = signf(dir) if dir != 0.0 else 1.0
	_dodge_left = dodge_time


func is_dodging() -> bool:
	return _dodge_left > 0.0


func dodge_velocity() -> float:
	return _dodge_dir * dodge_speed


func cancel() -> void:
	_dodge_left = 0.0
	_buffer = 0.0
