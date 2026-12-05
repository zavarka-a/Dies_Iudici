extends SceneTree
## Скриншоты комнат этапа 05 (нужно окно): godot --path . --script res://tools/dev/shots_stage05.gd
## Пишет PNG в user://stage05_shots/.

const LEVEL_DIR := "res://scenes/levels/level_01/"
const SHOTS := [
	["room_06_library", "from_cavern", Vector2(0, 0)], ["room_12_barracks", "from_hall", Vector2(0, 0)],
	["room_12_barracks", "from_chasm", Vector2(0, 0)], ["room_13_armory", "from_barracks", Vector2(0, 0)],
	["room_14_chasm", "from_barracks", Vector2(0, 0)], ["room_14_chasm", "from_catacombs", Vector2(0, 0)],
	["room_15_mirror_hall", "from_chasm", Vector2(0, 0)], ["room_16_catacombs", "from_chasm", Vector2(0, 0)],
	["room_17_trial", "from_chasm", Vector2(0, 0)], ["room_18_sky_vault", "from_chasm", Vector2(0, 0)],
	["room_19_mage_sanctum", "from_catacombs", Vector2(0, 0)], ["room_08_sanctuary", "from_mirror", Vector2(0, 0)],
	["room_09_boss", "from_sanctuary", Vector2(0, 0)],
]


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var progress := root.get_node("Progress")
	progress.reset()
	progress.mark_done("intro")
	DirAccess.make_dir_recursive_absolute("user://stage05_shots")
	change_scene_to_file("res://scenes/main.tscn")
	await frames(30)
	var main := current_scene
	for s in SHOTS:
		main.room_manager.change_room(LEVEL_DIR + s[0] + ".tscn", StringName(s[1]))
		await frames(90)
		var img := root.get_texture().get_image()
		var p := "user://stage05_shots/%s_%s.png" % [s[0], s[1]]
		img.save_png(p)
		print("shot ", ProjectSettings.globalize_path(p))
	# босс: вторая фаза и столбы
	var player: Node2D = main.get_player()
	var arena: Node = main.room_manager.current_room.get_node("Objects/BossArena")
	var boss: Node2D = arena.get_node("Custos")
	player.global_position = Vector2(200, 240)
	arena.call(&"_intro")
	await frames(600)
	var img2 := root.get_texture().get_image()
	img2.save_png("user://stage05_shots/boss_fight.png")
	boss.receive_hit({"damage": 210.0, "kind": &"melee", "source": player, "position": boss.global_position})
	await frames(200)
	boss.call(&"_cast_pillars")
	await frames(70)
	root.get_texture().get_image().save_png("user://stage05_shots/boss_phase2_pillars.png")
	await frames(40)
	root.get_texture().get_image().save_png("user://stage05_shots/boss_phase2_pillars_b.png")
	print("shots done ", ProjectSettings.globalize_path("user://stage05_shots"))
	quit(0)
