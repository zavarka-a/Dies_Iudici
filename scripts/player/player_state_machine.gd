class_name PlayerStateMachine
extends Node
## Состояния героя и разрешённые переходы. Логика состояний — в PlayerController;
## здесь только «можно ли перейти» и сигнал о смене.

signal state_changed(previous: State, current: State)

enum State { IDLE, MOVE, ATTACK, DODGE, CAST, HURT, INTERACT, DIALOGUE, DISABLED, DEFEATED }

## Короткие действия, после которых герой возвращается в IDLE.
const ACTIONS: Array[State] = [State.ATTACK, State.DODGE, State.CAST, State.HURT, State.INTERACT]
## «Внешние» блокировки: из них выходят только явным восстановлением управления.
const LOCKS: Array[State] = [State.DIALOGUE, State.DISABLED]

var current: State = State.IDLE


func can_transition(to: State) -> bool:
	if to == current:
		return false
	if current == State.DEFEATED:
		return false  # выход только через revive() → force()
	match to:
		State.DEFEATED, State.DISABLED, State.DIALOGUE:
			return true  # из любого обычного состояния
		State.HURT:
			return not (current in LOCKS)
		State.IDLE:
			return true
		State.MOVE:
			return current == State.IDLE
		State.INTERACT, State.ATTACK, State.CAST, State.DODGE:
			return current == State.IDLE or current == State.MOVE
	return false


func transition(to: State) -> bool:
	if not can_transition(to):
		return false
	force(to)
	return true


## Без проверок (восстановление после поражения, отладка).
func force(to: State) -> void:
	var prev := current
	current = to
	state_changed.emit(prev, to)


func is_state(s: State) -> bool:
	return current == s


func can_move() -> bool:
	return current == State.IDLE or current == State.MOVE


func is_locked() -> bool:
	return current in LOCKS or current == State.DEFEATED


func state_name(s: State = current) -> String:
	return State.keys()[s]
