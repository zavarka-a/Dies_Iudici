class_name GameCamera
extends Camera2D
## Камера мира для вида сбоку: плавное следование, опережение по горизонтали,
## мёртвая зона по вертикали (не дёргается на каждом прыжке), границы комнаты,
## целочисленный зум, тряска и сюжетное управление.
## Позиция всегда округляется до целого пикселя: нет субпиксельного дрожания,
## а узор дизеринга сдвигается ровно на целые пиксели.

## Левый верхний угол видимой области в пикселях вьюпорта (для сдвига узора дизеринга).
signal view_moved(top_left_px: Vector2)

## FOLLOW_PLAYER — следует за героем в границах комнаты; FIXED_ROOM — неподвижный кадр
## (центр комнаты или заданная точка); BOSS_ROOM, DIALOGUE — подготовлены для этапов 03/06;
## CUTSCENE — камерой управляет сюжет (take_control).
enum Mode { FOLLOW_PLAYER, FIXED_ROOM, BOSS_ROOM, CUTSCENE, DIALOGUE }
signal mode_changed(mode: Mode)

@export var target: Node2D
## Скорость догоняния по X (больше — жёстче).
@export var follow_speed_x := 6.0
## Скорость догоняния по Y.
@export var follow_speed_y := 4.0
## Опережение по направлению взгляда героя, px мира.
@export var look_ahead := 40.0
## Как быстро опережение перестраивается при развороте.
@export var look_ahead_speed := 2.5
## Мёртвая зона по вертикали: пока герой в воздухе и в её пределах, камера не двигается по Y.
@export var dead_zone_up := 40.0
@export var dead_zone_down := 24.0
## Сдвиг кадра вверх от героя: под ногами меньше пустоты, над головой больше архитектуры.
@export var vertical_offset := -24.0
## Только целые значения: дробный зум ломает пиксельную сетку.
@export_range(1, 4) var zoom_level := 1:
	set(v):
		zoom_level = clampi(v, min_zoom, max_zoom)
		zoom = Vector2(zoom_level, zoom_level)
@export var min_zoom := 1
@export var max_zoom := 3
@export_group("Shake")
@export var max_shake_offset := 6.0
@export var shake_decay := 1.6

var mode: Mode = Mode.FOLLOW_PLAYER
var trauma := 0.0
var _bounds := Rect2(-10000000, -10000000, 20000000, 20000000)
var _focus := Vector2.ZERO
var _anchor_y := 0.0      # высота опоры: меняется при приземлении или выходе из мёртвой зоны
var _ahead := 0.0
var _fixed_point := Vector2.ZERO
var _scripted_point := Vector2.ZERO
var _scripted_speed := 0.0
var _mode_before_dialogue: Mode = Mode.FOLLOW_PLAYER


func _ready() -> void:
	position_smoothing_enabled = false
	ignore_rotation = true
	process_callback = Camera2D.CAMERA2D_PROCESS_IDLE
	zoom = Vector2(zoom_level, zoom_level)
	snap_to_target()
	make_current()


## Ограничить камеру прямоугольником комнаты (в координатах мира).
func set_bounds(rect: Rect2) -> void:
	_bounds = rect
	limit_left = int(rect.position.x)
	limit_top = int(rect.position.y)
	limit_right = int(rect.end.x)
	limit_bottom = int(rect.end.y)


func get_bounds() -> Rect2:
	return _bounds


func follow(new_target: Node2D) -> void:
	target = new_target
	_set_mode(Mode.FOLLOW_PLAYER)
	snap_to_target()


## Мгновенно поставить камеру на героя (вход в комнату) — без «проезда» через уровень.
func snap_to_target() -> void:
	if is_instance_valid(target):
		_anchor_y = target.global_position.y
		_ahead = _target_facing() * look_ahead
		_focus = Vector2(target.global_position.x + _ahead, _anchor_y + vertical_offset)
	else:
		_focus = global_position
	_apply(_focus)


## Неподвижная кинематографическая композиция: камера стоит в точке (или в центре комнаты).
func enter_fixed(point := Vector2.INF) -> void:
	_fixed_point = _bounds.get_center() if point == Vector2.INF else point
	_set_mode(Mode.FIXED_ROOM)


func leave_fixed() -> void:
	_set_mode(Mode.FOLLOW_PLAYER)


## Совместимость с этапом 01/02: «комната» = временные границы + фиксированный кадр по центру.
func enter_room(room: Rect2) -> void:
	set_bounds(room)
	enter_fixed()


func leave_room() -> void:
	leave_fixed()


## Подготовка к этапу 03: арена босса — следит за героем, но в пределах арены.
func enter_boss_room(arena: Rect2) -> void:
	set_bounds(arena)
	_set_mode(Mode.BOSS_ROOM)


## Подготовка к этапу 06: во время диалога кадр замирает (или едет к точке).
func enter_dialogue(point := Vector2.INF) -> void:
	if mode != Mode.DIALOGUE:
		_mode_before_dialogue = mode
	_scripted_point = _focus if point == Vector2.INF else point
	_scripted_speed = 120.0
	_set_mode(Mode.DIALOGUE)


func leave_dialogue() -> void:
	if mode == Mode.DIALOGUE:
		_set_mode(_mode_before_dialogue)


## Сюжетная сцена забирает камеру: камера едет к точке (speed = 0 — сразу).
func take_control(point: Vector2, speed := 0.0) -> void:
	_scripted_point = point
	_scripted_speed = speed
	if speed <= 0.0:
		_focus = point
	_set_mode(Mode.CUTSCENE)


func release_control() -> void:
	_set_mode(Mode.FOLLOW_PLAYER)
	if is_instance_valid(target):
		_anchor_y = target.global_position.y


func is_scripted() -> bool:
	return mode == Mode.CUTSCENE or mode == Mode.DIALOGUE


## Совместимость с отладкой этапа 01.
func set_following(enabled: bool) -> void:
	if enabled:
		release_control()
	else:
		take_control(global_position)


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


func zoom_in() -> void:
	zoom_level += 1


func zoom_out() -> void:
	zoom_level -= 1


func _set_mode(m: Mode) -> void:
	if m != mode:
		mode = m
		mode_changed.emit(m)


func _target_facing() -> float:
	if is_instance_valid(target) and target.has_method(&"get_facing_sign"):
		return target.get_facing_sign()
	return 0.0


func _target_grounded() -> bool:
	return is_instance_valid(target) and target is CharacterBody2D and target.is_on_floor()


func _process(delta: float) -> void:
	match mode:
		Mode.CUTSCENE, Mode.DIALOGUE:
			if _scripted_speed > 0.0:
				_focus = _focus.move_toward(_scripted_point, _scripted_speed * delta)
			else:
				_focus = _scripted_point
		Mode.FIXED_ROOM:
			_focus = _focus.lerp(_fixed_point, 1.0 - exp(-follow_speed_x * delta))
		_:
			if is_instance_valid(target):
				_follow(delta)
	var shake := Vector2.ZERO
	if trauma > 0.0:
		trauma = maxf(trauma - shake_decay * delta, 0.0)
		var amount := trauma * trauma * max_shake_offset
		shake = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amount
	_apply(_focus + shake)


func _follow(delta: float) -> void:
	var tp := target.global_position
	# опережение по горизонтали — плавно перестраивается при развороте
	_ahead = lerpf(_ahead, _target_facing() * look_ahead, 1.0 - exp(-look_ahead_speed * delta))
	# вертикаль: опора меняется на земле; в воздухе — только при выходе из мёртвой зоны
	if _target_grounded():
		_anchor_y = tp.y
	elif tp.y < _anchor_y - dead_zone_up:
		_anchor_y = tp.y + dead_zone_up
	elif tp.y > _anchor_y + dead_zone_down:
		_anchor_y = tp.y - dead_zone_down
	var want := Vector2(tp.x + _ahead, _anchor_y + vertical_offset)
	_focus.x = lerpf(_focus.x, want.x, 1.0 - exp(-follow_speed_x * delta))
	_focus.y = lerpf(_focus.y, want.y, 1.0 - exp(-follow_speed_y * delta))
	# фокус не уходит за пределы комнаты — иначе камера «залипает» у стены и долго возвращается
	_focus = _clamp_to_limits(_focus)


func _apply(p: Vector2) -> void:
	var pos := _clamp_to_limits(p).round()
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
