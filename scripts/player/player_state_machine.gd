class_name PlayerStateMachine
extends Node
## Состояния героя (вид сбоку) и правила переходов. Не двигает героя сам:
## контроллер спрашивает can_transition / transition и решает, что делать.
##
## Этап 02 полностью: IDLE, WALK, RUN, JUMP, FALL, LAND, INTERACT, DISABLED, DIALOGUE.
## Заготовки для этапа 03: ATTACK, DODGE, CAST, HURT, DEFEATED (анимация + блокировка, без боя).

signal state_changed(previous: State, current: State)

enum State { IDLE, WALK, RUN, JUMP, FALL, LAND, INTERACT, ATTACK, DODGE, CAST, HURT, DIALOGUE, DISABLED, DEFEATED }

## Свободное движение: читается ввод, работает физика ходьбы и прыжка.
const FREE: Array[State] = [State.IDLE, State.WALK, State.RUN, State.JUMP, State.FALL, State.LAND]
const GROUNDED: Array[State] = [State.IDLE, State.WALK, State.RUN, State.LAND]
## Короткие действия: заканчиваются вместе с анимацией.
const ACTIONS: Array[State] = [State.INTERACT, State.ATTACK, State.DODGE, State.CAST, State.HURT]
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
		State.INTERACT, State.CAST:
			return current in GROUNDED
		State.ATTACK, State.DODGE:
			return current in FREE
	return false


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
