extends SceneTree
## Скриншоты жителей, книг и декора этапа 06 (нужно окно):
##   godot --path . --script res://tools/dev/shots_stage06.gd   → user://stage06_shots/

const LEVEL_DIR := "res://scenes/levels/level_01/"
const SHOTS := [
	["room_01_shore", "from_entrance", Vector2(870, 208)],
	["room_05_cavern", "from_fight", Vector2(200, 272)],
	["room_06_library", "from_cavern", Vector2(260, 208)],
	["room_12_barracks", "from_sanctuary", Vector2(90, 128)],
	["room_12_barracks", "from_hall", Vector2(200, 304)],
	["room_08_sanctuary", "from_barracks", Vector2(200, 272)],
	["room_19_mage_sanctum", "from_catacombs", Vector2(260, 192)],
]


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	var p := "user://stage06_shots/%s.png" % name
	root.get_texture().get_image().save_png(p)
	print("shot ", ProjectSettings.globalize_path(p))


func _run() -> void:
	var progress := root.get_node("Progress")
	progress.reset()
	progress.mark_done("intro")
	DirAccess.make_dir_recursive_absolute("user://stage06_shots")
	change_scene_to_file("res://scenes/main.tscn")
	await frames(30)
	var main := current_scene
	for s in SHOTS:
		main.room_manager.change_room(LEVEL_DIR + s[0] + ".tscn", StringName(s[1]))
		await frames(40)
		var player: Node2D = main.get_player()
		player.global_position = s[2]
		await frames(80)
		_shot("%s_%d" % [s[0], int(s[2].x)])
	# вис на уступе в нижнем коридоре
	main.room_manager.change_room(LEVEL_DIR + "room_03_first_fight.tscn", &"from_entrance")
	await frames(60)
	var hp: Node2D = main.get_player()
	hp.global_position = Vector2(425, 160)
	hp.set(&"velocity", Vector2(0, 40))
	Input.action_press(&"move_right")
	for i in 10:
		await physics_frame
	Input.action_release(&"move_right")
	await frames(20)
	_shot("ledge_hang")
	Input.action_press(&"jump")
	await frames(3)
	Input.action_release(&"jump")
	await frames(4)
	_shot("ledge_climb")
	await frames(40)
	# инвентарь-книга
	for w in [&"knight_sword", &"long_spear", &"warrior_set", &"third_sky_ring", &"novice_grimoire"]:
		progress.add_item(w)
	progress.add_item(&"bandage", 3)
	progress.add_item(&"mephirite", 5)
	progress.add_item(&"armory_key")
	progress.gold = 245
	progress.equip(&"knight_sword")
	progress.equip(&"warrior_set")
	progress.equip(&"third_sky_ring")
	await frames(10)
	var inv: Node = main.get_node("GameUILayer/MenuContainer/InventoryUi")
	inv.open()
	await frames(30)
	inv.set(&"_sel", &"long_spear")
	inv.call(&"_refresh")
	await frames(20)
	_shot("inventory")
	inv.close()
	await frames(10)
	# разговор с Эдгаром
	main.room_manager.change_room(LEVEL_DIR + "room_01_shore.tscn", &"from_entrance")
	await frames(40)
	var pl: Node2D = main.get_player()
	pl.global_position = Vector2(880, 208)
	await frames(30)
	var edgar: Node = main.room_manager.current_room.get_node("Objects/Interactables/Edgar")
	edgar.interact(pl)
	await frames(200)
	_shot("talk_edgar")
	quit(0)
