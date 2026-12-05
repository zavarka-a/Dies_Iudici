extends SceneTree
## Снимок экрана сцены: godot --path . --script res://tools/shots/shot_scene.gd -- <scene.tscn> <out.png> [секунд]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	change_scene_to_file(a[0])
	await create_timer(float(a[2]) if a.size() > 2 else 2.5).timeout
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(a[1])
	print("SHOT ", a[1])
	quit()
