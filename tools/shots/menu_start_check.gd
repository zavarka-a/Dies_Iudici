extends SceneTree
## Проверка главного меню: «Начать игру» загружает main.tscn с героем в R01.
func _initialize() -> void:
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await create_timer(1.5).timeout
	var menu := current_scene
	(menu._buttons.get_child(0) as Button).pressed.emit()
	await create_timer(2.5).timeout
	var ok := current_scene != null and current_scene.scene_file_path == "res://scenes/main.tscn"
	var p = current_scene.get_player() if ok else null
	print("MENU START ", "OK" if ok and p != null else "FAIL", " scene=", current_scene.scene_file_path if current_scene else "null", " player=", p)
	quit(0 if ok and p != null else 1)
