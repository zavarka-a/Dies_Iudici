class_name PlayerController
extends CharacterBody2D
## Главный герой, вид сбоку: ввод (только через GameState), бег/шаг, прыжок с койот-временем
## и буфером, падение, приземление, спуск сквозь одностороннюю платформу, разворот,
## переключение анимаций, взаимодействие и блокировка управления.
##
##   player.set_control_enabled(false)   # заблокировать (кат-сцена, меню)
##   player.get_facing_sign()            # -1 влево, 1 вправо
##   player.get_aim_direction()          # направление на курсор (для заклинаний этапа 05)

signal facing_changed(dir_name: StringName)
## Анимационное событие героя (attack_hit, cast_release, interact_contact, landed…).
signal action_event(event_name: StringName)
signal interaction_target_changed(target: Interactable)
signal landed(fall_speed: float)

const S := PlayerStateMachine.State
const LAYER_WORLD := 1
const LAYER_ONE_WAY := 1 << 6   # слой 7: OneWayPlatform

## Стоимость тестового заклинания (этап 05 заменит настоящей системой).
@export var test_cast_cost := 10.0
## Скорость падения, после которой играется приземление (LAND), px/s.
@export var land_anim_speed := 220.0
## Порог скорости: ниже — idle, выше walk_speed+порог — run.
@export var move_anim_threshold := 8.0
## Отскок при уроне (заготовка этапа 03).
@export var hurt_knockback := Vector2(90, -120)

@onready var visual_root: Node2D = $VisualRoot
@onready var anim: PlayerAnimation = $VisualRoot/AnimatedSprite2D
@onready var interaction: PlayerInteraction = $InteractionArea
@onready var ground_check: RayCast2D = $GroundCheck
@onready var stats: PlayerStats = $Components/PlayerStats
@onready var states: PlayerStateMachine = $Components/PlayerStateMachine
@onready var movement: PlayerMovement = $Components/PlayerMovement
@onready var spell_origin: Marker2D = $Markers/SpellOrigin
@onready var interaction_origin: Marker2D = $Markers/InteractionOrigin
@onready var fx: AnimationPlayer = $AnimationPlayer

var facing := 1.0
var _control_enabled := true
var _pending_interact: Interactable
var _drop_timer := 0.0
var _was_on_floor := true
var _peak_fall := 0.0


func _enter_tree() -> void:
	add_to_group(&"player")


func _ready() -> void:
	collision_mask = LAYER_WORLD | LAYER_ONE_WAY
	anim.animation_event.connect(_on_anim_event)
	anim.action_finished.connect(_on_action_finished)
	interaction.target_changed.connect(func(t: Interactable) -> void: interaction_target_changed.emit(t))
	stats.health_changed.connect(_on_health_changed)
	stats.defeated.connect(_on_defeated)
	GameState.state_changed.connect(_on_game_state_changed)
	_on_game_state_changed(GameState.current, GameState.current)
	_apply_facing(facing, true)
	anim.play_anim(&"idle")


# ================================================================ публичный API

## Заблокировать / вернуть управление (сюжетные сцены, диалоги, переходы между комнатами).
func set_control_enabled(enabled: bool) -> void:
	_control_enabled = enabled
	if not enabled:
		movement.cancel()
		interaction.clear()
		_pending_interact = null
		if not states.is_state(S.DEFEATED):
			states.force(S.DISABLED)
			anim.play_anim(&"idle")
	elif states.is_state(S.DISABLED):
		states.force(S.IDLE if GameState.can_control_player() else S.DIALOGUE)


func is_control_enabled() -> bool:
	return _control_enabled


func get_facing_sign() -> float:
	return facing


func get_facing() -> Vector2:
	return Vector2(facing, 0)


func dir_name() -> StringName:
	return &"right" if facing > 0 else &"left"


## Совместимость: принимает вектор, учитывается только знак X.
func set_facing(dir: Variant) -> void:
	var x: float = dir.x if dir is Vector2 else float(dir)
	if x != 0.0:
		_apply_facing(signf(x))


## Направление на курсор мыши в мире (для будущих заклинаний).
func get_aim_direction() -> Vector2:
	var to := get_global_mouse_position() - spell_origin.global_position
	return to.normalized() if to.length() > 1.0 else get_facing()


## Поставить героя в точку (вход в комнату, контрольная точка).
func place_at(pos: Vector2, face := 0.0) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	movement.cancel()
	_was_on_floor = true
	if face != 0.0:
		_apply_facing(face)


func revive_at(pos: Vector2) -> void:
	place_at(pos)
	stats.revive()
	states.force(S.IDLE)
	_control_enabled = true
	anim.play_anim(&"idle", true)


func is_in_air() -> bool:
	return not is_on_floor()


# ================================================================ цикл

func _physics_process(delta: float) -> void:
	var can_read := _control_enabled and GameState.can_control_player() and states.is_free()
	var axis := GameState.get_move_axis() if can_read else 0.0
	var jump_pressed := can_read and GameState.is_action_just_pressed(&"jump")
	var jump_held := can_read and GameState.is_action_pressed(&"jump")
	var walking := can_read and GameState.is_action_pressed(&"walk")
	var down := can_read and GameState.is_action_pressed(&"move_down")
	var on_floor := is_on_floor()

	_drop_timer = maxf(_drop_timer - delta, 0.0)
	set_collision_mask_value(7, _drop_timer <= 0.0)

	# спуск сквозь одностороннюю платформу: вниз + прыжок
	if jump_pressed and down and on_floor and _standing_on_one_way():
		_drop_timer = 0.25
		set_collision_mask_value(7, false)
		jump_pressed = false
		position.y += 1

	movement.tick(delta, on_floor, jump_pressed)

	# горизонталь
	if states.is_state(S.DODGE):
		velocity.x = movement.dodge_velocity() if movement.is_dodging() else move_toward(velocity.x, 0.0, movement.deceleration * delta)
	elif states.is_free():
		velocity.x = movement.horizontal(velocity.x, axis, walking, on_floor, delta)
		if absf(axis) > 0.1:
			_apply_facing(signf(axis))
	else:
		velocity.x = move_toward(velocity.x, 0.0, movement.deceleration * delta)

	# прыжок (буфер + койот-время)
	if states.is_free() and movement.can_jump():
		velocity.y = movement.consume_jump()
		states.transition(S.JUMP)
		anim.play_anim(&"jump", true)

	velocity.y = movement.vertical(velocity.y, jump_held, delta)
	if velocity.y > 0.0:
		_peak_fall = maxf(_peak_fall, velocity.y)
	move_and_slide()
	_update_free_state()

	if can_read and is_on_floor():
		interaction.update_target(get_facing())
		_read_actions()
	elif not states.is_state(S.INTERACT):
		interaction.clear()


func _standing_on_one_way() -> bool:
	ground_check.force_raycast_update()
	return ground_check.is_colliding()


## Автоматические переходы между IDLE / WALK / RUN / JUMP / FALL / LAND по физике.
func _update_free_state() -> void:
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor:
		landed.emit(_peak_fall)
		if states.is_free():
			if _peak_fall >= land_anim_speed and absf(velocity.x) < movement.walk_speed:
				states.transition(S.LAND)
				anim.play_anim(&"land", true)
			else:
				states.transition(S.IDLE)
		_peak_fall = 0.0
	_was_on_floor = on_floor
	if not states.is_free():
		return
	if not on_floor:
		if velocity.y < 0.0:
			if states.transition(S.JUMP) or states.is_state(S.JUMP):
				anim.play_anim(&"jump")
		else:
			if states.transition(S.FALL) or states.is_state(S.FALL):
				anim.play_anim(&"fall")
		return
	if states.is_state(S.LAND) and absf(velocity.x) < move_anim_threshold:
		return  # доигрываем приземление
	var speed := absf(velocity.x)
	if speed < move_anim_threshold:
		if states.transition(S.IDLE) or states.is_state(S.IDLE):
			anim.play_anim(&"idle")
	elif speed <= movement.walk_speed + move_anim_threshold:
		if states.transition(S.WALK) or states.is_state(S.WALK):
			anim.play_anim(&"walk")
	else:
		if states.transition(S.RUN) or states.is_state(S.RUN):
			anim.play_anim(&"run")


func _read_actions() -> void:
	if GameState.is_action_just_pressed(&"interact") and interaction.target:
		_start_interact(interaction.target)
	elif GameState.is_action_just_pressed(&"attack"):
		_start_action(S.ATTACK, &"attack")
	elif GameState.is_action_just_pressed(&"dodge"):
		if _start_action(S.DODGE, &"dodge"):
			movement.start_dodge(facing)
	else:
		for i in 4:
			if GameState.is_action_just_pressed(StringName("spell_%d" % (i + 1))):
				_try_cast(i)
				break


func _apply_facing(f: float, force := false) -> void:
	if f == facing and not force:
		return
	facing = f
	visual_root.scale.x = f
	interaction_origin.position.x = absf(interaction_origin.position.x) * f
	spell_origin.position.x = absf(spell_origin.position.x) * f
	if not force:
		facing_changed.emit(dir_name())


# ================================================================ действия

func _start_action(state: PlayerStateMachine.State, base: StringName) -> bool:
	if not states.transition(state):
		return false
	anim.play_anim(base, true)
	return true


func _start_interact(target: Interactable) -> void:
	set_facing(target.global_position - global_position)
	_pending_interact = target
	if not _start_action(S.INTERACT, &"interact"):
		_pending_interact = null


func _try_cast(slot: int) -> void:
	if not stats.has_alchemy_tool:
		GameEvents.message("Без алхимического инструмента эфир не подчиняется.")
		return
	if not stats.has_enough_aether(test_cast_cost):
		GameEvents.message("Недостаточно эфира.")
		return
	set_meta(&"cast_slot", slot)
	_start_action(S.CAST, &"cast")


func _on_anim_event(event_name: StringName) -> void:
	match event_name:
		&"interact_contact":
			if is_instance_valid(_pending_interact) and _pending_interact.can_interact(self):
				_pending_interact.interact(self)
			_pending_interact = null
		&"cast_release":
			stats.consume_aether(test_cast_cost)
	action_event.emit(event_name)


func _on_action_finished(base: StringName) -> void:
	if base == &"defeat":
		return
	if base == &"land" and states.is_state(S.LAND):
		states.transition(S.IDLE)
		anim.play_anim(&"idle")
		return
	if states.current in PlayerStateMachine.ACTIONS:
		_pending_interact = null
		movement.cancel()
		states.force(S.IDLE)
		anim.play_anim(&"idle")


func _on_health_changed(_current: float, _maximum: float, delta: float) -> void:
	if delta < 0.0 and not stats.is_defeated:
		if fx.has_animation(&"hurt_flash"):
			fx.play(&"hurt_flash")
		if states.transition(S.HURT):
			movement.cancel()
			velocity = Vector2(-facing * hurt_knockback.x, hurt_knockback.y)
			anim.play_anim(&"hurt", true)


func _on_defeated() -> void:
	movement.cancel()
	interaction.clear()
	states.transition(S.DEFEATED)
	anim.play_anim(&"defeat", true)


func _on_game_state_changed(_prev: GameState.State, current: GameState.State) -> void:
	if states.is_state(S.DEFEATED):
		return
	if current == GameState.State.DIALOGUE or current == GameState.State.CUTSCENE:
		velocity.x = 0.0
		movement.cancel()
		interaction.clear()
		_pending_interact = null
		states.force(S.DIALOGUE)
		anim.play_anim(&"idle")
	elif states.is_state(S.DIALOGUE):
		states.force(S.DISABLED if not _control_enabled else S.IDLE)
		anim.play_anim(&"idle")
