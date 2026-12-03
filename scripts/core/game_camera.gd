class_name GameCamera
extends Camera2D
## Камера игрового мира: плавное следование, целочисленный зум, границы локации,
## screen shake и временная передача управления сюжетным сценам.
## Позиция всегда округляется до целого пикселя — нет субпиксельного дрожания,
## а узор дизеринга сдвигается ровно на целые пиксели.

## Левый верхний угол видимой области в пикселях вьюпорта (для сдвига узора дизеринга).
signal view_moved(top_left_px: Vector2)

@export var target: Node2D
## Скорость догоняния цели (больше — жёстче).
@export var follow_speed := 8.0
## Только целые значения: дробный зум ломает пиксельную сетку.
@export_range(1, 4) var zoom_level := 1:
	set(v):
		zoom_level = clampi(v, min_zoom, max_zoom)
		zoom = Vector2(zoom_level, zoom_level)
@export var min_zoom := 1
@export var max_zoom := 3
@export_group("Shake")
## Максимальный сдвиг при trauma = 1, в пикселях мира.
@export var max_shake_offset := 6.0
## Скорость затухания trauma в секунду.
@export var shake_decay := 1.6

## FOLLOW_PLAYER — следует за target; FIXED_ROOM — следует, но заперта в комнате;
## CUTSCENE — камерой управляет сюжет (take_control).
enum Mode { FOLLOW_PLAYER, FIXED_ROOM, CUTSCENE }
signal mode_changed(mode: Mode)

var mode: Mode = Mode.FOLLOW_PLAYER
var _level_bounds := Rect2(-10000000, -10000000, 20000000, 20000000)
var trauma := 0.0
var _focus := Vector2.ZERO
var _scripted := false
var _scripted_point := Vector2.ZERO
var _scripted_speed := 0.0  # 0 = мгновенно


func _ready() -> void:
	position_smoothing_enabled = false
	ignore_rotation = true
	process_callback = Camera2D.CAMERA2D_PROCESS_IDLE
	zoom = Vector2(zoom_level, zoom_level)
	_focus = target.global_position if target else global_position
	make_current()


## Ограничить камеру прямоугольником локации (в координатах мира).
func set_bounds(rect: Rect2) -> void:
	_level_bounds = rect
	_apply_limits(rect)


## Следовать за целью (обычно за героем).
func follow(new_target: Node2D) -> void:
	target = new_target
	_scripted = false
	_apply_limits(_level_bounds)
	_set_mode(Mode.FOLLOW_PLAYER)


## Запереть камеру в комнате (если комната меньше экрана — камера встанет в её центр).
func enter_room(room: Rect2) -> void:
	_scripted = false
	_apply_limits(room)
	_set_mode(Mode.FIXED_ROOM)


func leave_room() -> void:
	_apply_limits(_level_bounds)
	_set_mode(Mode.FOLLOW_PLAYER)


## Отключить слежение (камера стоит на месте), без сюжетного режима.
func set_following(enabled: bool) -> void:
	if enabled:
		follow(target)
	else:
		take_control(global_position)
		_set_mode(Mode.CUTSCENE)


func _set_mode(m: Mode) -> void:
	if m != mode:
		mode = m
		mode_changed.emit(m)


func _apply_limits(rect: Rect2) -> void:
	limit_left = int(rect.position.x)
	limit_top = int(rect.position.y)
	limit_right = int(rect.end.x)
	limit_bottom = int(rect.end.y)


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


func zoom_in() -> void:
	zoom_level += 1


func zoom_out() -> void:
	zoom_level -= 1


## Сюжетная сцена забирает камеру: камера едет к точке (speed = 0 — сразу).
func take_control(point: Vector2, speed := 0.0) -> void:
	_scripted = true
	_scripted_point = point
	_scripted_speed = speed
	if speed <= 0.0:
		_focus = point
	_set_mode(Mode.CUTSCENE)


## Вернуть камеру игроку.
func release_control() -> void:
	_scripted = false
	_set_mode(Mode.FOLLOW_PLAYER)


func is_scripted() -> bool:
	return _scripted


func _process(delta: float) -> void:
	if _scripted:
		if _scripted_speed > 0.0:
			_focus = _focus.move_toward(_scripted_point, _scripted_speed * delta)
	elif is_instance_valid(target):
		_focus = _focus.lerp(target.global_position, 1.0 - exp(-follow_speed * delta))

	var shake := Vector2.ZERO
	if trauma > 0.0:
		trauma = maxf(trauma - shake_decay * delta, 0.0)
		var amount := trauma * trauma * max_shake_offset
		shake = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amount

	var pos := _clamp_to_limits(_focus + shake).round()
	global_position = pos
	var half_view := get_viewport_rect().size * 0.5
	view_moved.emit((pos * zoom - half_view).round())


func _clamp_to_limits(p: Vector2) -> Vector2:
	var half := get_viewport_rect().size * 0.5 / zoom
	var lo := Vector2(limit_left, limit_top) + half
	var hi := Vector2(limit_right, limit_bottom) - half
	p.x = (lo.x + hi.x) * 0.5 if lo.x > hi.x else clampf(p.x, lo.x, hi.x)
	p.y = (lo.y + hi.y) * 0.5 if lo.y > hi.y else clampf(p.y, lo.y, hi.y)
	return p
