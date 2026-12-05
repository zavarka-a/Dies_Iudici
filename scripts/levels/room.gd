class_name Room
extends Node2D
## Базовая комната подземелья (scenes/levels/room_base.tscn). Комнаты собираются из модулей:
## TileMapLayer рельефа, параллакс-слои, декор, интерактивные объекты, точки входа и выходы.
##
## Структура (имена узлов важны для RoomManager):
##   CameraBounds (ReferenceRect)  — границы камеры комнаты
##   SpawnPoints/Default (Marker2D) — точка появления при запуске комнаты отдельно
##   RoomEntrances/<id> (Marker2D) — куда ставится герой, пришедший через выход с этим id
##   RoomExits/<…> (RoomExit)      — триггеры перехода в другую комнату

## Уникальный идентификатор комнаты (для карты, сохранений, RoomManager).
@export var room_id: StringName = &"room"
@export var display_name := ""
## Цвет «ночи» комнаты (CanvasModulate): холодный рассеянный свет.
@export var ambient_color := Color(0.55, 0.62, 0.70)
## Неподвижный кадр вместо следования (маленькие сюжетные комнаты).
@export var fixed_camera := false
## Музыка и эмбиент комнаты (AudioManager).
@export var music: StringName = &""
@export var ambience: StringName = &""
## Вход в комнату обновляет контрольную точку (маркер RoomEntrances/<имя>); пусто — нет.
@export var checkpoint_entrance: StringName = &""

@onready var camera_bounds: Control = $CameraBounds
@onready var spawn_points: Node2D = $SpawnPoints
@onready var entrances: Node2D = $RoomEntrances
@onready var exits: Node2D = $RoomExits

const MAIN_SCENE := "res://scenes/main.tscn"


func _ready() -> void:
	var modulate_node := get_node_or_null(^"Lighting/Ambient") as CanvasModulate
	if modulate_node:
		modulate_node.color = ambient_color
	if get_tree().get_first_node_in_group(&"main") == null:
		# комнату запустили отдельно (F6): поднимаем main и встаём в него сами
		_boot_inside_main.call_deferred()


func _boot_inside_main() -> void:
	var main: Node = load(MAIN_SCENE).instantiate()
	main.skip_start_level = true
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	main.room_manager.enter_room_node(self, &"")


func get_camera_rect() -> Rect2:
	return Rect2(camera_bounds.position, camera_bounds.size)


## Точка входа: сначала RoomEntrances/<id>, затем SpawnPoints/Default.
func get_entrance(id: StringName) -> Marker2D:
	if id != &"" and entrances.has_node(NodePath(String(id))):
		return entrances.get_node(NodePath(String(id)))
	if spawn_points.has_node(^"Default"):
		return spawn_points.get_node(^"Default")
	return spawn_points.get_child(0) if spawn_points.get_child_count() > 0 else null


func get_camera() -> GameCamera:
	return get_node_or_null(^"GameCamera") as GameCamera
