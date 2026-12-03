class_name RoomExit
extends Area2D
## Выход из комнаты: герой зашёл в область — RoomManager грузит target_room
## и ставит героя в её RoomEntrances/<target_entrance>.

## Сцена комнаты назначения.
@export_file("*.tscn") var target_room := ""
## Имя Marker2D в RoomEntrances комнаты назначения.
@export var target_entrance: StringName = &""
## Выключенный выход не срабатывает (например, за закрытой дверью).
@export var enabled := true


func _init() -> void:
	collision_layer = 0
	collision_mask = 1 << 1  # слой 2: Player
	monitorable = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if not enabled or target_room == "" or not body.is_in_group(&"player"):
		return
	var main := get_tree().get_first_node_in_group(&"main")
	if main and main.get(&"room_manager"):
		main.room_manager.change_room(target_room, target_entrance)
