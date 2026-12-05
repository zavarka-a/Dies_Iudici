extends SceneTree
## Снимок героя с каждым оружием (в покое и в замахе) — проверка, что клинок смотрит вперёд.
func _initialize() -> void:
	_run.call_deferred()
func frames(n: int) -> void:
	for i in n:
		await process_frame
func _run() -> void:
	var progress := root.get_node("Progress")
	progress.reset()
	progress.mark_done("intro")
	change_scene_to_file("res://scenes/main.tscn")
	await frames(40)
	var main := current_scene
	var p: Node2D = main.get_player()
	var out := ProjectSettings.globalize_path("user://weapon_shots/")
	DirAccess.make_dir_recursive_absolute(out)
	for w in [&"wanderer_dagger", &"knight_sword", &"long_spear"]:
		progress.add_item(w)
		progress.equip(w)
		await frames(20)
		root.get_viewport().get_texture().get_image().save_png(out + String(w) + "_idle.png")
		p.call(&"_try_attack", 1)
		await frames(6)
		root.get_viewport().get_texture().get_image().save_png(out + String(w) + "_attack.png")
		await frames(40)
	print("SHOTS ", out)
	quit(0)
