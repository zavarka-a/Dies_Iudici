extends Node
## Прогресс прохождения (autoload "Progress"): инвентарь, золото, опыт и уровень, экипировка,
## страницы гримуара и выученная магия, побеждённые противники, архив, состояние комнат.
##
## Переживает смену комнат и поражение героя. Комнаты пересоздаются при каждом входе,
## поэтому объекты сами спрашивают Progress в _ready(), были ли они уже использованы:
##   if Progress.is_done(persist_key): open_without_reward()
## Обычные противники запоминаются в `killed` до смерти героя (EnemyPersistence);
## боссы, сундуки, двери и сокращения — в `done` навсегда.
## Всё состояние сериализуется в to_dict()/from_dict() (SaveSystem).

signal inventory_changed(item_id: StringName, count: int)
signal gold_changed(total: int, delta: int)
signal xp_changed(xp: int, need: int, level: int)
signal level_up(level: int)
signal attributes_changed
signal equipment_changed(slot: StringName)
signal spell_learned(spell_id: StringName)
signal slots_changed
signal page_found(page_id: StringName)
signal page_solved(page_id: StringName)
signal note_read(note_id: StringName)
signal archive_unlocked(entry_id: StringName)
signal checkpoint_changed

const SPELL_DIR := "res://resources/spells/"
const PAGE_DIR := "res://resources/pages/"
const EQUIP_DIR := "res://resources/equipment/"
const SAVE_VERSION := 5

## Слоты экипировки.
const EQUIP_SLOTS: Array[StringName] = [&"weapon", &"weapon_off", &"armor", &"grimoire", &"amulet", &"ring"]
const SLOT_NAMES := {&"weapon": "Основное оружие", &"weapon_off": "Запасное оружие", &"armor": "Броня",
	&"grimoire": "Гримуар", &"amulet": "Амулет", &"ring": "Кольцо"}

## Предметы инвентаря (не экипировка). kind: consumable | key | material.
const ITEMS := {
	&"bandage": {"name": "Повязка", "desc": "Чистая ткань. {heal} — перевязать рану (+35 здоровья).", "kind": "consumable", "icon": "bandage"},
	&"tinder": {"name": "Трут и кремень", "desc": "Сухой трут в промасленной тряпице. Напоминание, что огонь ещё можно развести.", "kind": "key", "unique": true, "icon": "tinder"},
	&"mephirite": {"name": "Мефирит", "desc": "Бирюзовый кристалл, удерживающий эфир. Раздавленный в ладони, возвращает 25 эфира (инвентарь {inventory} → «Использовать»).", "kind": "consumable", "icon": "mephirite"},
	&"noctarium": {"name": "Ноктариум", "desc": "Тёмный минерал, который будто пьёт свет. Ценится у скупщиков.", "kind": "material", "icon": "noctarium"},
	&"sigillum_antiquum": {"name": "Sigillum Antiquum — Древняя печать", "desc": "Бронзовая печать с алхимическими знаками. Заклинания расходуют на 25% меньше эфира.", "kind": "key", "unique": true, "icon": "sigillum_antiquum"},
	&"custos_shard": {"name": "Осколок печати Хранителя", "desc": "Обломок, оставшийся от Хранителя забытого прохода. На нём выбит тот же знак, что над входом в подземелье.", "kind": "key", "unique": true, "icon": "custos_shard"},
	&"armory_key": {"name": "Ключ оружейной", "desc": "Тяжёлый ключ с биркой «арсенал». Висел на поясе павшего дозорного.", "kind": "key", "unique": true, "icon": "clavis_aetheris"},
	&"journal": {"name": "Дорожный журнал", "desc": "Записи путников о закрытой дороге.", "kind": "key", "unique": true, "icon": "journal"},
	# этап 07 — второй акт
	&"sister_ribbon": {"name": "Лента сестры", "desc": "Выцветшая красная лента. Сестра завязывала ею волосы, когда они ещё жили у бабушки.", "kind": "key", "unique": true, "icon": "sister_ribbon"},
	&"apostle_seal": {"name": "Печать Апостола", "desc": "Тяжёлая золотая печать Люция. Такой скрепляли распоряжения, которые не обсуждались.", "kind": "key", "unique": true, "icon": "apostle_seal"},
	&"cell_key": {"name": "Ключ от камер", "desc": "Простой железный ключ с биркой подземных камер приюта.", "kind": "key", "unique": true, "icon": "cell_key"},
	&"herb_bundle": {"name": "Пучок трав", "desc": "Сушёные травы из дома травницы. {heal} — заварить и выпить (+20 здоровья).", "kind": "consumable", "icon": "herb_bundle"},
	&"hospice_documents": {"name": "Документы приюта", "desc": "Листы с печатью приюта: списки, подписи, отметки о переводах. Почерк одной руки.", "kind": "key", "unique": true, "icon": "note"},
}

## Записки (архив → «Найденные записки»).
const NOTES := {
	&"shore_journal": {"title": "Обрывок дорожного журнала", "text": "«…повозку бросили у воды. Дорога через гору закрыта дозором. Кто ищет обход — идите старым ходом под скалой, он выводит к лесу у деревни. Не задерживайтесь у светящихся камней.»"},
	&"plague_note": {"title": "Записка привратника", "text": "«Третий день никто не приходит за мефиритом. Двое носильщиков слегли с жаром. Говорят, чуму сдерживает эфир, но тех, кто вдохнул его слишком много, хоронить нельзя — они встают.»"},
	&"miner_note": {"title": "Записка шахтёра", "text": "«Мы зовём его светом из глубин: мефирит светится там, где солнца не было никогда. Раздави кристалл в ладони — и усталость эфира отступит.»"},
	&"lab_note": {"title": "Лабораторная заметка", "text": "«Учитель говорил: магия — не дар, а язык. Мир записан шифром, и тот, кто прочтёт строку, может её произнести. Начинай с простого: с шагов по алфавиту.»"},
	&"secret_note": {"title": "Записи хранителя печати", "text": "«Ноктариум пьёт свет. Печать оставляю здесь: с ней эфир расходуется бережнее.»"},
	&"mirror_note": {"title": "Заметка о зеркальном алфавите", "text": "«Есть письмо, где ключа нет вовсе. Сложи алфавит пополам: A встанет против Z, B — против Y. Так писали о ночи — её нельзя назвать прямо, только отражением.»"},
	&"seven_note": {"title": "Надпись в зале отражений", "text": "«VII — столько раз камень возвращает свет, прежде чем тот угаснет. Помни число, ученик: оно откроет следующую страницу.»"},
	&"barracks_note": {"title": "Приказ по казарме", "text": "«Дозору у старого хода: никого не пропускать к нижним залам. Арсенал запереть, ключ — у старшего дозора. Если дозорный не вернулся до рассвета, не ищите его.»"},
	&"library_note": {"title": "Каталог библиотеки", "text": "«Третий шкаф: гримуары для учеников. Каждый пуст, пока ученик сам не прочтёт первую страницу. Не выносить за пределы читальни — книга помнит владельца.»"},
	&"trial_note": {"title": "Знак у арены испытаний", "text": "«Кто выстоит против трёх волн, получит дыхание, что не знает усталости.»"},
	&"chapel_note": {"title": "Строки на стене часовни", "text": "«Хранитель не злой. Он поставлен стеречь дверь и забыл, от кого.»"},
}

# ---------------------------------------------------------------- состояние
var items: Dictionary = {}            # StringName -> int
var gold := 0
var xp := 0
var level := 1
var attr_points := 0
## Вложенные очки характеристик (базовые значения — CharacterStats.BASE_ATTRIBUTES).
var attributes: Dictionary = {&"vitality": 0, &"strength": 0, &"dexterity": 0, &"intelligence": 0, &"endurance": 0, &"mind": 0}
var owned_equipment: Array[StringName] = []
var equipped: Dictionary = {}         # слот -> id предмета или &""
var notes: Array[StringName] = []
var pages_found: Array[StringName] = []
var pages_solved: Array[StringName] = []
var learned: Array[StringName] = []
## Активные слоты магии (их число задаёт гримуар).
var slots: Array[StringName] = [&"", &""]
var active_slot := 0
## Методы шифрования, о которых герой уже знает (обучающие записки).
var known_ciphers: Array[StringName] = [&"caesar"]
var done: Dictionary = {}             # ключи использованных объектов, боссов, сокращений, головоломок
## Обычные противники, побеждённые с последней смерти героя: «room_id/путь» -> true.
var killed: Dictionary = {}
var archive: Dictionary = {}          # id записи архива -> true
var visited_rooms: Array[StringName] = []
var decipher_fails: Dictionary = {}   # page_id -> число неверных ответов (без наказания)
## Контрольная точка: сцена комнаты и имя маркера RoomEntrances.
var checkpoint_room := ""
var checkpoint_entrance: StringName = &""
var started_msec := 0
var deaths := 0
## Где сделано ручное сохранение (комната и позиция героя).
var save_room := ""
var save_pos := Vector2.ZERO

var _spells: Dictionary = {}
var _pages: Dictionary = {}
var _equipment: Dictionary = {}


func _ready() -> void:
	_load_dir(SPELL_DIR, _spells)
	_load_dir(PAGE_DIR, _pages)
	_load_dir(EQUIP_DIR, _equipment)
	reset()


func _load_dir(dir: String, into: Dictionary) -> void:
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with(".tres") or f.ends_with(".tres.remap"):
			var r: Resource = load(dir + f.trim_suffix(".remap"))
			if r and &"id" in r:
				into[r.get(&"id")] = r


## Новая игра: всё с нуля, в руках — кинжал странника.
func reset() -> void:
	items.clear()
	gold = 0
	xp = 0
	level = 1
	attr_points = 0
	for k in attributes.keys():
		attributes[k] = 0
	owned_equipment.clear()
	equipped.clear()
	for s in EQUIP_SLOTS:
		equipped[s] = &""
	notes.clear()
	pages_found.clear()
	pages_solved.clear()
	learned.clear()
	slots = [&"", &""]
	active_slot = 0
	known_ciphers = [&"caesar"]
	done.clear()
	killed.clear()
	archive.clear()
	visited_rooms.clear()
	decipher_fails.clear()
	checkpoint_room = ""
	checkpoint_entrance = &""
	save_room = ""
	save_pos = Vector2.ZERO
	deaths = 0
	started_msec = Time.get_ticks_msec()
	give_equipment(&"wanderer_dagger", true)


# ---------------------------------------------------------------- инвентарь

func count(id: StringName) -> int:
	return items.get(id, 0)


## Есть предмет инвентаря, экипировка или страница с таким id.
func has(id: StringName) -> bool:
	return count(id) > 0 or id in owned_equipment or id in pages_found


func add_item(id: StringName, amount := 1) -> void:
	if id == &"gold":
		add_gold(amount)
		return
	if _equipment.has(id):
		give_equipment(id)
		return
	if _pages.has(id):
		find_page(id)
		return
	if ITEMS.get(id, {}).get("unique", false):
		amount = 1 if not has(id) else 0
	if amount <= 0:
		return
	items[id] = count(id) + amount
	inventory_changed.emit(id, items[id])


func remove_item(id: StringName, amount := 1) -> bool:
	if count(id) < amount:
		return false
	items[id] = count(id) - amount
	inventory_changed.emit(id, items[id])
	return true


func item_name(id: StringName) -> String:
	if id == &"gold":
		return "Золотые монеты"
	if _equipment.has(id):
		return _equipment[id].display_name
	if _pages.has(id):
		return "Страница гримуара: " + _pages[id].label
	return ITEMS.get(id, {}).get("name", String(id))


func item_icon_id(id: StringName) -> StringName:
	if id == &"gold":
		return &"coin_pouch"
	if _equipment.has(id):
		return _equipment[id].icon_id
	if _pages.has(id):
		return &"cipher_page"
	return StringName(ITEMS.get(id, {}).get("icon", String(id)))


# ---------------------------------------------------------------- золото (CurrencySystem)

func add_gold(amount: int) -> void:
	if amount == 0:
		return
	gold = maxi(0, gold + amount)
	gold_changed.emit(gold, amount)


func can_afford(price: int) -> bool:
	return gold >= price


func spend_gold(price: int) -> bool:
	if not can_afford(price):
		return false
	add_gold(-price)
	return true


## Мешочки с золотом в инвентаре: по 100 монет в мешочке (последний — остаток).
func gold_pouches() -> Array[int]:
	var out: Array[int] = []
	var left := gold
	while left > 0:
		out.append(mini(left, 100))
		left -= 100
	return out


# ---------------------------------------------------------------- опыт (ExperienceSystem)

## Сколько опыта нужно до следующего уровня.
func xp_needed(lvl := level) -> int:
	return 60 + (lvl - 1) * 45


func add_xp(amount: int, reason := "") -> void:
	if amount <= 0:
		return
	xp += amount
	var ups := 0
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		attr_points += 1
		ups += 1
		level_up.emit(level)
	xp_changed.emit(xp, xp_needed(), level)
	if reason != "":
		GameEvents.xp_gained.emit(amount, reason)


func spend_attribute(attr: StringName) -> bool:
	if attr_points <= 0 or not attributes.has(attr):
		return false
	attr_points -= 1
	attributes[attr] = int(attributes[attr]) + 1
	attributes_changed.emit()
	return true


# ---------------------------------------------------------------- экипировка (EquipmentSystem: данные)

func get_equipment(id: StringName) -> EquipmentData:
	return _equipment.get(id)


func all_equipment() -> Array:
	return _equipment.values()


func give_equipment(id: StringName, equip_if_empty := true) -> void:
	var e := get_equipment(id)
	if e == null or id in owned_equipment:
		return
	owned_equipment.append(id)
	inventory_changed.emit(id, 1)
	unlock_archive(StringName("eq_" + String(id)))
	if equip_if_empty:
		var s := default_slot(e)
		if equipped.get(s, &"") == &"":
			equip(id, s)
		elif e is WeaponData and equipped.get(&"weapon_off", &"") == &"":
			equip(id, &"weapon_off")


func default_slot(e: EquipmentData) -> StringName:
	match e.slot:
		EquipmentData.Slot.WEAPON: return &"weapon"
		EquipmentData.Slot.ARMOR: return &"armor"
		EquipmentData.Slot.GRIMOIRE: return &"grimoire"
		EquipmentData.Slot.AMULET: return &"amulet"
		_: return &"ring"


## Надеть предмет в слот (в оба оружейных слота можно класть только оружие).
func equip(id: StringName, slot: StringName = &"") -> bool:
	var e := get_equipment(id)
	if e == null or id not in owned_equipment:
		return false
	if slot == &"":
		slot = default_slot(e)
	var weapon_slot := slot == &"weapon" or slot == &"weapon_off"
	if weapon_slot != (e is WeaponData) or (not weapon_slot and slot != default_slot(e)):
		return false
	if e.required_level > level:
		return false
	# оружие не может лежать в двух слотах сразу — меняем местами
	for s in [&"weapon", &"weapon_off"]:
		if s != slot and equipped.get(s) == id:
			equipped[s] = equipped.get(slot, &"")
			equipment_changed.emit(s)
	equipped[slot] = id
	if slot == &"grimoire":
		_fit_slots()
	equipment_changed.emit(slot)
	return true


func unequip(slot: StringName) -> void:
	if equipped.get(slot, &"") == &"":
		return
	equipped[slot] = &""
	equipment_changed.emit(slot)


func equipped_item(slot: StringName) -> EquipmentData:
	return get_equipment(equipped.get(slot, &""))


## Смена основного и запасного оружия (R).
func swap_weapons() -> bool:
	if equipped.get(&"weapon_off", &"") == &"":
		return false
	var a: StringName = equipped[&"weapon"]
	equipped[&"weapon"] = equipped[&"weapon_off"]
	equipped[&"weapon_off"] = a
	equipment_changed.emit(&"weapon")
	return true


func grimoire() -> GrimoireData:
	return equipped_item(&"grimoire") as GrimoireData


func _fit_slots() -> void:
	var g := grimoire()
	var n := g.spell_slots if g else 2
	while slots.size() < n:
		slots.append(&"")
	slots_changed.emit()


# ---------------------------------------------------------------- состояние мира

func is_done(key: String) -> bool:
	return done.get(key, false)


func mark_done(key: String) -> void:
	done[key] = true


## EnemyPersistenceSystem: противник с уникальным id побеждён (до смерти героя).
func is_killed(uid: String) -> bool:
	return killed.get(uid, false)


func mark_killed(uid: String) -> void:
	killed[uid] = true


## Смерть героя: обычные противники и незакрытые арены восстанавливаются.
func on_player_death() -> void:
	deaths += 1
	killed.clear()


func read_note(id: StringName) -> void:
	if id not in notes:
		notes.append(id)
		note_read.emit(id)
		unlock_archive(StringName("note_" + String(id)))
	if id == &"mirror_note":
		learn_cipher(&"atbash")


func set_checkpoint(room_path: String, entrance: StringName) -> void:
	if checkpoint_room == room_path and checkpoint_entrance == entrance:
		return
	checkpoint_room = room_path
	checkpoint_entrance = entrance
	checkpoint_changed.emit()


func visit_room(room_id: StringName) -> bool:
	if room_id in visited_rooms:
		return false
	visited_rooms.append(room_id)
	unlock_archive(StringName("loc_" + String(room_id)))
	return true


func unlock_archive(entry_id: StringName) -> void:
	if archive.has(entry_id) or not ArchiveData.exists(entry_id):
		return
	archive[entry_id] = true
	archive_unlocked.emit(entry_id)


# ---------------------------------------------------------------- магия и гримуар (GrimoireSystem: данные)

func get_spell(id: StringName) -> SpellData:
	return _spells.get(id)


func get_page(id: StringName) -> GrimoirePage:
	return _pages.get(id)


func all_pages() -> Array:
	return _pages.values()


func find_page(id: StringName) -> void:
	if id in pages_found or not _pages.has(id):
		return
	pages_found.append(id)
	page_found.emit(id)
	inventory_changed.emit(id, 1)


func is_page_solved(id: StringName) -> bool:
	return id in pages_solved


func learn_cipher(id: StringName) -> void:
	if id in known_ciphers:
		return
	known_ciphers.append(id)
	unlock_archive(StringName("cipher_" + String(id)))
	GameEvents.message("Новый метод расшифровки: %s." % CipherRegistry.get_cipher(id).title())


## Найденные, но ещё не расшифрованные страницы.
func pending_pages() -> Array[GrimoirePage]:
	var out: Array[GrimoirePage] = []
	for id in pages_found:
		if not is_page_solved(id):
			out.append(_pages[id])
	return out


## Попытка расшифровки. Неверный ответ ничего не отнимает. true — заклинание выучено.
func solve_page(id: StringName, answer: String) -> bool:
	var page := get_page(id)
	if page == null or id not in pages_found or is_page_solved(id):
		return false
	if not page.check(answer):
		decipher_fails[id] = int(decipher_fails.get(id, 0)) + 1
		return false
	pages_solved.append(id)
	page_solved.emit(id)
	learn_spell(page.spell_id)
	unlock_archive(StringName("cipher_" + String(page.cipher_id)))
	add_xp(page.xp_reward, "расшифровка")
	return true


func is_learned(spell_id: StringName) -> bool:
	return spell_id in learned


func learn_spell(spell_id: StringName) -> void:
	if spell_id in learned or not _spells.has(spell_id):
		return
	learned.append(spell_id)
	mark_done("flag/%s_unlocked" % spell_id)   # этап 07: lumen_unlocked, vincula_unlocked…
	var free := slots.find(&"")
	if free >= 0:
		slots[free] = spell_id
	unlock_archive(StringName("spell_" + String(spell_id)))
	spell_learned.emit(spell_id)
	slots_changed.emit()


func assign_slot(slot: int, spell_id: StringName) -> void:
	if slot < 0 or slot >= slots.size() or (spell_id != &"" and not is_learned(spell_id)):
		return
	var old := slots.find(spell_id)
	if old >= 0 and spell_id != &"":
		slots[old] = slots[slot]
	slots[slot] = spell_id
	slots_changed.emit()


func active_spell() -> StringName:
	return slots[active_slot] if active_slot < slots.size() else &""


func set_active_slot(i: int) -> void:
	var n := grimoire().spell_slots if grimoire() else slots.size()
	active_slot = clampi(i, 0, n - 1)
	slots_changed.emit()


## Стоимость с учётом Древней печати и гримуара.
func spell_cost(spell: SpellData) -> float:
	var g := grimoire()
	return spell.aether_cost * (0.75 if has(&"sigillum_antiquum") else 1.0) * (g.aether_cost_mult if g else 1.0) * maxf(0.1, 1.0 + equip_mod("aether_cost_pct"))


## Сумма модификатора по надетой экипировке (запасное оружие в ножнах не считается).
func equip_mod(key: String) -> float:
	var v := 0.0
	for s in EQUIP_SLOTS:
		if s == &"weapon_off":
			continue
		var e := equipped_item(s)
		if e:
			v += float(e.modifiers.get(key, 0.0))
	return v


func elapsed_text() -> String:
	var s := int((Time.get_ticks_msec() - started_msec) / 1000.0)
	return "%d:%02d" % [s / 60, s % 60]


# ---------------------------------------------------------------- сохранение

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"items": _sn_dict(items), "gold": gold, "xp": xp, "level": level, "attr_points": attr_points,
		"attributes": _sn_dict(attributes), "owned_equipment": _sn_arr(owned_equipment), "equipped": _sn_dict(equipped),
		"notes": _sn_arr(notes), "pages_found": _sn_arr(pages_found), "pages_solved": _sn_arr(pages_solved),
		"learned": _sn_arr(learned), "slots": _sn_arr(slots), "active_slot": active_slot,
		"known_ciphers": _sn_arr(known_ciphers), "done": done.duplicate(), "killed": killed.duplicate(),
		"archive": _sn_dict(archive), "visited_rooms": _sn_arr(visited_rooms), "decipher_fails": _sn_dict(decipher_fails),
		"checkpoint_room": checkpoint_room, "checkpoint_entrance": String(checkpoint_entrance),
		"deaths": deaths, "play_seconds": int((Time.get_ticks_msec() - started_msec) / 1000.0),
		"save_room": save_room, "save_pos": [save_pos.x, save_pos.y],
	}


func from_dict(d: Dictionary) -> void:
	reset()
	items = _to_sn_dict(d.get("items", {}), true)
	gold = int(d.get("gold", 0))
	xp = int(d.get("xp", 0))
	level = int(d.get("level", 1))
	attr_points = int(d.get("attr_points", 0))
	var at := _to_sn_dict(d.get("attributes", {}), true)
	for k in attributes.keys():
		attributes[k] = int(at.get(k, 0))
	owned_equipment.assign(_to_sn_arr(d.get("owned_equipment", ["wanderer_dagger"])))
	var eq := _to_sn_dict(d.get("equipped", {}), false)
	for s in EQUIP_SLOTS:
		equipped[s] = StringName(eq.get(s, ""))
	notes.assign(_to_sn_arr(d.get("notes", [])))
	pages_found.assign(_to_sn_arr(d.get("pages_found", [])))
	pages_solved.assign(_to_sn_arr(d.get("pages_solved", [])))
	learned.assign(_to_sn_arr(d.get("learned", [])))
	slots.assign(_to_sn_arr(d.get("slots", ["", ""])))
	active_slot = int(d.get("active_slot", 0))
	known_ciphers.assign(_to_sn_arr(d.get("known_ciphers", ["caesar"])))
	done = d.get("done", {}).duplicate()
	killed = d.get("killed", {}).duplicate()
	archive = _to_sn_dict(d.get("archive", {}), false)
	visited_rooms.assign(_to_sn_arr(d.get("visited_rooms", [])))
	decipher_fails = _to_sn_dict(d.get("decipher_fails", {}), true)
	checkpoint_room = d.get("checkpoint_room", "")
	checkpoint_entrance = StringName(d.get("checkpoint_entrance", ""))
	deaths = int(d.get("deaths", 0))
	started_msec = Time.get_ticks_msec() - int(d.get("play_seconds", 0)) * 1000
	save_room = d.get("save_room", "")
	var sp: Array = d.get("save_pos", [0, 0])
	save_pos = Vector2(float(sp[0]), float(sp[1]))
	for s in EQUIP_SLOTS:
		equipment_changed.emit(s)
	slots_changed.emit()
	attributes_changed.emit()
	xp_changed.emit(xp, xp_needed(), level)
	gold_changed.emit(gold, 0)


static func _sn_arr(a: Array) -> Array:
	return a.map(func(x: Variant) -> String: return String(x))


static func _sn_dict(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = String(d[k]) if d[k] is StringName else d[k]
	return out


static func _to_sn_arr(a: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for x in a:
		out.append(StringName(str(x)))
	return out


static func _to_sn_dict(d: Dictionary, numeric: bool) -> Dictionary:
	var out := {}
	for k in d:
		out[StringName(str(k))] = int(d[k]) if numeric else (StringName(d[k]) if d[k] is String else d[k])
	return out
