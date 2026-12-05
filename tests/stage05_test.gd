extends SceneTree
## Тест этапа 05 (работает и в --headless):
##   godot --headless --path . --script res://tests/stage05_test.gd
## 1. Граф комнат: каждый выход ведёт в существующую комнату и существующий вход; все комнаты
##    достижимы от берега.
## 2. Шифры: каждая страница гримуара расшифровывается своим ключом в свой ответ.
## 3. Размещение предметов §26: каждый предмет лежит в той комнате, где его требует ТЗ.
## 4. Живая игра (main.tscn): парирование, огненный шар, механизм, фазы и столбы босса, опыт, золото.
## Автолоады берутся через root.get_node: в режиме --script их имена неизвестны при компиляции.

const LEVEL_DIR := "res://scenes/levels/level_01/"
const ROOMS := [
	"room_01_shore", "room_02_entrance", "room_03_first_fight", "room_04_secret", "room_05_cavern",
	"room_06_library", "room_07_hall_of_echoes", "room_08_sanctuary", "room_09_boss", "room_10_forest",
	"room_11_outskirts", "room_12_barracks", "room_13_armory", "room_14_chasm", "room_15_mirror_hall",
	"room_16_catacombs", "room_17_trial", "room_18_sky_vault", "room_19_mage_sanctum",
	"room_20_hidden_altar",
]
## §26: предмет -> комната, где он должен лежать.
const PLACEMENT := {
	"novice_grimoire": "room_06_library", "knight_sword": "room_13_armory", "warrior_set": "room_12_barracks",
	"mage_set": "room_19_mage_sanctum", "breath_amulet": "room_17_trial", "third_sky_ring": "room_18_sky_vault",
	"long_spear": "room_13_armory", "page_ignis": "room_06_library", "page_resilio": "room_15_mirror_hall",
	"page_noctis": "room_04_secret",
}

var fails := 0
var live_done := false
var progress: Node
var events: Node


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
	events = root.get_node("GameEvents")
	_test_graph()
	_test_pages()
	_test_placement()
	await _test_live()
	check("живая часть теста дошла до конца (без ошибок скрипта)", live_done)
	print("STAGE05 ", "OK" if fails == 0 else "FAILED %d" % fails)
	quit(0 if fails == 0 else 1)


# ---------------------------------------------------------------- 1. граф комнат

func _is(n: Object, cls: String) -> bool:
	var sc: Script = n.get_script() if n else null
	while sc:
		if sc.get_global_name() == StringName(cls):
			return true
		sc = sc.get_base_script()
	return false


func _all_nodes(n: Node, out: Array) -> Array:
	out.append(n)
	for c in n.get_children():
		_all_nodes(c, out)
	return out


func _test_graph() -> void:
	var entrances := {}   # room_id -> [имена входов]
	var edges := {}       # room_id -> [room_id]
	var bad: Array[String] = []
	var scenes := {}
	for id in ROOMS:
		var path: String = LEVEL_DIR + id + ".tscn"
		if not ResourceLoader.exists(path):
			bad.append("нет сцены " + id)
			continue
		var r: Node = (load(path) as PackedScene).instantiate()
		scenes[id] = r
		var names := []
		for m in r.get_node("RoomEntrances").get_children():
			names.append(String(m.name))
		entrances[id] = names
	for id in scenes:
		var r: Node = scenes[id]
		edges[id] = []
		for e in r.get_node("RoomExits").get_children():
			var target: String = e.get(&"target_room")
			var tid := target.get_file().get_basename()
			if not entrances.has(tid):
				bad.append("%s/%s → нет комнаты %s" % [id, e.name, tid])
				continue
			var ent := String(e.get(&"target_entrance"))
			if ent != "" and ent not in entrances[tid]:
				bad.append("%s/%s → в %s нет входа %s" % [id, e.name, tid, ent])
			edges[id].append(tid)
	check("все 20 комнат собраны", scenes.size() == ROOMS.size(), "%d" % scenes.size())
	check("каждый выход ведёт в существующий вход", bad.is_empty(), ", ".join(bad))
	# достижимость от берега
	var seen := {"room_01_shore": true}
	var queue := ["room_01_shore"]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		for nxt in edges.get(cur, []):
			if not seen.has(nxt):
				seen[nxt] = true
				queue.append(nxt)
	var missing := ROOMS.filter(func(x: String) -> bool: return not seen.has(x))
	check("все комнаты достижимы от берега", missing.is_empty(), ", ".join(missing))
	# механизмы ссылаются на существующие цели, у сокращений есть тело
	var mech_bad := []
	for id in scenes:
		for n in _all_nodes(scenes[id], []):
			if _is(n, "SpellMechanism"):
				for p in n.targets:
					if n.get_node_or_null(p) == null:
						mech_bad.append("%s/%s" % [id, n.name])
			if _is(n, "ShortcutDoor") and n.get_node_or_null(^"Body") == null:
				mech_bad.append("%s/%s без Body" % [id, n.name])
	check("механизмы и двери собраны верно", mech_bad.is_empty(), ", ".join(mech_bad))
	for r in scenes.values():
		r.free()


# ---------------------------------------------------------------- 2. шифры

func _test_pages() -> void:
	for page in progress.all_pages():
		var c: RefCounted = page.cipher()
		var dec: String = String(c.call(&"decode", page.cipher_title, page.key_word if c.get(&"key_kind") == &"word" else page.key)).replace(" ", "")
		check("страница %s: %s → %s" % [page.id, page.cipher_title, page.answer], dec == page.answer.replace(" ", ""), dec)
		check("страница %s: заклинание существует" % page.id, progress.get_spell(page.spell_id) != null)


# ---------------------------------------------------------------- 3. размещение предметов

func _test_placement() -> void:
	var found := {}  # id -> room_id
	for id in ROOMS:
		var r: Node = (load(LEVEL_DIR + id + ".tscn") as PackedScene).instantiate()
		for n in _all_nodes(r, []):
			for prop in [&"loot", &"reward"]:
				if prop in n and n.get(prop) is Dictionary:
					for k in n.get(prop):
						found[String(k)] = id
			if &"page_id" in n and String(n.get(&"page_id")) != "":
				found[String(n.get(&"page_id"))] = id
		r.free()
	for item in PLACEMENT:
		check("§26: %s в %s" % [item, PLACEMENT[item]], found.get(item, "") == PLACEMENT[item], found.get(item, "нигде"))
	check("старый нож убран из игры", not found.has("old_blade"))


# ---------------------------------------------------------------- 4. живая игра

func _test_live() -> void:
	progress.reset()
	progress.mark_done("intro")
	change_scene_to_file("res://scenes/main.tscn")
	await frames(30)
	var main := current_scene
	var player: Node2D = main.get_player()
	check("герой появился в комнате 01", player != null)
	if player == null:
		return
	check("старт: кинжал в руке", progress.equipped_item(&"weapon") != null and progress.equipped_item(&"weapon").id == &"wanderer_dagger")
	# --- парирование
	var foe := Node2D.new()
	player.get_parent().add_child(foe)
	foe.global_position = player.global_position + Vector2(player.facing * 30.0, 0)
	var hp0: float = player.stats.current_health
	var got := [false]
	events.parried.connect(func(_t: Node) -> void: got[0] = true, CONNECT_ONE_SHOT)
	player.parry.start()
	var blocked: bool = not player.combat.receive_hit({"damage": 20.0, "kind": &"melee", "source": foe, "parryable": true, "position": foe.global_position})
	check("парирование: удар отбит без урона", blocked and is_equal_approx(player.stats.current_health, hp0), "hp %s → %s" % [hp0, player.stats.current_health])
	check("парирование: событие parried", got[0])
	await frames(40)
	player.combat.receive_hit({"damage": 20.0, "kind": &"melee", "source": foe, "position": foe.global_position})
	check("без парирования удар проходит", player.stats.current_health < hp0)
	foe.queue_free()
	# --- гримуар и огненный шар
	var lvl0: int = progress.level
	progress.add_item(&"novice_grimoire")
	progress.add_item(&"page_ignis")
	check("неверный ответ не принимается", not progress.solve_page(&"page_ignis", "ILUHEDOO"))
	check("FIREBALL расшифрован", progress.solve_page(&"page_ignis", "fireball") and progress.is_learned(&"fireball"))
	progress.assign_slot(0, &"fireball")
	player.stats.restore_aether(999.0)
	await frames(5)
	var world: Node = player.get_parent().get_parent()
	var before := world.get_children().filter(func(n: Node) -> bool: return _is(n, "Fireball")).size()
	player.magic.release_spell(0)
	await frames(2)
	var after := world.get_children().filter(func(n: Node) -> bool: return _is(n, "Fireball")).size()
	check("F: огненный шар вылетел", after == before + 1, "%d → %d" % [before, after])
	check("опыт за расшифровку", progress.xp > 0 or progress.level > lvl0, "xp %d" % progress.xp)
	# --- механизм: огненный шар зажигает чашу
	var mech := load("res://scenes/levels/level_01/room_06_library.tscn").instantiate() as Node
	var braziers := _all_nodes(mech, []).filter(func(n: Node) -> bool: return _is(n, "SpellMechanism") and n.get(&"element") == &"fire").size()
	mech.free()
	check("в библиотеке две огненные чаши", braziers == 2, "%d" % braziers)
	# --- золото
	var g0: int = progress.gold
	progress.add_item(&"gold", 15)
	check("золото копится в мешочках", progress.gold == g0 + 15 and not progress.gold_pouches().is_empty())
	# --- босс: фазы и столбы
	var boss: Node2D = (load("res://scenes/bosses/custos.tscn") as PackedScene).instantiate()
	boss.set(&"arena_left", player.global_position.x - 300.0)
	boss.set(&"arena_right", player.global_position.x + 300.0)
	boss.set(&"floor_y", player.global_position.y)
	player.get_parent().add_child(boss)
	boss.global_position = player.global_position + Vector2(160, 0)
	await frames(2)
	check("Хранитель: 410 здоровья", is_equal_approx(boss.health.max_health, 410.0), "%s" % boss.health.max_health)
	boss.begin_fight()
	await frames(10)
	boss.receive_hit({"damage": 210.0, "kind": &"melee", "source": player, "position": boss.global_position})
	await frames(5)
	check("ниже 50% — вторая фаза", boss.phases.phase == 2)
	await frames(200)
	boss.call(&"_cast_pillars")
	await frames(5)
	var pillars := get_nodes_in_group(&"boss_fx").filter(func(n: Node) -> bool: return _is(n, "BluePillar"))
	check("столбы синего пламени: 2–3 во второй фазе", pillars.size() >= 2 and pillars.size() <= 3, "%d" % pillars.size())
	var px := []
	for p in pillars:
		px.append(int(p.global_position.x))
	check("столб встаёт под героем (читаемая угроза)", pillars.any(func(p: Node2D) -> bool: return absf(p.global_position.x - player.global_position.x) < 70.0), str(px))
	boss.queue_free()
	await frames(5)
	await _test_puzzles(main, player)
	await _test_planks(main, player)
	live_done = true


func _room_node(main: Node, id: String, entrance: StringName) -> Node:
	main.room_manager.change_room(LEVEL_DIR + id + ".tscn", entrance)
	for i in 240:
		await physics_frame
		var cur: Node = main.room_manager.current_room
		if cur and String(cur.get(&"room_id")) == id and root.get_node("GameState").is_state(1):
			break
	await frames(10)
	return main.room_manager.current_room


func _shoot(player: Node2D, scene: String, from: Vector2, toward: Vector2, speed: float, life: float) -> void:
	var p: Node2D = (load(scene) as PackedScene).instantiate()
	p.set(&"direction", (toward - from).normalized())
	p.set(&"speed", speed)
	p.set(&"lifetime", life)
	p.set(&"source", player)
	player.get_parent().get_parent().add_child(p)
	p.global_position = from


## Головоломки решаются заклинаниями: чаши библиотеки и кристалл за стенкой в зале отражений.
func _test_puzzles(main: Node, player: Node2D) -> void:
	var lib: Node = await _room_node(main, "room_06_library", &"from_cavern")
	check("комната: библиотека", lib != null and String(lib.get(&"room_id")) == "room_06_library")
	if lib == null:
		return
	var gate: Node = lib.get_node("Objects/FireGate")
	var a: Node2D = lib.get_node("Objects/Interactables/BrazierA")
	var b: Node2D = lib.get_node("Objects/Interactables/BrazierB")
	_shoot(player, "res://scenes/spells/fireball.tscn", a.global_position + Vector2(-90, -16), a.global_position + Vector2(0, -16), 230.0, 1.6)
	_shoot(player, "res://scenes/spells/fireball.tscn", b.global_position + Vector2(-60, 40), b.global_position + Vector2(0, -16), 230.0, 1.6)
	await frames(60)
	check("огненный шар зажигает обе чаши", a.get(&"is_active") and b.get(&"is_active"))
	check("решётка библиотеки открылась", gate.get(&"is_open"))
	# зал отражений: кристалл за стенкой — прямой выстрел не проходит, рикошет — проходит
	var hall: Node = await _room_node(main, "room_15_mirror_hall", &"from_chasm")
	check("комната: зал отражений", hall != null and String(hall.get(&"room_id")) == "room_15_mirror_hall")
	if hall == null:
		return
	var crystal: Node2D = hall.get_node("Objects/Interactables/Crystal")
	var mgate: Node = hall.get_node("Objects/MirrorGate")
	var target := crystal.global_position + Vector2(0, -16)
	var husk := hall.get_node_or_null("Objects/HallHusk")
	if husk:
		husk.free()  # чтобы снаряды не гасли о противника
	_shoot(player, "res://scenes/spells/fireball.tscn", Vector2(400, 250), target, 230.0, 1.6)
	_shoot(player, "res://scenes/spells/ricochet_orb.tscn", Vector2(400, 250), target, 190.0, 3.5)  # прямо: в стенку
	await frames(240)  # сфера живёт 3.5 с и успевает отскочить трижды
	check("прямой выстрел кристалл не достаёт", not crystal.get(&"is_active"))
	# через свод (y = 32) и правую стену (x = 736): цель отражена дважды
	var mirrored := Vector2(2.0 * 736.0 - target.x, 2.0 * 32.0 - target.y)
	_shoot(player, "res://scenes/spells/ricochet_orb.tscn", Vector2(400, 250), mirrored, 190.0, 3.5)
	await frames(240)
	check("рикошет от свода и стены зажигает кристалл", crystal.get(&"is_active"))
	check("решётка к часовне открылась", mgate.get(&"is_open"))


## Настилы пропасти: не проваливаемся, спуск по Ctrl, сфера отскакивает от доски снизу.
func _test_planks(main: Node, player: Node2D) -> void:
	var chasm: Node = await _room_node(main, "room_14_chasm", &"from_barracks")
	check("комната: пропасть", chasm != null and String(chasm.get(&"room_id")) == "room_14_chasm")
	if chasm == null:
		return
	var body := player as CharacterBody2D
	# ноги на 2–5 px внутри доски (вершина прыжка снизу) — раньше герой проваливался
	var held := 0
	for depth in [2.0, 5.0]:
		body.global_position = Vector2(216, 304.0 + depth)
		body.velocity = Vector2.ZERO
		await frames(40)
		if body.is_on_floor() and absf(body.global_position.y - 304.0) < 1.0:
			held += 1
	check("герой с ногами внутри настила встаёт на него, а не проваливается", held == 2, "y %.1f" % body.global_position.y)
	# Ctrl (действие walk) на настиле — спуск вниз
	Input.action_press(&"walk")
	await frames(2)
	Input.action_release(&"walk")
	await frames(40)
	check("Ctrl на настиле: герой спрыгивает вниз", body.global_position.y > 330.0, "y %.1f" % body.global_position.y)
	# сфера рикошета снизу в настил: отскакивает вниз, а не пролетает
	var orb: Node2D = (load("res://scenes/spells/ricochet_orb.tscn") as PackedScene).instantiate()
	orb.set(&"direction", Vector2.UP)
	orb.set(&"source", player)
	player.get_parent().get_parent().add_child(orb)
	orb.global_position = Vector2(216, 370)
	await frames(30)
	var dir: Vector2 = orb.get(&"direction") if is_instance_valid(orb) else Vector2.ZERO
	var oy: float = orb.global_position.y if is_instance_valid(orb) else 0.0
	check("сфера рикошета отскакивает от настила", dir.y > 0.5 and oy > 312.0, "dir %s y %.1f" % [dir, oy])
	if is_instance_valid(orb):
		orb.queue_free()
