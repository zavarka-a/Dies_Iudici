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

@export_group("Air (этап 05)")
## Прыжков в воздухе без кольца (1 — двойной прыжок).
@export var base_air_jumps := 1
## Скорость второго и третьего прыжка вверх, px/s.
@export var air_jump_velocity := 270.0
## Рывков в воздухе до приземления.
@export var air_dashes := 1

@export_group("Dodge")
@export var dodge_speed := 220.0
@export var dodge_time := 0.25
## Воздушный рывок: быстрее и без гравитации на время рывка.
@export var air_dash_speed := 250.0
@export var air_dash_time := 0.2

var _coyote := 0.0
var _buffer := 0.0
var _dodge_left := 0.0
var _dodge_dir := 1.0
## Сколько прыжков в воздухе ещё доступно (восстанавливаются на земле).
var air_jumps_left := 1
var air_dashes_left := 1
## Дополнительные прыжки от экипировки (Кольцо третьего неба).
var extra_air_jumps := 0
var _air_dash := false


## Вызывается раз в физический кадр до расчёта скорости.
func tick(delta: float, on_floor: bool, jump_pressed: bool) -> void:
	_coyote = coyote_time if on_floor else maxf(_coyote - delta, 0.0)
	_buffer = jump_buffer if jump_pressed else maxf(_buffer - delta, 0.0)
	_dodge_left = maxf(_dodge_left - delta, 0.0)
	if _dodge_left <= 0.0:
		_air_dash = false
	if on_floor:
		air_jumps_left = base_air_jumps + extra_air_jumps
		air_dashes_left = air_dashes


## Есть запомненное нажатие и герой может оттолкнуться (земля или «койот»).
func can_jump() -> bool:
	return _buffer > 0.0 and _coyote > 0.0


## Использовать прыжок: обнуляет буфер и койота (второй раз из воздуха нельзя).
func consume_jump() -> float:
	_buffer = 0.0
	_coyote = 0.0
	return -jump_velocity


## Прыжок в воздухе (двойной/тройной). Возвращает номер прыжка в воздухе (1, 2…) или 0.
func try_air_jump() -> int:
	if air_jumps_left <= 0 or _coyote > 0.0:
		return 0
	air_jumps_left -= 1
	_buffer = 0.0
	return base_air_jumps + extra_air_jumps - air_jumps_left


func can_air_dash() -> bool:
	return air_dashes_left > 0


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


func start_dodge(dir: float, in_air := false) -> void:
	_dodge_dir = signf(dir) if dir != 0.0 else 1.0
	_air_dash = in_air
	_dodge_left = air_dash_time if in_air else dodge_time
	if in_air:
		air_dashes_left -= 1


func is_air_dashing() -> bool:
	return _air_dash and _dodge_left > 0.0


func is_dodging() -> bool:
	return _dodge_left > 0.0


func dodge_velocity() -> float:
	return _dodge_dir * (air_dash_speed if _air_dash else dodge_speed)


func cancel() -> void:
	_dodge_left = 0.0
	_air_dash = false
	_buffer = 0.0
