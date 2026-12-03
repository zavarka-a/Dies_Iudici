class_name PlayerController
extends CharacterBody2D
## Главный герой: ввод (через GameState), движение, направление взгляда,
## переключение анимаций, взаимодействие и блокировка управления.
##
##   player.set_control_enabled(false)   # заблокировать (кат-сцена, меню)
##   player.get_facing()                 # Vector2 из 4 направлений
##   player.get_aim_direction()          # направление на курсор (для боя этапа 03)

signal facing_changed(dir_name: StringName)
## Анимационное событие героя (attack_hit, cast_release, interact_contact…).
signal action_event(event_name: StringName)
signal interaction_target_changed(target: Interactable)

const S := PlayerStateMachine.State
const DIR_NAMES := {Vector2i.DOWN: &"down", Vector2i.UP: &"up", Vector2i.LEFT: &"left", Vector2i.RIGHT: &"right"}

## Стоимость тестового заклинания (этап 05 заменит настоящей системой).
@export var test_cast_cost := 10.0
## Порог скорости, ниже которого играет idle.
@export var walk_anim_threshold := 8.0

@onready var visual_root: Node2D = $VisualRoot
@onready var anim: PlayerAnimation = $VisualRoot/AnimatedSprite2D
@onready var interaction: PlayerInteraction = $InteractionArea
@onready var stats: PlayerStats = $Components/PlayerStats
@onready var states: PlayerStateMachine = $Components/PlayerStateMachine
@onready var movement: PlayerMovement = $Components/PlayerMovement
@onready var spell_origin: Marker2D = $Markers/SpellOrigin
@onready var interaction_origin: Marker2D = $Markers/InteractionOrigin
@onready var fx: AnimationPlayer = $AnimationPlayer

var facing := Vector2i.DOWN
var _control_enabled := true
var _pending_interact: Interactable


func _enter_tree() -> void:
	add_to_group(&"player")


func _ready() -> void:
	anim.animation_event.connect(_on_anim_event)
	anim.action_finished.connect(_on_action_finished)
	interaction.target_changed.connect(func(t: Interactable) -> void: interaction_target_changed.emit(t))
	stats.health_changed.connect(_on_health_changed)
	stats.defeated.connect(_on_defeated)
	GameState.state_changed.connect(_on_game_state_changed)
	_on_game_state_changed(GameState.current, GameState.current)
	anim.play_anim(&"idle", dir_name())


# ================================================================ публичный API

func set_control_enabled(enabled: bool) -> void:
	_control_enabled = enabled
	if not enabled:
		velocity = Vector2.ZERO
		movement.cancel()
		interaction.clear()
		states.transition(S.DISABLED)
		anim.play_anim(&"idle", dir_name())
	elif states.is_state(S.DISABLED):
		states.transition(S.IDLE)


func is_control_enabled() -> bool:
	return _control_enabled and not states.is_locked()


func get_facing() -> Vector2:
	return Vector2(facing)


func dir_name() -> StringName:
	return DIR_NAMES[facing]


## Повернуть героя (например, к собеседнику или к цели атаки).
func set_facing(dir: Vector2) -> void:
	if dir == Vector2.ZERO:
		return
	if absf(dir.x) >= absf(dir.y):
		_apply_facing(Vector2i(int(signf(dir.x)), 0))
	else:
		_apply_facing(Vector2i(0, int(signf(dir.y))))


## Направление от героя к курсору мыши (в координатах мира).
func get_aim_direction() -> Vector2:
	var v := get_global_mouse_position() - spell_origin.global_position
	return v.normalized() if v.length() > 1.0 else get_facing()


## Восстановление после поражения (будущие контрольные точки).
func revive_at(pos: Vector2) -> void:
	global_position = pos
	stats.revive()
	states.force(S.IDLE)
	_control_enabled = true
	anim.play_anim(&"idle", dir_name(), true)


# ================================================================ цикл

func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if is_control_enabled() and states.can_move():
		input = GameState.get_move_vector()
		_update_facing_from_input(input)
	if states.can_move() or states.is_state(S.DODGE):
		velocity = movement.step(velocity, input, delta)
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	if states.can_move():
		var moving := velocity.length() > walk_anim_threshold
		states.transition(S.MOVE if input != Vector2.ZERO else S.IDLE)
		anim.play_anim(&"walk" if moving else &"idle", dir_name())
		if is_control_enabled():
			interaction.update_target(get_facing())
			_read_actions()


func _read_actions() -> void:
	if GameState.is_action_just_pressed(&"interact") and interaction.target:
		_start_interact(interaction.target)
	elif GameState.is_action_just_pressed(&"attack"):
		_start_action(S.ATTACK, &"attack")
	elif GameState.is_action_just_pressed(&"dodge"):
		var dir := GameState.get_move_vector()
		if _start_action(S.DODGE, &"dodge"):
			movement.start_dodge(dir if dir != Vector2.ZERO else get_facing())
	else:
		for i in 4:
			if GameState.is_action_just_pressed(StringName("spell_%d" % (i + 1))):
				_try_cast(i)
				break


## Стабильный выбор 4-направления: на диагонали сохраняется текущее направление,
## если оно входит в диагональ, — нет мелькания между «вбок» и «вниз».
func _update_facing_from_input(input: Vector2) -> void:
	if input == Vector2.ZERO:
		return
	var hx := Vector2i(int(signf(input.x)), 0)
	var hy := Vector2i(0, int(signf(input.y)))
	var diagonal := absf(input.x) > 0.3 and absf(input.y) > 0.3
	if diagonal and (facing == hx or facing == hy):
		return
	_apply_facing(hx if absf(input.x) > absf(input.y) else hy)


func _apply_facing(f: Vector2i) -> void:
	if f == Vector2i.ZERO or f == facing:
		return
	facing = f
	interaction_origin.position = Vector2(f) * 12 + Vector2(0, -6)
	facing_changed.emit(dir_name())


# ================================================================ действия

func _start_action(state: PlayerStateMachine.State, base: StringName) -> bool:
	if not states.transition(state):
		return false
	anim.play_anim(base, dir_name(), true)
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
	if states.current in PlayerStateMachine.ACTIONS:
		_pending_interact = null
		states.transition(S.IDLE)
		anim.play_anim(&"idle", dir_name())


func _on_health_changed(_current: float, _maximum: float, delta: float) -> void:
	if delta < 0.0 and not stats.is_defeated:
		if fx.has_animation(&"hurt_flash"):
			fx.play(&"hurt_flash")
		if states.transition(S.HURT):
			movement.cancel()
			anim.play_anim(&"hurt", dir_name(), true)


func _on_defeated() -> void:
	movement.cancel()
	interaction.clear()
	states.transition(S.DEFEATED)
	anim.play_anim(&"defeat", dir_name(), true)


func _on_game_state_changed(_prev: GameState.State, current: GameState.State) -> void:
	if states.is_state(S.DEFEATED):
		return
	if current == GameState.State.DIALOGUE or current == GameState.State.CUTSCENE:
		velocity = Vector2.ZERO
		movement.cancel()
		interaction.clear()
		states.transition(S.DIALOGUE)
		anim.play_anim(&"idle", dir_name())
	elif states.is_state(S.DIALOGUE):
		states.transition(S.DISABLED if not _control_enabled else S.IDLE)
