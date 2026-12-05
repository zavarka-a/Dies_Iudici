class_name PlayerStateMachine
extends Node
## Состояния героя (вид сбоку) и правила переходов. Не двигает героя сам:
## контроллер спрашивает can_transition / transition и решает, что делать.
##
## Этап 02 полностью: IDLE, WALK, RUN, JUMP, FALL, LAND, INTERACT, DISABLED, DIALOGUE.
## Бой: ATTACK, DODGE (на земле — уклонение, в воздухе — рывок), CAST, HURT, DEFEATED, BLOCK, PARRY.

signal state_changed(previous: State, current: State)

## Этап 06: LEDGE_HANG — вис на уступе (захват — переход в него), LEDGE_CLIMB — подтягивание.
## Отпускание уступа — переход в FALL.
enum State { IDLE, WALK, RUN, JUMP, FALL, LAND, INTERACT, ATTACK, DODGE, CAST, HURT, DIALOGUE, DISABLED, DEFEATED, BLOCK, PARRY, LEDGE_HANG, LEDGE_CLIMB }

## Свободное движение: читается ввод, работает физика ходьбы и прыжка.
const FREE: Array[State] = [State.IDLE, State.WALK, State.RUN, State.JUMP, State.FALL, State.LAND]
const GROUNDED: Array[State] = [State.IDLE, State.WALK, State.RUN, State.LAND]
## Короткие действия: заканчиваются вместе с анимацией.
const ACTIONS: Array[State] = [State.INTERACT, State.ATTACK, State.DODGE, State.CAST, State.HURT, State.BLOCK, State.PARRY]
## Блокировки: ввод игнорируется полностью.
const LOCKS: Array[State] = [State.DIALOGUE, State.DISABLED, State.DEFEATED]

var current: State = State.IDLE


func can_transition(to: State) -> bool:
	if to == current:
		return false
	if current == State.DEFEATED:
		return false  # выход только через force (воскрешение)
	match to:
		State.DEFEATED, State.DISABLED, State.DIALOGUE:
			return true
		State.HURT:
			return current not in LOCKS
		State.IDLE:
			return true
		State.WALK, State.RUN, State.JUMP, State.FALL, State.LAND:
			return current in FREE
		State.INTERACT, State.BLOCK:
			return current in GROUNDED
		State.CAST:
			return current in FREE
		State.ATTACK, State.DODGE:
			return current in FREE
		State.PARRY:
			return current in FREE or current == State.BLOCK
		State.LEDGE_HANG:
			return current in [State.JUMP, State.FALL, State.DODGE]
		State.LEDGE_CLIMB:
			return current == State.LEDGE_HANG
	return false


func is_on_ledge() -> bool:
	return current == State.LEDGE_HANG or current == State.LEDGE_CLIMB


func transition(to: State) -> bool:
	if not can_transition(to):
		return false
	_enter_state(to)
	return true


## Принудительно (воскрешение, загрузка комнаты).
func force(to: State) -> void:
	_enter_state(to)


func _enter_state(to: State) -> void:
	var prev := current
	current = to
	state_changed.emit(prev, to)


func is_state(s: State) -> bool:
	return current == s


func is_free() -> bool:
	return current in FREE


func is_grounded_state() -> bool:
	return current in GROUNDED


func is_locked() -> bool:
	return current in LOCKS


func state_name(s: State = current) -> String:
	return State.keys()[s]
