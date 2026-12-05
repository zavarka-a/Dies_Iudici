class_name WorldState
extends RefCounted
## Состояние мира для диалогов и реакций NPC (этап 06). Всё хранится в Progress (и потому
## попадает в сохранение): флаги — в Progress.done с префиксом "flag/", задания — "quest/<id>".
## Условия и действия диалогов записаны в data/dialogue/*.json — их можно править без кода.
##
## Условие — словарь, все пункты должны выполняться:
##   {"flag": "edgar_met"}            флаг поднят           {"not_flag": "..."}
##   {"item": "novice_grimoire"}      предмет/экипировка есть {"not_item": "..."}
##   {"learned_any": ["fireball"]}    изучено хоть одно заклинание   {"not_learned": "fireball"}
##   {"visited": "room_08_sanctuary"} комната посещена       {"not_visited": "..."}
##   {"boss": true}                   Хранитель побеждён (false — ещё нет)
##   {"quest": ["edgar_road", "accepted"]}  состояние задания ("" — не взято)
##   {"done": "room_16_catacombs/ShortcutDoor"}  объект использован (ключ Progress.done)
##   {"fails": ["page_ignis", 2]}     неверных ответов на странице не меньше N
##   {"books_all": "library"}         прочитаны все книги места
##   {"any": [{...}, {...}]}          хотя бы одно из условий
## Действия: {"set": "flag"} | {"quest": ["id", "state"]} | {"gold": 40} | {"xp": 30}
##   | {"archive": "entry_id"} | {"notice": "текст"} | {"shop": true}

const BOSS_KEY := "room_09_boss/boss_defeated"
const LUCIUS_KEY := "flag/lucius_defeated"


static func flag(id: String) -> bool:
	return Progress.is_done("flag/" + id)


static func set_flag(id: String) -> void:
	if flag(id):
		return
	Progress.mark_done("flag/" + id)
	GameEvents.world_changed.emit()


static func quest_state(id: String) -> String:
	return String(Progress.done.get("quest/" + id, ""))


static func set_quest(id: String, state: String) -> void:
	Progress.done["quest/" + id] = state


static func boss_defeated() -> bool:
	return Progress.is_done(BOSS_KEY)


static func check(cond: Variant) -> bool:
	if cond == null or not cond is Dictionary:
		return true
	var c: Dictionary = cond
	for k in c:
		var v: Variant = c[k]
		var ok := true
		match String(k):
			"flag": ok = flag(String(v))
			"not_flag": ok = not flag(String(v))
			"item": ok = Progress.has(StringName(v))
			"not_item": ok = not Progress.has(StringName(v))
			"learned_any": ok = (v as Array).any(func(s: Variant) -> bool: return Progress.is_learned(StringName(s)))
			"not_learned": ok = not Progress.is_learned(StringName(v))
			"visited": ok = StringName(v) in Progress.visited_rooms
			"not_visited": ok = not StringName(v) in Progress.visited_rooms
			"boss": ok = boss_defeated() == bool(v)
			"quest": ok = quest_state(String(v[0])) == String(v[1])
			"done": ok = Progress.is_done(String(v))
			"not_done": ok = not Progress.is_done(String(v))
			"fails": ok = int(Progress.decipher_fails.get(StringName(v[0]), 0)) >= int(v[1])
			"books_all": ok = LoreBooks.all_read(String(v))
			"any": ok = (v as Array).any(func(x: Variant) -> bool: return check(x))
			# этап 07
			"village": ok = VillageState.current() in (v if v is Array else [v])
			"illusions": ok = IllusionReveal.revealed_count() >= int(v)
			"learned": ok = Progress.is_learned(StringName(v))
			"lucius": ok = Progress.is_done(LUCIUS_KEY) == bool(v)
			_: push_warning("WorldState: неизвестное условие %s" % k)
		if not ok:
			return false
	return true


## Выполнить действия; возвращает true, если среди них есть открытие торговли.
static func apply(actions: Variant) -> bool:
	var shop := false
	if actions == null:
		return false
	var list: Array = actions if actions is Array else [actions]
	for a in list:
		if not a is Dictionary:
			continue
		for k in a:
			var v: Variant = a[k]
			match String(k):
				"set": set_flag(String(v))
				"quest":
					set_quest(String(v[0]), String(v[1]))
					if String(v[1]) == "accepted":
						GameEvents.message("Задание: «Закрытая дорога»")
				"gold":
					Progress.add_gold(int(v))
					GameEvents.item_picked.emit(&"gold", int(v))
					AudioManager.play_sfx(&"coin", 0.05)
				"xp": Progress.add_xp(int(v), "разговор")
				"archive": Progress.unlock_archive(StringName(v))
				"notice": GameEvents.message(String(v))
				# этап 07: предмет (["bandage", 2]), опыт архива, метод шифра
				"item":
					var arr: Array = v if v is Array else [v, 1]
					Progress.add_item(StringName(arr[0]), int(arr[1]))
					GameEvents.item_picked.emit(StringName(arr[0]), int(arr[1]))
				"cipher": Progress.learn_cipher(StringName(v))
				"shop": shop = true
	return shop
