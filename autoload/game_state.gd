extends Node
## Глобальное состояние игры и контексты ввода (autoload "GameState").
##
## Любой код, читающий ввод, спрашивает GameState, разрешено ли действие
## в текущем состоянии. Так Space в диалоге листает реплику, а не делает уклонение.
##
##   if GameState.is_action_just_pressed("dodge"): ...
##   var dir := GameState.get_move_vector()

signal state_changed(previous: State, current: State)

enum State {
	MAIN_MENU,
	GAMEPLAY,
	DIALOGUE,
	CUTSCENE,
	ALCHEMY,
	INVENTORY,
	PAUSED,
	LEVEL_COMPLETE,
}

## Контексты ввода: какое действие в каком состоянии доступно.
const GAMEPLAY_ACTIONS: Array[StringName] = [
	&"move_up", &"move_down", &"move_left", &"move_right",
	&"attack", &"block", &"dodge", &"interact",
	&"spell_1", &"spell_2", &"spell_3", &"spell_4",
	&"inventory", &"codex", &"pause",
]
const DIALOGUE_ACTIONS: Array[StringName] = [
	&"dialogue_next", &"dialogue_skip", &"dialogue_history", &"dialogue_auto", &"pause",
]
const MENU_ACTIONS: Array[StringName] = [&"inventory", &"codex", &"pause"]
## Работают всегда.
const GLOBAL_ACTIONS: Array[StringName] = [&"toggle_fullscreen"]

const CONTEXTS := {
	State.MAIN_MENU: [],
	State.GAMEPLAY: GAMEPLAY_ACTIONS,
	State.DIALOGUE: DIALOGUE_ACTIONS,
	State.CUTSCENE: [&"dialogue_skip", &"pause"],
	State.ALCHEMY: MENU_ACTIONS,
	State.INVENTORY: MENU_ACTIONS,
	State.PAUSED: [&"pause"],
	State.LEVEL_COMPLETE: [&"dialogue_next"],
}

var current: State = State.GAMEPLAY
var _previous: State = State.GAMEPLAY

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func change_state(new_state: State) -> void:
	if new_state == current:
		return
	_previous = current
	current = new_state
	get_tree().paused = new_state == State.PAUSED
	state_changed.emit(_previous, current)


## Вернуться в предыдущее состояние (закрыли паузу, инвентарь, диалог).
func restore_previous() -> void:
	change_state(_previous)


func is_state(s: State) -> bool:
	return current == s


func state_name(s: State = current) -> String:
	return State.keys()[s]


## Управление персонажем разрешено только в GAMEPLAY.
func can_control_player() -> bool:
	return current == State.GAMEPLAY


func is_action_allowed(action: StringName) -> bool:
	return action in GLOBAL_ACTIONS or action in CONTEXTS.get(current, [])


func is_action_pressed(action: StringName) -> bool:
	return is_action_allowed(action) and Input.is_action_pressed(action)


func is_action_just_pressed(action: StringName) -> bool:
	return is_action_allowed(action) and Input.is_action_just_pressed(action)


func is_action_just_released(action: StringName) -> bool:
	return is_action_allowed(action) and Input.is_action_just_released(action)


## Для обработчиков _unhandled_input(event).
func event_is_action_pressed(event: InputEvent, action: StringName) -> bool:
	return is_action_allowed(action) and event.is_action_pressed(action)


## Вектор движения; в любом состоянии, кроме GAMEPLAY, нулевой.
func get_move_vector() -> Vector2:
	if not can_control_player():
		return Vector2.ZERO
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
