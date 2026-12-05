class_name RoomManager
extends Node
## Переходы между комнатами подземелья: затемнение, смена комнаты в LevelContainer,
## перенос героя к точке входа, камера на героя, музыка комнаты, возврат управления.
## Герой живёт в PlayerContainer и между комнатами не пересоздаётся (характеристики сохраняются).
## Перезапуск после поражения — respawn(): Progress.on_player_death() очищает список побеждённых
## обычных противников, комната контрольной точки грузится заново. Боссы, сокращения, находки
## и изученные заклинания остаются (EnemyPersistenceSystem — Progress.killed / done).

signal room_entered(room: Room)

const FIRST_ROOM := "res://scenes/levels/level_01/room_01_shore.tscn"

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


## Перезапуск с последней контрольной точки: здоровье и эфир полные, прогресс сохранён.
func respawn() -> void:
	_busy = true
	await main.fade(1.0, 0.5)
	var path := Progress.checkpoint_room if Progress.checkpoint_room != "" else FIRST_ROOM
	var entrance := Progress.checkpoint_entrance if Progress.checkpoint_room != "" else &""
	var room: Room = (load(path) as PackedScene).instantiate()
	enter_room_node(room, entrance)
	var player: PlayerController = main.get_player()
	var marker := room.get_entrance(entrance)
	player.revive_at(marker.global_position if marker else Vector2.ZERO, float(marker.get_meta(&"face", 1.0)) if marker else 1.0)
	player.set_control_enabled(true)
	await get_tree().physics_frame
	await main.fade(0.0, 0.6)
	_busy = false


## Загрузка сохранения: комната и точная позиция героя.
func load_saved(scene_path: String, pos: Vector2) -> void:
	_busy = true
	await main.fade(1.0, 0.3)
	var room: Room = (load(scene_path) as PackedScene).instantiate()
	enter_room_node(room, &"")
	var player: PlayerController = main.get_player()
	if pos != Vector2.ZERO:
		player.revive_at(pos, 1.0)
	else:
		player.revive_at(player.global_position, 1.0)
	player.set_control_enabled(true)
	await get_tree().physics_frame
	await main.fade(0.0, 0.4)
	_busy = false


## Поставить готовый узел комнаты (старт игры, запуск комнаты через F6).
## Настройка «Атмосферные эффекты»: 0 — минимум (частиц мало, туман скрыт), 1 — средне, 2 — всё.
func apply_atmosphere(room: Node) -> void:
	var lvl := int(Settings.get_value(&"atmosphere", 2))
	var fx := room.get_node_or_null(^"AtmosphericEffects")
	if fx == null:
		return
	for c in fx.get_children():
		if c is CPUParticles2D:
			# у CPUParticles2D нет amount_ratio — масштабируем amount от исходного значения
			var p := c as CPUParticles2D
			if not p.has_meta(&"base_amount"):
				p.set_meta(&"base_amount", p.amount)
			var want := maxi(1, int(round(int(p.get_meta(&"base_amount")) * [0.25, 0.6, 1.0][clampi(lvl, 0, 2)])))
			if p.amount != want:
				p.amount = want
		elif c is CanvasItem and lvl == 0:
			(c as CanvasItem).visible = false


func enter_room_node(room: Room, entrance: StringName) -> void:
	Engine.time_scale = 1.0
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
	# этап 06: посещённые комнаты — в сохранение (мини-карта, реплики жителей, архив «Локации»)
	Progress.visit_room(room.room_id)
	if room.checkpoint_entrance != &"":
		Progress.set_checkpoint(room.scene_file_path, room.checkpoint_entrance)
	if room.music != &"":
		AudioManager.play_music(room.music)
	AudioManager.play_ambience(room.ambience)
	apply_atmosphere(room)
	GameState.change_state(GameState.State.GAMEPLAY)
	room_entered.emit(room)
