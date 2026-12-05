extends SceneTree
## Тест этапа 07 — скрытый босс первого уровня (работает в --headless):
##   godot --headless --path . --script res://tests/stage07_test.gd
## 1. Сборка: тайник в Арене испытаний (треснувшая стена + выход), Забытый алтарь с контрольной
##    точкой, ареной и Люцием; без обычных противников; сюжетные диалоги второго акта отключены.
## 2. Данные Люция: 13 атак, пороги фаз.
## 3. Живой бой (герой неуязвим на время теста): вход запускает представление, бой начинается,
##    на 50% — превращение во вторую фазу, после поражения — флаг, награды, запись архива,
##    решётка открыта; повторный вход в комнату не возвращает босса.

const LEVEL_DIR := "res://scenes/levels/level_01/"

var fails := 0
var live_done := false
var progress: Node


func check(name: String, cond: bool, info := "") -> void:
	print(("PASS  " if cond else "FAIL  ") + name + ("  (" + info + ")" if info != "" else ""))
	if not cond:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	progress = root.get_node("Progress")
	_test_build()
	_test_data()
	await _test_live()
	check("живая часть теста дошла до конца (без ошибок скрипта)", live_done)
	print("STAGE07 ", "OK" if fails == 0 else "FAILED %d" % fails)
	quit(0 if fails == 0 else 1)


func _test_build() -> void:
	var r17: Node = (load(LEVEL_DIR + "room_17_trial.tscn") as PackedScene).instantiate()
	var wall := r17.get_node_or_null(^"Objects/HiddenAltarWall")
	check("R17: треснувшая стена-тайник", wall != null and String(wall.get_script().resource_path).ends_with("breakable_wall.gd"))
	var ex := r17.get_node_or_null(^"RoomExits/ToHiddenAltar")
	check("R17: выход в Забытый алтарь", ex != null and String(ex.get(&"target_room")).ends_with("room_20_hidden_altar.tscn"))
	check("R17: точка входа from_altar", r17.get_node_or_null(^"RoomEntrances/from_altar") != null)
	r17.free()

	var r: Node = (load(LEVEL_DIR + "room_20_hidden_altar.tscn") as PackedScene).instantiate()
	check("R20: комната собрана", r != null and String(r.get(&"room_id")) == "room_20_hidden_altar")
	var arena := r.get_node_or_null(^"Objects/LuciusArena")
	check("R20: арена Люция", arena != null)
	check("R20: без сюжетных диалогов второго акта", arena != null and arena.get(&"story_dialogue") == false)
	var boss := r.get_node_or_null(^"Objects/LuciusArena/Lucius")
	check("R20: Люций на месте, данные подключены", boss != null and boss.get(&"data") != null)
	check("R20: контрольная точка перед ареной", r.get_node_or_null(^"Objects/Interactables/AltarShrine") != null)
	var enemies := r.find_children("*", "EnemyBase", true, false)
	check("R20: обычных противников нет", enemies.is_empty(), str(enemies.size()))
	var back := r.get_node_or_null(^"RoomExits/ToTrial")
	check("R20: выход обратно в Арену испытаний", back != null and String(back.get(&"target_entrance")) == "from_altar")
	r.free()

	var mm: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/minimap/level_01.json"))
	var info: Dictionary = mm.rooms.get("room_20_hidden_altar", {})
	check("мини-карта: Забытый алтарь — тайник (скрыт до находки)", bool(info.get("secret", false)))


func _test_data() -> void:
	var d: Resource = load("res://resources/bosses/lucius.tres")
	check("Люций: данные загружаются", d != null)
	var atk: Dictionary = d.get(&"attacks")
	check("Люций: 13 атак", atk.size() == 13, str(atk.size()))
	check("Люций: вторая фаза на 50%", is_equal_approx(float(d.get(&"phase2_threshold")), 0.5))


func _test_live() -> void:
	progress.reset()
	progress.mark_done("intro")
	change_scene_to_file("res://scenes/main.tscn")
	await frames(30)
	var main := current_scene
	main.room_manager.change_room(LEVEL_DIR + "room_20_hidden_altar.tscn", &"from_trial")
	var room: Node = null
	for i in 240:
		await physics_frame
		room = main.room_manager.current_room
		if room and String(room.get(&"room_id")) == "room_20_hidden_altar":
			break
	await frames(10)
	check("живая игра: вошли в Забытый алтарь", room != null and String(room.get(&"room_id")) == "room_20_hidden_altar")
	var player: CharacterBody2D = main.get_player()
	var boss: Node = room.get_node(^"Objects/LuciusArena/Lucius")
	var S: Dictionary = boss.get_script().get_script_constant_map()["S"]
	player.global_position = Vector2(280, 270)
	var started := false
	for i in 900:     # до 15 с: титул и вступление
		player.combat.set(&"_invuln", 99.0)
		await physics_frame
		if int(boss.get(&"state")) not in [int(S.DORMANT), int(S.INTRO)]:
			started = true
			break
	check("живая игра: представление → бой начался", started)
	var gate := room.get_node(^"Objects/ArenaGate")
	check("живая игра: решётка закрылась за героем", gate.get(&"is_open") == false)
	# первая фаза: босс атакует сам (несколько секунд реального боя)
	for i in 300:
		player.combat.set(&"_invuln", 99.0)
		await physics_frame
	var health: Node = boss.get_node(^"HealthComponent")
	var hurt := false
	for k in 30:   # удары через обычный обработчик попаданий (между атаками босс может уклоняться)
		if health.ratio() <= 0.5:
			break
		hurt = boss.receive_hit({"damage": float(health.get(&"max_health")) * 0.1, "position": boss.global_position}) or hurt
		for j in 6:
			player.combat.set(&"_invuln", 99.0)
			await physics_frame
	check("живая игра: удары героя проходят", hurt)
	var phase2 := false
	for i in 900:
		player.combat.set(&"_invuln", 99.0)
		await physics_frame
		if int(boss.get(&"phase")) == 2 and int(boss.get(&"state")) != int(S.TRANSFORM):
			phase2 = true
			break
	check("живая игра: превращение во вторую фазу", phase2, "phase %d" % int(boss.get(&"phase")))
	for i in 240:
		player.combat.set(&"_invuln", 99.0)
		await physics_frame
	for k in 60:
		if health.dead:
			break
		boss.receive_hit({"damage": float(health.get(&"current")) + 10.0, "position": boss.global_position})
		for j in 6:
			player.combat.set(&"_invuln", 99.0)
			await physics_frame
	var won := false
	for i in 900:
		player.combat.set(&"_invuln", 99.0)
		await physics_frame
		if progress.is_done("flag/lucius_defeated"):
			won = true
			break
	check("живая игра: победа засчитана (флаг lucius_defeated)", won)
	check("награда: Печать Апостола", progress.has(&"apostle_seal"))
	check("награда: Осколок ложного нимба", progress.has(&"false_halo_shard"))
	check("архив: запись о Люции", progress.archive.has(&"boss_lucius"))
	check("решётка открыта после победы", gate.get(&"is_open") == true)
	# повторный вход: босса нет, решётка открыта
	main.room_manager.change_room(LEVEL_DIR + "room_17_trial.tscn", &"from_altar")
	await frames(60)
	main.room_manager.change_room(LEVEL_DIR + "room_20_hidden_altar.tscn", &"from_trial")
	await frames(60)
	var again: Node = main.room_manager.current_room
	await frames(5)
	check("повторный вход: Люция нет", again.get_node_or_null(^"Objects/LuciusArena/Lucius") == null)
	live_done = true
