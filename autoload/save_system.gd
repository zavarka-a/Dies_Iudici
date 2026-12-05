extends Node
## Сохранение и загрузка (autoload "SaveSystem", этап 05). Один слот: user://save.json.
## В файл попадает весь Progress (уровень, опыт, золото, инвентарь, экипировка, заклинания,
## страницы, открытые двери и сокращения, контрольная точка, побеждённые противники и боссы,
## решённые головоломки, архив) плюс комната и позиция героя.
## Автосохранение — у святилища, после победы над боссом, при изучении заклинания и находке
## снаряжения. Во время боя с боссом и кат-сцен автосохранение откладывается.

const SAVE_PATH := "user://save.json"

## Загрузка, которую подхватит main.tscn при старте (из главного меню).
var pending_load: Dictionary = {}
var _auto_cooldown := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Progress.spell_learned.connect(func(_id: StringName) -> void: autosave("заклинание"))


func _process(delta: float) -> void:
	_auto_cooldown = maxf(_auto_cooldown - delta, 0.0)


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func _main() -> Node:
	return get_tree().get_first_node_in_group(&"main")


## Сохранить сейчас. Возвращает true при успехе.
func save_game(auto := false) -> bool:
	var main := _main()
	if main == null:
		return false
	var player: Node2D = main.get_player()
	var room: Node = main.room_manager.current_room
	if room == null or player == null:
		return false
	Progress.save_room = room.scene_file_path
	Progress.save_pos = player.global_position
	var d := Progress.to_dict()
	d["saved_at"] = Time.get_datetime_string_from_system(false, true)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Не удалось открыть файл сохранения: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(d, "\t"))
	f.close()
	GameEvents.game_saved.emit(auto)
	return true


## Автосохранение: только в обычной игре, не чаще раза в 3 с.
func autosave(_reason := "") -> void:
	if _auto_cooldown > 0.0 or not GameState.is_state(GameState.State.GAMEPLAY):
		return
	var main := _main()
	if main == null or main.get(&"boss_active"):
		return
	_auto_cooldown = 3.0
	save_game.call_deferred(true)


func read_save() -> Dictionary:
	if not has_save():
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return d if d is Dictionary else {}


## Краткая информация для меню: уровень, золото, время сохранения.
func describe() -> String:
	var d := read_save()
	if d.is_empty():
		return ""
	return "Ур. %d · %d зол. · %s" % [int(d.get("level", 1)), int(d.get("gold", 0)), String(d.get("saved_at", "")).replace("T", " ")]


## Загрузить сохранение: из главного меню — через смену сцены, в игре — на месте.
func load_game() -> bool:
	var d := read_save()
	if d.is_empty():
		return false
	var main := _main()
	if main == null:
		pending_load = d
		get_tree().change_scene_to_file("res://scenes/main.tscn")
		return true
	apply_loaded(d)
	return true


## Применить сохранение к уже запущенной игре (вызывает main при старте или пауза).
func apply_loaded(d: Dictionary) -> void:
	Progress.from_dict(d)
	var main := _main()
	var room_path: String = Progress.save_room if Progress.save_room != "" else main.room_manager.FIRST_ROOM
	main.room_manager.load_saved(room_path, Progress.save_pos)
