extends SceneTree
## Тест этапа 06 (работает и в --headless):
##   godot --headless --path . --script res://tests/stage06_test.gd
## 1. Данные: реплики NPC (все узлы существуют), 12 книг и записок лежат в своих комнатах,
##    четверо жителей стоят в своих комнатах, данные мини-карты совпадают с комнатами.
## 2. Сохранение: новые состояния (задание, книги, архив, статуи, флаги) переживают to_dict/from_dict;
##    старое сохранение без новых полей загружается.
## 3. Настройки: переназначение с конфликтом, сброс, подсказки берут текущую клавишу.
## 4. Живая игра: захват уступа и подъём, рывок останавливается о стену, мини-карта прячется
##    в заставке и в инвентаре, снятие кольца пересчитывает прыжки, задание Эдгара платит один раз.
## Автолоады берутся через root.get_node: в режиме --script их имена неизвестны при компиляции.

const LEVEL_DIR := "res://scenes/levels/level_01/"
const NPC_ROOMS := {"edgar": "room_01_shore", "mira": "room_05_cavern", "theophil": "room_06_library", "severin": "room_12_barracks"}
const BOOK_ROOMS := {
	"b1_forgotten_world": "room_06_library", "b2_crown_and_plague": "room_06_library", "b4_emireim_expedition": "room_06_library",
	"b7_mirrors_and_symbols": "room_06_library", "b8_eightieth_year": "room_06_library",
	"b3_watch_charter": "room_12_barracks", "b6_price_of_a_day": "room_12_barracks",
	"n1_unfinished_list": "room_12_barracks", "n2_unanswered_letter": "room_12_barracks",
	"b5_vessel_limits": "room_19_mage_sanctum", "n3_researcher_entry": "room_19_mage_sanctum", "n4_prayer": "room_08_sanctuary",
}

var fails := 0
var live_done := false
var progress: Node
var settings: Node
var WS: Script
var BOOKS: Script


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
	settings = root.get_node("Settings")
	WS = load("res://scripts/npc/world_state.gd")
	BOOKS = load("res://scripts/lore/lore_books.gd")
	_test_dialogue_data()
	_test_placement()
	_test_minimap_data()
	_test_save()
	_test_settings()
	await _test_live()
	check("живая часть теста дошла до конца (без ошибок скрипта)", live_done)
	print("STAGE06 ", "OK" if fails == 0 else "FAILED %d" % fails)
	quit(0 if fails == 0 else 1)


func _script_ends(n: Node, file: String) -> bool:
	var sc: Script = n.get_script()
	return sc != null and sc.resource_path.ends_with(file)


func _all_nodes(n: Node, out: Array) -> Array:
	out.append(n)
	for c in n.get_children():
		_all_nodes(c, out)
	return out


# ---------------------------------------------------------------- 1. данные

func _test_dialogue_data() -> void:
	for id in NPC_ROOMS:
		var d: Dictionary = load("res://data/dialogue/%s.json" % id).data
		var nodes: Dictionary = d.get("nodes", {})
		var bad := []
		for g in d.get("greetings", []):
			if not nodes.has(String(g.node)):
				bad.append("greeting→" + String(g.node))
		for t in d.get("topics", []):
			if t.has("node") and not String(t.node) in ["end", "topics"] and not nodes.has(String(t.node)):
				bad.append("topic→" + String(t.node))
		for nid in nodes:
			for ch in nodes[nid].get("choices", []):
				if ch.has("node") and not String(ch.node) in ["end", "topics"] and not nodes.has(String(ch.node)):
					bad.append("%s→%s" % [nid, ch.node])
		check("реплики %s: все переходы ведут в существующие узлы" % id, bad.is_empty(), ", ".join(bad))
	var sev: Dictionary = load("res://data/shops/severin.json").data
	var forbidden := []
	for e in sev.get("buy", []):
		var info: Dictionary = progress.ITEMS.get(StringName(e.id), {})
		if info.get("kind", "") == "key" or info.get("unique", false) or String(e.id).begins_with("page_"):
			forbidden.append(e.id)
	check("Северин не продаёт ключи, сюжетные предметы и страницы", forbidden.is_empty(), str(forbidden))


func _test_placement() -> void:
	var found_books := {}
	var found_npcs := {}
	for f in DirAccess.get_files_at(LEVEL_DIR):
		if not f.ends_with(".tscn"):
			continue
		var r: Node = (load(LEVEL_DIR + f) as PackedScene).instantiate()
		var rid := String(r.get(&"room_id"))
		for n in _all_nodes(r, []):
			if _script_ends(n, "lore_book.gd"):
				found_books[String(n.get(&"book_id"))] = rid
			elif _script_ends(n, "npc.gd"):
				found_npcs[String(n.get(&"npc_id"))] = rid
		r.free()
	for b in BOOK_ROOMS:
		check("книга %s лежит в %s" % [b, BOOK_ROOMS[b]], found_books.get(b, "") == BOOK_ROOMS[b], String(found_books.get(b, "нет")))
		check("у книги %s есть текст" % b, not BOOKS.call(&"get_book", b).is_empty())
	for n in NPC_ROOMS:
		check("%s стоит в %s" % [n, NPC_ROOMS[n]], found_npcs.get(n, "") == NPC_ROOMS[n], String(found_npcs.get(n, "нет")))


func _test_minimap_data() -> void:
	var d: Dictionary = load("res://data/minimap/level_01.json").data
	var rooms: Dictionary = d.get("rooms", {})
	check("мини-карта: данные всех 20 комнат", rooms.size() == 20, str(rooms.size()))
	var bad := []
	for id in rooms:
		var r: Dictionary = rooms[id]
		if String(r.get("name", "")) == "":
			bad.append(id + ": нет названия")
		for ex in r.exits:
			if not rooms.has(String(ex.to)):
				bad.append("%s → %s" % [id, ex.to])
			elif not rooms[String(ex.to)].entrances.has(String(ex.entrance)):
				bad.append("%s → %s/%s" % [id, ex.to, ex.entrance])
	check("мини-карта: у комнат есть названия, выходы ведут в существующие входы", bad.is_empty(), ", ".join(bad))
	check("мини-карта: тайники помечены", rooms["room_04_secret"].secret and rooms["room_18_sky_vault"].secret)


# ---------------------------------------------------------------- 2. сохранение

func _test_save() -> void:
	progress.reset()
	WS.call(&"set_quest", "edgar_road", "accepted")
	WS.call(&"set_flag", "edgar_met")
	BOOKS.call(&"mark_read", "b1_forgotten_world")
	progress.mark_done("cp_lit/room_08_sanctuary/Sanctuary")
	progress.mark_done("custos_speech_heard")
	progress.mark_done("flag/seen_locked/room_16_catacombs/ShortcutDoor")
	progress.visited_rooms.append(&"room_01_shore")
	var d: Dictionary = progress.to_dict()
	var json := JSON.stringify(d)
	progress.reset()
	progress.from_dict(JSON.parse_string(json))
	check("сохранение: задание Эдгара", WS.call(&"quest_state", "edgar_road") == "accepted")
	check("сохранение: прочитанная книга и запись архива", BOOKS.call(&"is_read", "b1_forgotten_world") and progress.archive.has(&"book_b1_forgotten_world"))
	check("сохранение: зажжённая статуя, речь Хранителя, запертая дверь",
		progress.is_done("cp_lit/room_08_sanctuary/Sanctuary") and progress.is_done("custos_speech_heard") and progress.is_done("flag/seen_locked/room_16_catacombs/ShortcutDoor"))
	check("сохранение: посещённые комнаты (мини-карта)", &"room_01_shore" in progress.visited_rooms)
	# старое сохранение этапа 05 — без новых полей
	var old := d.duplicate(true)
	old["version"] = 4
	old.erase("done")
	old.erase("visited_rooms")
	progress.reset()
	progress.from_dict(old)
	check("старое сохранение без новых полей загружается", progress.level >= 1 and progress.visited_rooms.is_empty())
	progress.reset()


# ---------------------------------------------------------------- 3. настройки

func _key(code: Key) -> InputEventKey:
	var k := InputEventKey.new()
	k.physical_keycode = code
	return k


func _test_settings() -> void:
	settings.call(&"reset_bindings")
	var clash: StringName = settings.call(&"conflict_for", &"interact", _key(KEY_SPACE))
	check("переназначение: конфликт с прыжком найден", clash == &"jump", String(clash))
	settings.call(&"rebind", &"interact", _key(KEY_F), true)
	var glyphs: Script = load("res://scripts/core/input_glyphs.gd")
	var txt: String = glyphs.call(&"format", "{interact} — говорить")
	check("подсказка берёт новую клавишу", txt.begins_with("F"), txt)
	var spell_has_f := false
	for e in InputMap.action_get_events(&"cast"):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_F:
			spell_has_f = true
	check("при замене клавиша снята с прежнего действия (магия)", not spell_has_f)
	settings.call(&"reset_bindings")
	var back: String = glyphs.call(&"format", "{interact}")
	check("сброс управления по умолчанию", back == "E", back)
	check("клавиша мини-карты (M) есть", InputMap.has_action(&"minimap") and not InputMap.action_get_events(&"minimap").is_empty())


# ---------------------------------------------------------------- 4. живая игра

func _room_node(main: Node, id: String, entrance: StringName) -> Node:
	main.room_manager.change_room(LEVEL_DIR + id + ".tscn", entrance)
	for i in 240:
		await physics_frame
		var cur: Node = main.room_manager.current_room
		if cur and String(cur.get(&"room_id")) == id and root.get_node("GameState").is_state(1):
			break
	await frames(10)
	return main.room_manager.current_room


func _test_live() -> void:
	progress.reset()
	progress.mark_done("intro")
	change_scene_to_file("res://scenes/main.tscn")
	await frames(30)
	var main := current_scene
	var player: CharacterBody2D = main.get_player()
	var states: Node = player.get_node("Components/PlayerStateMachine")
	var S: Dictionary = states.get_script().get_script_constant_map()["State"]
	var gs := root.get_node("GameState")

	# уступ в нижнем коридоре: стена x = 432, верх y = 144
	var r03: Node = await _room_node(main, "room_03_first_fight", &"from_entrance")
	check("комната: нижний коридор", r03 != null)
	player.set_facing(1.0)
	var top: Vector2 = player.call(&"find_ledge", Vector2(426, 166), 1.0)
	check("край уступа найден", top.distance_to(Vector2(432, 144)) < 2.0, str(top))
	var too_low: Vector2 = player.call(&"find_ledge", Vector2(426, 200), 1.0)
	check("слишком высокий уступ не хватается (окно захвата узкое)", too_low == Vector2.INF, str(too_low))
	player.global_position = Vector2(425, 160)
	player.velocity = Vector2(0, 40)
	states.force(S.FALL)
	await _hold_until_hang(states, S)
	check("захват уступа в падении", states.current == S.LEDGE_HANG, states.call(&"state_name"))
	Input.action_press(&"jump")
	await frames(2)
	Input.action_release(&"jump")
	for i in 90:
		await physics_frame
		if states.current != S.LEDGE_CLIMB:
			break
	await frames(6)
	check("подъём на уступ", player.global_position.y <= 145.0 and player.global_position.x > 432.0 and player.is_on_floor(), str(player.global_position))
	# отпустить уступ вниз
	player.global_position = Vector2(425, 160)
	player.velocity = Vector2(0, 40)
	states.force(S.FALL)
	await _hold_until_hang(states, S)
	Input.action_press(&"move_down")
	await frames(3)
	Input.action_release(&"move_down")
	check("вниз — отпустить уступ", states.current != S.LEDGE_HANG and states.current != S.LEDGE_CLIMB, states.call(&"state_name"))
	await frames(30)

	# рывок в воздухе — тоже хватается за уступ
	player.global_position = Vector2(395, 168)
	player.velocity = Vector2.ZERO
	await frames(2)
	player.global_position = Vector2(395, 168)
	player.velocity = Vector2.ZERO
	states.force(S.FALL)
	player.set_facing(1.0)
	player.call(&"_try_dodge")
	var grabbed := false
	for i in 30:
		await physics_frame
		if states.current == S.LEDGE_HANG:
			grabbed = true
			break
	check("рывок в воздухе заканчивается захватом уступа", grabbed, states.call(&"state_name"))
	player.call(&"_release_ledge")
	await frames(40)

	# рывок упирается в стену — заканчивается сразу
	var lib: Node = await _room_node(main, "room_06_library", &"from_cavern")
	check("комната: библиотека", lib != null)
	check("посещённые комнаты записываются в сохранение (мини-карта)", &"room_06_library" in progress.visited_rooms and &"room_03_first_fight" in progress.visited_rooms)
	player.global_position = Vector2(58, 100)
	player.velocity = Vector2.ZERO
	await frames(2)
	player.global_position = Vector2(58, 100)
	player.velocity = Vector2.ZERO
	states.force(S.FALL)
	player.set_facing(-1.0)
	player.call(&"_try_dodge")
	await frames(9)   # 0,15 с — рывок длится 0,2 с, до стены ~0,09 с
	check("рывок останавливается о стену", states.current != S.DODGE, states.call(&"state_name"))
	await frames(40)

	# мини-карта
	var mm: Node = main.get_node("GameUILayer/HUD/Minimap")
	check("мини-карта есть в HUD", mm != null)
	if mm:
		settings.call(&"set_value", &"minimap_visible", true)
		await frames(5)
		check("мини-карта видна в игре", mm.call(&"should_show"))
		gs.call(&"change_state", 3)    # CUTSCENE — заставка Хранителя
		await frames(2)
		check("мини-карта прячется в заставке", not mm.call(&"should_show"))
		gs.call(&"change_state", 1)
		await frames(2)
		check("после заставки мини-карта возвращается", mm.call(&"should_show"))
		var inv: Node = main.get_node("GameUILayer/MenuContainer/InventoryUi")
		inv.call(&"open")
		await frames(2)
		check("мини-карта прячется при открытом инвентаре", not mm.call(&"should_show"))
		# снятие кольца из инвентаря пересчитывает прыжки
		progress.add_item(&"third_sky_ring")
		progress.equip(&"third_sky_ring")
		await frames(2)
		var stats: Node = player.get_node("Components/PlayerStats")
		var with_ring := int(stats.get(&"extra_air_jumps"))
		progress.unequip(&"ring")
		await frames(2)
		var without := int(stats.get(&"extra_air_jumps"))
		check("снятие кольца пересчитывает характеристики", with_ring == 1 and without == 0, "%d → %d" % [with_ring, without])
		check("инвентарь: сетка 6×4", (inv.get(&"_grid") as GridContainer).get_child_count() == 24)
		inv.call(&"close")
		await frames(2)
		settings.call(&"set_value", &"minimap_visible", false)
		await frames(2)
		check("M / настройка выключает мини-карту", not mm.call(&"should_show"))
		settings.call(&"set_value", &"minimap_visible", true)

	# задание Эдгара: награда один раз
	var d: Dictionary = load("res://data/dialogue/edgar.json").data
	var gold0: int = progress.gold
	progress.mark_done("room_09_boss/boss_defeated")
	var g1 := _greeting(d)
	check("после победы над Хранителем Эдгар благодарит", g1 == "reward", g1)
	WS.call(&"apply", d.nodes[g1].get("do", []))
	var g2 := _greeting(d)
	check("награда Эдгара — 40 золота и только один раз", progress.gold == gold0 + 40 and g2 != "reward", "%d, %s" % [progress.gold - gold0, g2])
	live_done = true


## Держать «вправо», пока герой не повиснет (не дольше 0,5 с), затем отпустить — без автоподъёма.
func _hold_until_hang(states: Node, S: Dictionary) -> void:
	Input.action_press(&"move_right")
	for i in 30:
		await physics_frame
		if states.current == S.LEDGE_HANG:
			break
	Input.action_release(&"move_right")
	await frames(1)


func _greeting(d: Dictionary) -> String:
	for g in d.greetings:
		if not g.has("if") or WS.call(&"check", g.get("if")):
			return String(g.node)
	return ""
