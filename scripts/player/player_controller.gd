class_name PlayerController
extends CharacterBody2D
## Главный герой, вид сбоку (PlayerController): ввод (только через GameState), бег/шаг, прыжок с
## койот-временем и буфером, двойной (с кольцом — тройной) прыжок, рывок в воздухе, спуск сквозь
## одностороннюю платформу, переключение анимаций, взаимодействие и блокировка управления.
## Бой — PlayerCombat (оружие из WeaponData), ParrySystem, магия — PlayerMagic,
## внешний вид — CharacterAppearanceController.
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
@onready var combat: PlayerCombat = $Components/PlayerCombat
@onready var attack_hitbox: Hitbox = $AttackHitbox
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var parry: ParrySystem = $Components/ParrySystem
@onready var magic: PlayerMagic = $Components/PlayerMagic
@onready var appearance: CharacterAppearanceController = $Components/CharacterAppearance

var facing := 1.0
var _control_enabled := true
var _pending_interact: Interactable
var _drop_timer := 0.0
var _was_on_floor := true
var _peak_fall := 0.0
var _cast_slot := 0
var _ghost_t := 0.0
var _weapon_nag := 0.0
var _spin_tw: Tween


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
	attack_hitbox.hit_landed.connect(combat.on_hit_landed)
	attack_hitbox.source = self
	hurtbox.receiver = combat
	stats.stats_recalculated.connect(_sync_air_jumps)
	_sync_air_jumps()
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


## Принудительное направление прицела (только автотесты; Vector2.ZERO — по мыши).
var aim_override := Vector2.ZERO


## Направление на курсор мыши в мире (для заклинаний).
func get_aim_direction() -> Vector2:
	if aim_override != Vector2.ZERO:
		return aim_override.normalized()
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


func revive_at(pos: Vector2, face := 0.0) -> void:
	place_at(pos, face)
	stats.reset_stats()
	combat.reset()
	magic.reset()
	attack_hitbox.deactivate()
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
	_ledge_cd = maxf(_ledge_cd - delta, 0.0)

	# этап 06: вис на уступе и подтягивание — своя обработка, без обычной физики
	if states.is_on_ledge():
		var ctl := _control_enabled and GameState.can_control_player()
		_ledge_tick(delta, ctl, GameState.get_move_axis() if ctl else 0.0,
			ctl and GameState.is_action_just_pressed(&"jump"), ctl and GameState.is_action_just_pressed(&"move_down"))
		return

	# спуск сквозь одностороннюю платформу: вниз + прыжок или Ctrl
	var drop_key := can_read and GameState.is_action_just_pressed(&"walk")
	if ((jump_pressed and down) or drop_key) and on_floor and _standing_on_one_way():
		_drop_timer = 0.3
		set_collision_mask_value(7, false)
		jump_pressed = false
		position.y += 2

	movement.tick(delta, on_floor, jump_pressed)

	_weapon_nag = maxf(_weapon_nag - delta, 0.0)
	var in_control := _control_enabled and GameState.can_control_player()
	# связка: следующее нажатие во время удара (длина связки — из оружия)
	if in_control and states.is_state(S.ATTACK) and combat.combo_step < combat.combo_length() and not combat.air_attack and not combat.counter_attack and GameState.is_action_just_pressed(&"attack"):
		combat.combo_queued = true
	# блок держится, пока зажата ПКМ
	if states.is_state(S.BLOCK) and (not in_control or not GameState.is_action_pressed(&"block") or not on_floor):
		end_block()
	if states.is_state(S.PARRY):
		velocity.x = move_toward(velocity.x, 0.0, movement.deceleration * delta)

	# горизонталь
	if states.is_state(S.PARRY):
		pass
	elif states.is_state(S.DODGE):
		velocity.x = movement.dodge_velocity() if movement.is_dodging() else move_toward(velocity.x, 0.0, movement.deceleration * delta)
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			_ghost_t = 0.04
			_spawn_afterimage()
	elif states.is_state(S.ATTACK) and not on_floor:
		pass  # удар в прыжке сохраняет инерцию
	elif states.is_state(S.HURT):
		velocity.x = move_toward(velocity.x, 0.0, movement.deceleration * 0.5 * delta)
	elif states.is_free():
		velocity.x = movement.horizontal(velocity.x, axis, walking, on_floor, delta)
		if absf(axis) > 0.1:
			_apply_facing(signf(axis))
	else:
		velocity.x = move_toward(velocity.x, 0.0, movement.deceleration * delta)

	# прыжок (буфер + койот-время); в воздухе — двойной / тройной
	if states.is_free() and movement.can_jump():
		velocity.y = movement.consume_jump()
		states.transition(S.JUMP)
		anim.play_anim(&"jump", true)
	elif jump_pressed and not on_floor and (states.is_free() or states.is_state(S.DODGE)):
		_try_air_jump()

	if movement.is_air_dashing():
		velocity.y = 0.0  # рывок в воздухе идёт строго горизонтально
	else:
		velocity.y = movement.vertical(velocity.y, jump_held, delta)
	anim.speed_scale = combat.attack_speed() if states.is_state(S.ATTACK) else (stats.cast_speed_mult if states.is_state(S.CAST) else 1.0)
	if velocity.y > 0.0:
		_peak_fall = maxf(_peak_fall, velocity.y)
	_rescue_one_way()
	move_and_slide()
	_update_free_state()
	if can_read or states.is_state(S.DODGE):
		if not _try_ledge_grab(axis):
			_dash_wall_stop()

	if can_read:
		if is_on_floor():
			interaction.update_target(get_facing())
		else:
			interaction.clear()
		_read_actions(is_on_floor())
	elif not states.is_state(S.INTERACT):
		interaction.clear()


## Ноги уже внутри настила (вершина прыжка снизу, удар или рывок в воздухе) — движок
## такую платформу пропускает, и герой проваливается. Пока он падает и не спускается
## нарочно, поднимаем его на верх доски, если ноги вошли в неё не глубже PLANK_RESCUE.
const PLANK_RESCUE := 9.0
func _rescue_one_way() -> void:
	if velocity.y < 0.0 or _drop_timer > 0.0 or is_on_floor():
		return
	var space := get_world_2d().direct_space_state
	var feet := global_position
	for dx in [-4.0, 0.0, 4.0]:
		var q := PhysicsRayQueryParameters2D.create(feet + Vector2(dx, -PLANK_RESCUE), feet + Vector2(dx, 0.5), LAYER_ONE_WAY)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit and hit.normal.y < -0.5 and hit.position.y < feet.y:
			global_position.y = hit.position.y
			velocity.y = 0.0
			return


# ================================================================ уступы (этап 06)

## Захват возможен, когда верх уступа находится у кистей: от LEDGE_TOP_MIN до LEDGE_TOP_MAX
## пикселей выше ступней. Окно намеренно узкое: подъём добавляет не больше ~30 px к высоте
## прыжка — меньше, чем дополнительный прыжок кольца, поэтому прогресс по уровню не ломается.
const LEDGE_TOP_MIN := 12.0
const LEDGE_TOP_MAX := 34.0
## На какой глубине под краем висят ступни.
const LEDGE_HANG_DEPTH := 30.0
const BODY_HALF_W := 5.0
const BODY_H := 38.0

var _ledge_cd := 0.0
var _ledge_top := Vector2.ZERO     # точка края уступа (мир)
var _ledge_hold := 0.0             # сколько держится направление к стене (автоподъём)


## Попробовать ухватиться за край. Работает в падении, у вершины прыжка и в рывке в воздухе.
func _try_ledge_grab(axis: float) -> bool:
	if _ledge_cd > 0.0 or is_on_floor():
		return false
	var dashing := states.is_state(S.DODGE) and movement.is_air_dashing()
	var falling := states.is_state(S.FALL) or (states.is_state(S.JUMP) and velocity.y > -60.0)
	if not (dashing or (falling and axis * facing > 0.1)):
		return false
	var top := find_ledge(global_position, facing)
	if top == Vector2.INF:
		return false
	_ledge_top = top
	if not states.transition(S.LEDGE_HANG):
		return false
	movement.cancel()
	velocity = Vector2.ZERO
	global_position = Vector2(top.x - facing * (BODY_HALF_W + 0.5), top.y + LEDGE_HANG_DEPTH)
	_ledge_hold = 0.0
	anim.play_anim(&"ledge_hang", true)
	AudioManager.play_sfx(&"ledge_grab", 0.08, -6.0)
	return true


## Край уступа перед героем: Vector2.INF — нет. Ищется только по слою World (настилы
## и так проходимы снизу). Нужно: стена на уровне груди, верх стены у кистей, над краем —
## свободное место в рост героя.
func find_ledge(feet: Vector2, dir: float) -> Vector2:
	var space := get_world_2d().direct_space_state
	# 1) стена перед героем где-то в окне захвата (лучи на трёх высотах — тонкие уступы тоже)
	var wh := {}
	for h in [LEDGE_TOP_MIN - 2.0, (LEDGE_TOP_MIN + LEDGE_TOP_MAX) * 0.5, LEDGE_TOP_MAX - 2.0]:
		var wall := PhysicsRayQueryParameters2D.create(feet + Vector2(0, -h), feet + Vector2(dir * (BODY_HALF_W + 5.0), -h), LAYER_WORLD)
		wall.exclude = [get_rid()]
		var hit := space.intersect_ray(wall)
		if not hit.is_empty() and absf(hit.normal.x) >= 0.7:
			wh = hit
			break
	if wh.is_empty():
		return Vector2.INF
	# 2) верх стены — сверху вниз чуть за краем
	var x_in: float = wh.position.x + dir * 4.0
	var down := PhysicsRayQueryParameters2D.create(Vector2(x_in, feet.y - LEDGE_TOP_MAX - 2.0), Vector2(x_in, feet.y - LEDGE_TOP_MIN + 1.0), LAYER_WORLD)
	down.exclude = [get_rid()]
	var dh := space.intersect_ray(down)
	if dh.is_empty() or dh.normal.y > -0.7:
		return Vector2.INF
	var top := Vector2(wh.position.x, dh.position.y)
	# стоять на краю: прямоугольник в рост героя над уступом должен быть свободен
	var q := PhysicsShapeQueryParameters2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(BODY_HALF_W * 2.0, BODY_H - 2.0)
	q.shape = rs
	q.collision_mask = LAYER_WORLD
	q.transform = Transform2D(0.0, Vector2(top.x + dir * (BODY_HALF_W + 2.0), top.y - BODY_H * 0.5 - 1.0))
	if not space.intersect_shape(q, 1).is_empty():
		return Vector2.INF
	return top


func _ledge_tick(delta: float, can_read: bool, axis: float, jump_pressed: bool, down: bool) -> void:
	velocity = Vector2.ZERO
	if states.is_state(S.LEDGE_CLIMB):
		return  # подъём ведёт анимация (_on_action_finished)
	if not can_read:
		return
	var toward := axis * facing > 0.1
	var away := axis * facing < -0.1
	if jump_pressed and away:
		# оттолкнуться от стены
		_release_ledge()
		_apply_facing(-facing)
		velocity = Vector2(facing * 150.0, -movement.jump_velocity * 0.85)
		states.force(S.JUMP)
		anim.play_anim(&"jump", true)
		return
	if down:
		_release_ledge()
		return
	_ledge_hold = _ledge_hold + delta if toward else 0.0
	var auto := bool(Settings.get_value(&"ledge_auto_climb", true)) and _ledge_hold > 0.22
	if jump_pressed or GameState.is_action_just_pressed(&"move_up") or auto:
		_start_climb()


func _release_ledge() -> void:
	_ledge_cd = 0.3
	states.force(S.FALL)
	anim.play_anim(&"fall", true)


func _start_climb() -> void:
	if not states.transition(S.LEDGE_CLIMB):
		return
	anim.play_anim(&"ledge_climb", true)
	AudioManager.play_sfx(&"ledge_climb", 0.08, -6.0)


## Конец подъёма: встать на край. Если дальше от края тесно — ближе к краю.
func _finish_climb() -> void:
	var spot := Vector2(_ledge_top.x + facing * 14.0, _ledge_top.y)
	var space := get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(BODY_HALF_W * 2.0, BODY_H - 2.0)
	q.shape = rs
	q.collision_mask = LAYER_WORLD
	q.transform = Transform2D(0.0, spot + Vector2(0, -BODY_H * 0.5 - 1.0))
	if not space.intersect_shape(q, 1).is_empty():
		spot.x = _ledge_top.x + facing * (BODY_HALF_W + 2.0)
	global_position = spot + Vector2(0, -0.5)
	velocity = Vector2.ZERO
	_was_on_floor = true
	states.force(S.IDLE)
	anim.play_anim(&"idle", true)


## Рывок упёрся в стену — заканчивается сразу (не «трётся» о стену до конца).
func _dash_wall_stop() -> void:
	if states.is_state(S.DODGE) and movement.is_dodging() and is_on_wall():
		var n := get_wall_normal()
		if n.x * facing < -0.5:
			movement.cancel()
			velocity.x = 0.0
			states.force(S.FALL if not is_on_floor() else S.IDLE)
			anim.play_anim(&"fall" if not is_on_floor() else &"idle", true)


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


func _read_actions(on_floor: bool) -> void:
	if on_floor and GameState.is_action_just_pressed(&"interact") and interaction.target:
		_start_interact(interaction.target)
	elif GameState.is_action_just_pressed(&"attack"):
		_try_attack(1)
	elif GameState.is_action_just_pressed(&"dodge"):
		_try_dodge()
	elif GameState.is_action_just_pressed(&"block") and combat.has_weapon():
		_try_parry()
	elif on_floor and GameState.is_action_pressed(&"block") and combat.has_weapon() and not parry.is_vulnerable():
		if stats.has_stamina(5.0) and states.transition(S.BLOCK):
			velocity.x = 0.0
			anim.play_anim(&"block", true)
	elif GameState.is_action_just_pressed(&"cast"):
		_try_cast(Progress.active_slot)
	elif GameState.is_action_just_pressed(&"weapon_swap"):
		if Progress.swap_weapons():
			AudioManager.play_sfx(&"equip", 0.05)
			GameEvents.message("В руке: " + combat.weapon().display_name)
	elif on_floor and GameState.is_action_just_pressed(&"heal"):
		if Progress.count(&"bandage") > 0 and stats.current_health < stats.max_health:
			if _start_action(S.INTERACT, &"interact"):
				combat.use_bandage()
		else:
			combat.use_bandage()  # сообщение о причине
	else:
		for i in Progress.slots.size():
			if GameState.is_action_just_pressed(StringName("spell_%d" % (i + 1))):
				Progress.set_active_slot(i)
				AudioManager.play_sfx(&"ui_select", 0.05, -6.0)
				break


func _apply_facing(f: float, force := false) -> void:
	if f == facing and not force:
		return
	facing = f
	visual_root.scale.x = f
	interaction_origin.position.x = absf(interaction_origin.position.x) * f
	spell_origin.position.x = absf(spell_origin.position.x) * f
	attack_hitbox.position.x = absf(attack_hitbox.position.x) * f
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


func _try_attack(step: int) -> void:
	if not combat.has_weapon():
		if _weapon_nag <= 0.0:
			GameEvents.message("Руки пусты. Экипируй оружие в инвентаре (B).")
			_weapon_nag = 3.0
		return
	if not combat.can_attack():
		return
	var ok := states.transition(S.ATTACK) if step == 1 else true
	if not ok:
		return
	if step >= 2:
		states.force(S.ATTACK)
	# связка из moveset оружия; в воздухе — air_step; сразу после парирования — counter_step
	var air := step == 1 and not is_on_floor()
	var st := combat.begin_attack(step, air)
	anim.play_anim(StringName(st.get("anim", "air_attack" if air else "attack")), true)
	if air:
		velocity.y = minf(velocity.y, -30.0)  # короткое зависание в ударе
	elif is_on_floor():
		velocity.x = facing * 20.0


func _try_dodge() -> void:
	var air := not is_on_floor()
	if not combat.can_dodge(air):
		return
	var axis := GameState.get_move_axis()
	if absf(axis) > 0.1:
		_apply_facing(signf(axis))
	if _start_action(S.DODGE, &"air_dash" if air else &"dodge"):
		combat.begin_dodge(air)
		movement.start_dodge(facing, air)
		_ghost_t = 0.0
		if air:
			velocity.y = 0.0
			CombatFX.burst(global_position + Vector2(-facing * 6.0, -20.0), Color(0.5, 0.85, 1.0), 10, 50.0, 0.0, 0.35)


## Двойной (и с Кольцом третьего неба — тройной) прыжок.
func _try_air_jump() -> void:
	var n := movement.try_air_jump()
	if n <= 0:
		return
	movement.cancel()
	velocity.y = -movement.air_jump_velocity * (1.08 if n >= 2 else 1.0)
	states.force(S.JUMP)
	anim.play_anim(&"double_jump", true)
	var third := n >= 2
	CombatFX.air_ring(global_position + Vector2(0, 2), Color(1.0, 0.85, 0.45) if third else Color(0.55, 0.85, 1.0), third)
	if third:
		CombatFX.burst(global_position + Vector2(0, -16), Color(1.0, 0.8, 0.4), 22, 80.0, 30.0, 0.6)
		AudioManager.play_sfx(&"triple_jump", 0.05)
	else:
		AudioManager.play_sfx(&"double_jump", 0.08)
	# сальто вокруг пояса
	if _spin_tw:
		_spin_tw.kill()
	visual_root.rotation = 0.0
	_spin_tw = create_tween()
	_spin_tw.tween_property(visual_root, "rotation", TAU * facing, 0.32 if not third else 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_spin_tw.tween_callback(func() -> void: visual_root.rotation = 0.0)


func _sync_air_jumps() -> void:
	movement.extra_air_jumps = stats.extra_air_jumps


## ПКМ: окно парирования. Если кнопка удерживается и дальше — переходит в блок.
func _try_parry() -> void:
	if not parry.can_start():
		return
	if _start_action(S.PARRY, &"parry"):
		parry.start()


## Вспышка парирования: золотая при успехе, серая при промахе.
func parry_flash(success: bool) -> void:
	var tw := create_tween()
	anim.modulate = Color(2.2, 1.8, 0.8) if success else Color(0.6, 0.6, 0.7)
	tw.tween_property(anim, "modulate", Color.WHITE, 0.25 if success else 0.35)


func _try_cast(slot: int) -> void:
	var problem := magic.cast_problem(slot)
	if problem != "":
		GameEvents.message(problem)
		AudioManager.play_sfx(&"formula_fail", 0.0, -8.0)
		return
	if not magic.can_cast(slot):
		return
	_cast_slot = slot
	var aim := get_aim_direction()
	if absf(aim.x) > 0.05:
		_apply_facing(signf(aim.x))
	if _start_action(S.CAST, &"cast"):
		magic.begin_cast(slot)


## Блок закончен (отпущена ПКМ, кончилась выносливость, блок пробит).
func end_block() -> void:
	if states.is_state(S.BLOCK):
		states.force(S.IDLE)
		anim.play_anim(&"idle")


func block_flash() -> void:
	var tw := create_tween()
	anim.modulate = Color(1.6, 1.4, 1.1)
	tw.tween_property(anim, "modulate", Color.WHITE, 0.15)


## Отбрасывание при получении урона (вызывает PlayerCombat).
func take_knockback(kb: Vector2) -> void:
	movement.cancel()
	attack_hitbox.deactivate()
	velocity = kb
	if states.transition(S.HURT):
		anim.play_anim(&"hurt", true)


func _spawn_afterimage() -> void:
	var tex := anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
	if tex == null:
		return
	var g := Sprite2D.new()
	g.texture = tex
	g.offset = anim.offset
	g.flip_h = false
	g.global_position = anim.global_position
	g.scale = visual_root.scale
	g.modulate = Color(0.41, 0.75, 0.71, 0.5)
	g.z_index = -1
	get_parent().add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.22)
	tw.tween_callback(g.queue_free)


func _on_anim_event(event_name: StringName) -> void:
	match event_name:
		&"interact_contact":
			if is_instance_valid(_pending_interact) and _pending_interact.can_interact(self):
				_pending_interact.interact(self)
			_pending_interact = null
		&"attack_hit":
			combat.on_attack_hit()
		&"cast_release":
			magic.release_spell(_cast_slot)
	action_event.emit(event_name)


func _on_action_finished(base: StringName) -> void:
	if base == &"defeat":
		return
	if base == &"ledge_climb" and states.is_state(S.LEDGE_CLIMB):
		_finish_climb()
		return
	if base == &"land" and states.is_state(S.LAND):
		states.transition(S.IDLE)
		anim.play_anim(&"idle")
		return
	if states.is_state(S.ATTACK) and base in [&"attack", &"attack2", &"attack3"] and combat.combo_queued and combat.combo_step < combat.combo_length() and combat.can_attack():
		_try_attack(combat.combo_step + 1)
		return
	if states.is_state(S.ATTACK):
		combat.end_combo()
	if states.is_state(S.BLOCK):
		return  # поза блока держится до отпускания
	if base == &"parry" and states.is_state(S.PARRY):
		if is_on_floor() and GameState.is_action_pressed(&"block") and not parry.is_vulnerable() and stats.has_stamina(5.0):
			states.force(S.BLOCK)
			anim.play_anim(&"block", true)
			return
	if states.current in PlayerStateMachine.ACTIONS:
		_pending_interact = null
		movement.cancel()
		combat.combo_step = 0
		states.force(S.IDLE)
		anim.play_anim(&"idle")


func _on_health_changed(_current: float, _maximum: float, delta: float) -> void:
	if delta < 0.0 and not stats.is_defeated and fx.has_animation(&"hurt_flash"):
		fx.play(&"hurt_flash")


func _on_defeated() -> void:
	movement.cancel()
	interaction.clear()
	attack_hitbox.deactivate()
	states.transition(S.DEFEATED)
	anim.play_anim(&"defeat", true)
	velocity.x = 0.0
	CombatFX.hit_stop(0.25, 0.2)
	await get_tree().create_timer(1.6).timeout
	GameEvents.player_defeated.emit()


func _on_game_state_changed(_prev: GameState.State, current: GameState.State) -> void:
	if states.is_state(S.DEFEATED):
		return
	if current == GameState.State.DIALOGUE or current == GameState.State.CUTSCENE or current == GameState.State.ALCHEMY:
		velocity.x = 0.0
		movement.cancel()
		interaction.clear()
		attack_hitbox.deactivate()
		_pending_interact = null
		states.force(S.DIALOGUE)
		anim.play_anim(&"idle")
	elif states.is_state(S.DIALOGUE):
		states.force(S.DISABLED if not _control_enabled else S.IDLE)
		anim.play_anim(&"idle")
