class_name RoomManager
extends Node
## Переходы между комнатами подземелья: затемнение, смена комнаты в LevelContainer,
## перенос героя к точке входа, камера на героя, возврат управления.
## Герой живёт в PlayerContainer и между комнатами не пересоздаётся.

signal room_entered(room: Room)

@export var fade_time := 0.25

var current_room: Room
var visited: Array[StringName] = []
var _busy := false

@onready var main: Node = get_parent()


## Перейти в комнату по пути сцены (вызывает RoomExit).
func change_room(scene_path: String, entrance: StringName) -> void:
	if _busy:
		return
	_busy = true
	var player: PlayerController = main.get_player()
	if player:
		player.set_control_enabled(false)
	await main.fade(1.0, fade_time)
	var room: Room = (load(scene_path) as PackedScene).instantiate()
	enter_room_node(room, entrance)
	await get_tree().physics_frame
	await main.fade(0.0, fade_time)
	if player:
		player.set_control_enabled(true)
	_busy = false


## Поставить готовый узел комнаты (старт игры, запуск комнаты через F6).
func enter_room_node(room: Room, entrance: StringName) -> void:
	main.add_level(room)
	current_room = room
	var cam := room.get_camera()
	if cam:
		cam.set_bounds(room.get_camera_rect())
	var marker := room.get_entrance(entrance)
	var pos: Vector2 = marker.global_position if marker else Vector2.ZERO
	var face := float(marker.get_meta(&"face", 1.0)) if marker else 1.0
	var player: PlayerController = main.get_player()
	if player == null:
		player = main.spawn_player(pos)
	if player:
		player.place_at(pos, face)
		if cam:
			cam.follow(player)
			if room.fixed_camera:
				cam.enter_fixed()
	if room.room_id not in visited:
		visited.append(room.room_id)
	GameState.change_state(GameState.State.GAMEPLAY)
	room_entered.emit(room)
