extends "res://tools/build_level_01.gd"
## Этап 07: второй уровень «FALSA GRATIA — Ложная благодать».
##   godot --headless --path . --import
##   godot --headless --path . --script res://tools/build_level_01.gd   (тайлсет, кадры брони, Окраина)
##   godot --headless --path . --script res://tools/build_level_02.gd
## Строит противников второго акта, Апостола Люция, сцены LUMEN/VINCULA/IMAGO и 25 комнат
## в scenes/levels/level_02/. Правки в редакторе переносите сюда — следующая сборка их сотрёт.
##
## Деревня меняется в трёх состояниях (VillageState): A — благодать, B — трещины, C — настоящая
## деревня. Слои состояний — ConditionNode {"village": [...]}, жители-образы — PhantomResident.

const L2 := "res://scenes/levels/level_02/"
const SRC_TOWN := 3
const SRC_CHURCH := 4
const SRC_LAB := 5
const TOWN := ENV + "town/"
const BGS := ENV + "backgrounds/"
const ARCH := ENV + "architecture/"
const PROPS := ENV + "props/"
const ICONS := ADAPTED + "ui/icons/"

const GOLDEN := Color(1.0, 0.84, 0.55)
const COLD := Color(0.55, 0.66, 0.92)
const HOLY := Color(1.0, 0.93, 0.7)

## Состояния деревни: тёплый день A, неровный B, холодный C.
const AMB_A := Color(1.0, 0.93, 0.8)
const AMB_B := Color(0.88, 0.82, 0.76)
const AMB_C := Color(0.48, 0.54, 0.68)


func _p(id: String) -> String:
	return L2 + id + ".tscn"


func _initialize() -> void:
	for d in ["res://resources/bosses", "res://scenes/enemies", "res://scenes/bosses", "res://scenes/spells", L2]:
		DirAccess.make_dir_recursive_absolute(d)
	tileset = load(TILESET_PATH)
	if tileset.get_source_count() < 6:
		push_error("Тайлсет без атласов второго уровня: сначала запустите build_level_01.gd")
		quit(1)
		return
	spark_frames = _strip_frames(FX + "magic_spark.png", Vector2i(32, 32), 8, &"pop", 24, false, 3)
	death_frames = load("res://resources/effects/aether_death_frames.tres")

	for k in ["servant_of_grace", "choir_sister", "bell_guard", "village_undead", "light_acolyte", "lucius_confessor"]:
		_save(_build_foe(k), "res://scenes/enemies/%s.tscn" % k)
	var ld: Resource = load("res://scripts/bosses/lucius/lucius_data.gd").new()
	_save_res(ld, "res://resources/bosses/lucius.tres")
	_save(_build_lucius(), "res://scenes/bosses/lucius.tscn")
	_save(_spell_scene("LumenBeam", "res://scripts/spells/lumen_beam.gd"), "res://scenes/spells/lumen_beam.tscn")
	_save(_spell_scene("VinculaChain", "res://scripts/spells/vincula_chain.gd"), "res://scenes/spells/vincula_chain.tscn")
	_save(_spell_scene("ImagoDecoy", "res://scripts/spells/imago_decoy.gd"), "res://scenes/spells/imago_decoy.tscn")

	var rooms := {
		"l2_02_gate": _gate_room(), "l2_03_main_street": _main_street(), "l2_guest_house": _guest_house(),
		"l2_04_square": _square(), "l2_elder_office": _elder_office(), "l2_05_grandmother_house": _grandmother(),
		"l2_06_chapel": _chapel(), "l2_secret_archive": _archive(), "l2_07_quarters": _quarters(),
		"l2_icon_workshop": _workshop(), "l2_herbalist_house": _herbalist(), "l2_storehouses": _storehouses(),
		"l2_reflection_well": _well(), "l2_08_bell_tower": _bell_tower(), "l2_bellringer_house": _bellringer(),
		"l2_09_hospice": _hospice(), "l2_10_cells": _cells(), "l2_cemetery": _cemetery(),
		"l2_11_garden": _garden(), "l2_12_cathedral": _cathedral(), "l2_upper_gallery": _gallery(),
		"l2_13_altar": _altar(), "l2_14_lab": _lab(), "l2_15_ward": _ward(), "l2_16_east_road": _east_road(),
	}
	for id in rooms:
		_save(rooms[id], _p(id))
	print("BUILD_LEVEL_02 ", "OK" if ok else "FAILED", " rooms=", rooms.size())
	quit(0 if ok else 1)


# ================================================================ ПРОТИВНИКИ ВТОРОГО АКТА

func _atk(anim: String, rng: float, windup: float, active: float, dmg: float, lunge: float, size: Vector2,
		offset: Vector2, kb: Vector2, parry: bool, extra := {}) -> Dictionary:
	var d := {"anim": anim, "range": rng, "windup": windup, "active": active, "damage": dmg, "lunge": lunge,
		"size": size, "offset": offset, "knockback": kb, "parryable": parry}
	d.merge(extra)
	return d


func _build_foe(kind: String) -> Node:
	var e: Node = _build_enemy(kind)
	e.set_script(load("res://scripts/act2/act2_foe.gd"))
	var spr := e.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var hurt := (e.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	var tel := e.get_node("Telegraph") as Node2D
	var at: Array[Dictionary] = []
	match kind:
		"servant_of_grace":
			# §27.1: обычный гуманоид, читаемые замахи; удар мечом — парируемый, тяжёлый — нет
			e.set(&"archetype", "plain")
			e.set(&"display_name", "Служитель Благодати")
			e.set(&"max_health", 55.0)
			e.set(&"damage", 12.0)
			e.set(&"move_speed", 55.0)
			e.set(&"detect_range", 170.0)
			e.set(&"recovery_time", 0.75)
			e.set(&"poise", 0.35)
			e.set(&"xp_reward", 18)
			at.append(_atk("strike", 40.0, 0.5, 0.16, 1.0, 70.0, Vector2(44, 24), Vector2(28, -24), Vector2(160, -70), true))
			at.append(_atk("heavy", 46.0, 0.85, 0.2, 1.5, 110.0, Vector2(52, 30), Vector2(30, -22), Vector2(230, -120), false, {"shake": 0.2}))
		"choir_sister":
			# §27.2: сферы (часть отражаемых) и гимн-зона; не больше двух зон хора в комнате
			e.set(&"archetype", "choir")
			e.set(&"display_name", "Хоровая сестра")
			e.set(&"max_health", 40.0)
			e.set(&"damage", 11.0)
			e.set(&"move_speed", 40.0)
			e.set(&"detect_range", 220.0)
			e.set(&"attack_range", 150.0)
			e.set(&"attack_height", 90.0)
			e.set(&"keep_distance", 95.0)
			e.set(&"windup_time", 0.9)
			e.set(&"recovery_time", 1.3)
			e.set(&"xp_reward", 20)
			e.set(&"light_weakness", 1.2)
			tel.position = Vector2(10, -40)
		"bell_guard":
			# §27.3: тяжёлый, медленные замахи, жёлтый сигнал — только у парируемого удара сверху
			e.set(&"archetype", "plain")
			e.set(&"display_name", "Колокольный страж")
			e.set(&"max_health", 150.0)
			e.set(&"damage", 20.0)
			e.set(&"move_speed", 30.0)
			e.set(&"patrol_speed", 16.0)
			e.set(&"detect_range", 170.0)
			e.set(&"recovery_time", 1.4)
			e.set(&"poise", 0.85)
			e.set(&"xp_reward", 45)
			e.set(&"bind_resist_ratio", 0.6)
			spr.scale = Vector2(1.25, 1.25)
			hurt.size = Vector2(36, 56)
			(e.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D).position = Vector2(0, -28)
			tel.position = Vector2(24, -46)
			at.append(_atk("slam", 50.0, 1.05, 0.22, 1.0, 30.0, Vector2(64, 28), Vector2(30, -14), Vector2(240, -170), true, {"shake": 0.45, "fx": "dust", "sfx": "boss_slam"}))
			at.append(_atk("sweep", 56.0, 0.85, 0.2, 0.8, 50.0, Vector2(76, 24), Vector2(26, -20), Vector2(260, -90), false, {"shake": 0.2}))
		"village_undead":
			# §27.4: только в состоянии C; рваная пластика, мало здоровья, простой выпад
			e.set(&"archetype", "undead")
			e.set(&"display_name", "Нежить деревни")
			e.set(&"max_health", 28.0)
			e.set(&"damage", 9.0)
			e.set(&"move_speed", 48.0)
			e.set(&"detect_range", 160.0)
			e.set(&"recovery_time", 0.8)
			e.set(&"poise", 0.15)
			e.set(&"xp_reward", 10)
			e.set(&"gold_drop", Vector2i(1, 3))
			at.append(_atk("lunge", 36.0, 0.45, 0.16, 1.0, 120.0, Vector2(36, 26), Vector2(22, -22), Vector2(150, -60), true))
		"light_acolyte":
			# §27.5: барьер спереди, столб света под героем; LUMEN рушит барьер и сбивает с ног
			e.set(&"archetype", "acolyte")
			e.set(&"display_name", "Светоносный аколит")
			e.set(&"max_health", 65.0)
			e.set(&"damage", 13.0)
			e.set(&"move_speed", 38.0)
			e.set(&"detect_range", 230.0)
			e.set(&"attack_range", 140.0)
			e.set(&"attack_height", 100.0)
			e.set(&"keep_distance", 100.0)
			e.set(&"windup_time", 1.0)
			e.set(&"recovery_time", 1.2)
			e.set(&"xp_reward", 32)
			e.set(&"light_weakness", 1.6)
			e.set(&"light_stagger", 1.4)
			tel.position = Vector2(12, -44)
		"lucius_confessor":
			# §27.6: элита с полосой здоровья; не возвращается после первой победы
			e.set(&"archetype", "confessor")
			e.set(&"display_name", "Исповедник Люция")
			e.set(&"bar_title", "Исповедник Люция")
			e.set(&"max_health", 240.0)
			e.set(&"damage", 16.0)
			e.set(&"move_speed", 62.0)
			e.set(&"detect_range", 200.0)
			e.set(&"recovery_time", 0.8)
			e.set(&"poise", 0.7)
			e.set(&"xp_reward", 120)
			e.set(&"gold_drop", Vector2i(25, 40))
			e.set(&"bind_resist_ratio", 0.5)
			at.append(_atk("strike", 42.0, 0.55, 0.16, 1.0, 80.0, Vector2(46, 26), Vector2(28, -24), Vector2(170, -80), true))
			at.append(_atk("heavy", 50.0, 0.9, 0.22, 1.6, 130.0, Vector2(56, 32), Vector2(30, -22), Vector2(250, -130), false, {"shake": 0.3, "fx": "wave"}))
			at.append(_atk("strike", 40.0, 0.38, 0.14, 0.8, 60.0, Vector2(44, 24), Vector2(28, -24), Vector2(150, -60), true))
	if not at.is_empty():
		e.set(&"attacks", at)
	return e


# ================================================================ АПОСТОЛ ЛЮЦИЙ
## _anim_sprite и _build_lucius — в build_level_01.gd (скрытый босс первого уровня).

func _spell_scene(name: String, script: String) -> Node:
	var n := Node2D.new()
	n.name = name
	n.set_script(load(script))
	return n


# ================================================================ ОБЩИЕ ПОМОЩНИКИ КОМНАТ

## Комната второго уровня. village — VillageRoom: свет и музыка зависят от состояния A/B/C.
func _l2(id: String, title: String, w: int, h: int, amb: Color, music: String, ambience: String,
		village := false, amb_c := AMB_C, music_c := "") -> Node2D:
	var r := _room(id, title, Vector2i(w, h), amb)
	if village:
		r.set_script(load("res://scripts/act2/village_room.gd"))
		r.set(&"room_id", StringName(id))
		r.set(&"display_name", title)
		r.set(&"ambient_color", amb)
		r.set(&"ambient_a", amb)
		r.set(&"ambient_b", amb.lerp(AMB_B, 0.6))
		r.set(&"ambient_c", amb_c)
		r.set(&"music_a", StringName(music))
		r.set(&"music_b", StringName("village_b" if music == "village_a" else music))
		r.set(&"music_c", StringName(music_c if music_c != "" else ("village_c" if music.begins_with("village") else music)))
		r.set(&"ambience_a", StringName(ambience))
		r.set(&"ambience_c", &"wind")
	_set_room(r, music, ambience)
	return r


## Стены и пол: пол с ряда floor_row; lgap/rgap — проёмы [верхний ряд, нижний ряд] в боковых стенах;
## roof — потолок в рядах 0–1 (помещения). Открытые улицы — без боковых стен (выход по краю).
func _shell(g: Array, w: int, h: int, floor_row: int, lgap := [], rgap := [], roof := true, sides := true) -> void:
	_fill(g, 0, floor_row, w - 1, h - 1)
	if roof:
		_fill(g, 0, 0, w - 1, 1)
	if not sides:
		return
	for y in range(0, floor_row):
		var lo := lgap.size() == 2 and y >= int(lgap[0]) and y <= int(lgap[1])
		var ro := rgap.size() == 2 and y >= int(rgap[0]) and y <= int(rgap[1])
		if not lo:
			_fill(g, 0, y, 1, y)
		if not ro:
			_fill(g, w - 2, y, w - 1, y)


func _terrain(r: Node, g: Array, src: int, back := Rect2i(), back_rows := 4) -> void:
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, src)
	if back.size != Vector2i.ZERO:
		var btm := r.get_node("BackgroundTileMap") as TileMapLayer
		for y in range(back.position.y, back.end.y):
			for x in range(back.position.x, back.end.x):
				btm.set_cell(Vector2i(x, y), src, Vector2i(x % 8, back_rows + y % 2))


func _town_sky(r: Node, c := false) -> void:
	var bg := r.get_node("ParallaxBackground")
	var far := bg.get_node("FarLayer") as Parallax2D
	far.repeat_size = Vector2(384, 0)
	_strip(far, "Sky", TOWN + "town_far.png", Vector2(0, -40), 384 * 5, Color(0.7, 0.75, 0.9) if c else Color.WHITE)
	var mid := bg.get_node("MidLayer") as Parallax2D
	mid.repeat_size = Vector2(384, 0)
	_strip(mid, "Roofs", TOWN + "town_mid.png", Vector2(0, 10), 384 * 5, Color(0.6, 0.65, 0.8) if c else Color(0.95, 0.92, 0.88))


func _church_back(r: Node, w: int, floor_y: float, tint := Color(0.85, 0.82, 0.8)) -> void:
	var props := r.get_node("BackgroundProps")
	var i := 0
	var x := 80.0
	while x < w * T - 60:
		var tex := ["church_window.png", "church_niche.png", "church_skull_column.png", "church_niche.png"][i % 4] as String
		if tex == "church_skull_column.png":
			tex = "castle_pillar_a.png" if i % 8 == 2 else "castle_pillar_b.png"
		_sprite(props, "Back%d" % i, BGS + tex, Vector2(x, floor_y), i % 2 == 1, tint)
		x += 180.0
		i += 1


## Слой, существующий только при условии (состояние деревни, флаг).
func _cond(parent: Node, name: String, cond: Dictionary, fade := 0.8) -> Node2D:
	var n := Node2D.new()
	n.set_script(load("res://scripts/act2/condition_node.gd"))
	_add(parent, n, name)
	n.set(&"condition", cond)
	n.set(&"fade_time", fade)
	return n


## Дверь в другую комнату (по E).
func _door(parent: Node, name: String, foot: Vector2, target: String, entrance: String, label: String,
		cond := {}, locked := "", knock := false, tex := "") -> Area2D:
	var d := _interactable(parent, name, "res://scripts/act2/house_door.gd", foot,
		ARCH + "castle_door.png" if tex == "" else tex, label)
	d.set(&"target_room", target)
	d.set(&"target_entrance", StringName(entrance))
	d.set(&"condition", cond)
	if locked != "":
		d.set(&"locked_text", locked)
	d.set(&"knock", knock)
	(d.get_node("Sprite") as Sprite2D).modulate = Color(0.9, 0.82, 0.72)
	return d


func _npc2(parent: Node, id: String, display: String, foot: Vector2, face: float, vis := {}, sc := 1.0, behavior := "") -> Area2D:
	var a := _npc(parent, id, display, foot, face, behavior)
	if not vis.is_empty():
		a.set(&"visible_if", vis)
	if sc != 1.0:
		a.set(&"sprite_scale", sc)
	return a


## Житель-образ (A/B): ходит по короткому маршруту, повторяет одну и ту же реплику.
func _phantom(parent: Node, name: String, sheet: String, foot: Vector2, span: float, barks: Array, vanish_b := false) -> Area2D:
	var a := Area2D.new()
	a.set_script(load("res://scripts/act2/phantom_resident.gd"))
	a.position = foot
	_add(parent, a, name)
	var mw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(NPC_DIR + sheet + ".json"))
	var mi: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(NPC_DIR + sheet + "_idle.json"))
	a.set(&"display_name", "Житель")
	a.set(&"sheet_walk", NPC_DIR + sheet + ".png")
	a.set(&"walk_frames", int(mw.frames))
	a.set(&"sheet_idle", NPC_DIR + sheet + "_idle.png")
	a.set(&"idle_frames", int(mi.frames))
	a.set(&"x_from", -span)
	a.set(&"x_to", span)
	a.set(&"barks", PackedStringArray(barks))
	a.set(&"vanish_in_b", vanish_b)
	_rect_shape(a, Vector2(24, 40), Vector2(0, -20))
	return a


## Ложное изображение / иллюзорная стена (LUMEN). rect — область в мире; blocker перекрывает проход.
func _illusion(parent: Node, name: String, rect: Rect2, tex: String, tint: Color, blocks: bool, msg := "",
		flag := "", xp := 15, show := []) -> Area2D:
	var a := Area2D.new()
	a.set_script(load("res://scripts/objects/illusion_reveal.gd"))
	a.position = rect.get_center()
	_add(parent, a, name)
	_rect_shape(a, rect.size, Vector2.ZERO)
	var img := Sprite2D.new()
	img.texture = load(tex)
	img.centered = true
	img.scale = rect.size / img.texture.get_size()
	img.modulate = tint
	img.z_index = 1
	_add(a, img, "Image")
	var hide: Array[NodePath] = [NodePath("Image")]
	a.set(&"hide_nodes", hide)
	var sh: Array[NodePath] = []
	for n in show:
		sh.append(a.get_path_to(n))
	a.set(&"show_nodes", sh)
	if blocks:
		var body := StaticBody2D.new()
		body.collision_layer = WORLD
		_add(a, body, "Blocker")
		_rect_shape(body, rect.size, Vector2.ZERO)
		a.set(&"blocker", NodePath("Blocker"))
	a.set(&"message", msg)
	a.set(&"set_flag", flag)
	a.set(&"xp_reward", xp)
	return a


func _plate(parent: Node, name: String, foot: Vector2, group: String, targets: Array, hold := 3.5) -> Area2D:
	var a := Area2D.new()
	a.set_script(load("res://scripts/objects/magic_plate.gd"))
	a.position = foot
	_add(parent, a, name)
	a.set(&"group_id", group)
	a.set(&"hold_time", hold)
	var slab := Polygon2D.new()
	slab.polygon = PackedVector2Array([Vector2(-14, 0), Vector2(-12, -4), Vector2(12, -4), Vector2(14, 0)])
	slab.color = Color(0.42, 0.4, 0.46)
	_add(a, slab, "Slab")
	var glow := _glow_sprite(a, "Glow", Vector2(0, -3), Color(0.75, 0.65, 1.0), Vector2(40, 12))
	glow.modulate.a = 0.15
	_rect_shape(a, Vector2(24, 10), Vector2(0, -5))
	var tp: Array[NodePath] = []
	for t in targets:
		tp.append(a.get_path_to(t))
	a.set(&"targets", tp)
	return a


func _lever(parent: Node, name: String, foot: Vector2, flag: String, targets: Array, msg: String) -> Area2D:
	var a := _interactable(parent, name, "res://scripts/objects/lever.gd", foot, ARCH + "castle_steps_b.png", "Рычаг")
	var spr := a.get_node("Sprite") as Sprite2D
	spr.scale = Vector2(0.6, 0.9)
	spr.modulate = Color(0.75, 0.62, 0.45)
	a.set(&"flag", flag)
	a.set(&"message", msg)
	var tp: Array[NodePath] = []
	for t in targets:
		tp.append(a.get_path_to(t))
	a.set(&"open_targets", tp)
	return a


func _story_item(parent: Node, name: String, foot: Vector2, item: String, label: String, flags := [], msg := "",
		music := "", cond := {}) -> Area2D:
	var a := _interactable(parent, name, "res://scripts/act2/story_item.gd", foot, ICONS + item + ".png", label)
	var spr := a.get_node("Sprite") as Sprite2D
	spr.scale = Vector2(0.5, 0.5)
	spr.position.y = 6.0
	a.set(&"item_id", StringName(item))
	a.set(&"set_flags", PackedStringArray(flags))
	a.set(&"message", msg)
	a.set(&"music", StringName(music))
	a.set(&"condition", cond)
	_light(a, "Glint", Vector2(0, -6), CANDLE, 0.45, 0.3)
	return a


func _chest2(parent: Node, name: String, foot: Vector2, loot: Dictionary, label: String, cond := {}, locked := "") -> Area2D:
	var c := _chest(parent, name, foot, loot, label)
	if not cond.is_empty():
		c.set(&"condition", cond)
		c.set(&"locked_text", locked)
	return c


func _flag_trigger(parent: Node, name: String, rect: Rect2, flags: Array, music := "", pause := 0.0, cond := {}) -> Area2D:
	var t := _trigger(parent, name, rect, [], "", {"set_flags": PackedStringArray(flags), "pause_player": pause, "condition": cond})
	if music != "":
		t.set(&"music", StringName(music))
	return t


func _house(props: Node, name: String, tex: String, foot: Vector2, flip := false, c := false) -> Sprite2D:
	return _sprite(props, name, TOWN + tex, foot, flip, Color(0.72, 0.74, 0.86) if c else Color.WHITE)


func _lamp(r: Node, name: String, foot: Vector2) -> void:
	_sprite(r.get_node("BackgroundProps"), name, TOWN + "street_lamp.png", foot)
	_light(r.get_node("Lighting"), name, foot + Vector2(0, -96), WARM, 0.75, 0.9, true)


func _candles(parent: Node, name: String, foot: Vector2, n := 3, step := 14.0) -> Array:
	var out := []
	for i in n:
		var s := _sprite(parent, "%s%d" % [name, i], S6 + "candles.png", foot + Vector2(i * step, 0))
		out.append(s)
	return out


func _dark_room(r: Node, w: int, h: int) -> void:
	_fog(r.get_node("AtmosphericEffects"), "Dust", Rect2(-40, h * T - 110, w * T + 80, 60), 0.12, Color(0.6, 0.6, 0.68))
	_particles(r.get_node("AtmosphericEffects"), "Dust", "dust", Rect2(0, 30, w * T, h * T - 60))


## Дальние окна деревни в состоянии C: недобрый холодный свет.
func _c_overlay(r: Node, w: int, h: int) -> void:
	var c := _cond(r.get_node("AtmosphericEffects"), "RealVillage", {"village": ["C"]}, 2.0)
	_fog(c, "ColdMist", Rect2(-40, h * T - 120, w * T + 80, 80), 0.28, Color(0.42, 0.5, 0.7))
	_particles(c, "Ash", "dust", Rect2(0, 0, w * T, h * T))


const BARKS_MARKET := ["Свежий хлеб! Сегодня, как всегда, свежий хлеб!", "Хороший сегодня день, правда?"]
const BARKS_WALK := ["Доброе утро.", "Апостол заботится о нас."]
const BARKS_TIRED := ["Скоро вечерний звон.", "Ты не видел мою корзину? Я её где-то… Доброе утро."]


# ================================================================ 2. ВОРОТА БЛАГОДАТИ

func _gate_room() -> Node:
	var W := 44
	var H := 16
	var r := _l2("l2_02_gate", "Ворота Благодати", W, H, AMB_A, "village_a", "village", true)
	r.set(&"checkpoint_entrance", &"checkpoint")
	var g := _grid(W, H)
	_shell(g, W, H, 13, [], [], false, false)
	_terrain(r, g, SRC_TOWN)
	_town_sky(r)
	var props := r.get_node("BackgroundProps")
	_house(props, "HouseL", "house_c.png", Vector2(90, 208)).scale = Vector2(0.7, 0.7)
	for i in 2:
		_sprite(props, "Pillar%d" % i, BGS + "castle_arch.png", Vector2(330 + i * 110, 208), i == 1, Color(1.25, 1.2, 1.1))
		_hang(props, "Cloth%d" % i, "banner", Vector2(330 + i * 110, 92), 0.05, Color(1.6, 1.55, 1.4))
	_sprite(props, "Arch", ARCH + "castle_arch.png", Vector2(385, 96), false, Color(1.25, 1.2, 1.1))
	_hang(props, "ClothC", "banner", Vector2(385, 60), 0.04, Color(1.6, 1.5, 1.2))
	_sprite(props, "Sign", TOWN + "sign.png", Vector2(250, 208))
	_sprite(props, "Barrel", TOWN + "barrel.png", Vector2(560, 208))
	_lamp(r, "LampA", Vector2(220, 208))
	_lamp(r, "LampB", Vector2(520, 208))
	var it := r.get_node("Objects/Interactables")
	_npc2(it, "martin", "Мартин", Vector2(300, 208), -1.0)
	_phantom(it, "Passer", "ph_man", Vector2(470, 208), 40.0, BARKS_WALK)
	_checkpoint(it, "GateShrine", Vector2(640, 208))
	_entrance(r, "checkpoint", Vector2(610, 208), -1.0)
	var lighting := r.get_node("Lighting")
	_light(lighting, "Sun", Vector2(380, 20), GOLDEN, 0.5, 3.5)
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(0, 60, W * T, 140))
	_c_overlay(r, W, H)
	_ambient(r, ["bird", "wind_gust"], 8.0, 16.0, -18.0)
	_exit(r, "ToOutskirts", Rect2(-20, 0, 24, 208), R11, "from_gate")
	_exit(r, "ToStreet", Rect2(W * T - 4, 0, 24, 208), _p("l2_03_main_street"), "from_gate")
	_entrance(r, "from_outskirts", Vector2(48, 208), 1.0, true)
	_entrance(r, "from_street", Vector2(W * T - 48, 208), -1.0)
	return r


# ================================================================ 3. ГЛАВНАЯ УЛИЦА

func _main_street() -> Node:
	var W := 80
	var H := 22
	var r := _l2("l2_03_main_street", "Главная улица", W, H, AMB_A, "village_a", "village", true)
	var g := _grid(W, H)
	_shell(g, W, H, 19, [], [], false, false)
	# маршрут по крышам (§7.3): навес → крыша первого дома → крыша второго (сундук 01) → мостик → дальше
	_fill(g, 7, 15, 9, 15, "=")          # навес: y = 240
	_fill(g, 7, 11, 13, 11, "=")         # крыша дома 1: y = 176
	_fill(g, 17, 8, 24, 8, "=")          # крыша дома 2: y = 128
	_fill(g, 26, 9, 32, 9, "=")          # верёвочный мостик: y = 144
	_fill(g, 34, 11, 41, 11, "=")        # крыша гостевого дома: y = 176
	_fill(g, 44, 14, 45, 14, "=")        # балкон
	_fill(g, 46, 11, 53, 11, "=")        # крыша дома 4
	_fill(g, 57, 13, 59, 13, "=")
	_fill(g, 63, 8, 70, 8, "=")          # высокая крыша: тройной прыжок или рывок с карниза дома 4
	_terrain(r, g, SRC_TOWN)
	_town_sky(r)
	var props := r.get_node("BackgroundProps")
	_house(props, "House1", "house_a.png", Vector2(160, 304)).scale = Vector2(0.75, 0.75)
	_house(props, "House2", "house_b.png", Vector2(330, 304)).scale = Vector2(0.78, 0.78)
	_house(props, "Guest", "house_c.png", Vector2(600, 304)).scale = Vector2(0.8, 0.8)
	_house(props, "House4", "house_a.png", Vector2(800, 304), true).scale = Vector2(0.75, 0.75)
	_house(props, "House5", "house_b.png", Vector2(1060, 304), true).scale = Vector2(0.82, 0.82)
	_sprite(props, "GuestSign", TOWN + "sign.png", Vector2(650, 304))
	_sprite(props, "Wagon", TOWN + "wagon.png", Vector2(960, 304))
	_sprite(props, "Crates", TOWN + "crate_stack.png", Vector2(470, 304))
	_sprite(props, "Barrel", TOWN + "barrel.png", Vector2(1160, 304))
	for i in 5:
		_lamp(r, "Lamp%d" % i, Vector2(240 + i * 230, 304))
	var it := r.get_node("Objects/Interactables")
	_chest(it, "Chest01Roof", Vector2(360, 128), {"gold": 30}, "Сундук на крыше")
	_door(it, "GuestDoor", Vector2(600, 304), _p("l2_guest_house"), "from_street", "Гостевой дом")
	_phantom(it, "Woman", "ph_woman", Vector2(420, 304), 30.0, BARKS_TIRED, true)
	_phantom(it, "Old", "ph_old", Vector2(760, 304), 26.0, BARKS_WALK)
	_phantom(it, "Beard", "ph_beard", Vector2(1100, 304), 40.0, BARKS_MARKET)
	_light(r.get_node("Lighting"), "Sun", Vector2(640, 30), GOLDEN, 0.45, 4.0)
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(0, 80, W * T, 200))
	_c_overlay(r, W, H)
	_ambient(r, ["bird", "wood_creak"], 8.0, 16.0, -18.0)
	_exit(r, "ToGate", Rect2(-20, 0, 24, 304), _p("l2_02_gate"), "from_street")
	_exit(r, "ToSquare", Rect2(W * T - 4, 0, 24, 304), _p("l2_04_square"), "from_street")
	_entrance(r, "from_gate", Vector2(48, 304), 1.0, true)
	_entrance(r, "from_square", Vector2(W * T - 48, 304), -1.0)
	_entrance(r, "from_guest", Vector2(624, 304), 1.0)
	return r


# ---------------------------------------------------------------- гостевой дом (необязательный)

func _guest_house() -> Node:
	var W := 30
	var H := 18
	var r := _l2("l2_guest_house", "Гостевой дом", W, H, Color(0.86, 0.76, 0.64), "village_a", "", true, Color(0.5, 0.52, 0.62))
	var g := _grid(W, H)
	_shell(g, W, H, 15)
	_fill(g, 2, 9, 19, 10)               # второй этаж: y = 144
	_fill(g, 21, 12, 24, 12, "=")        # лестничная площадка: y = 192
	_terrain(r, g, SRC_TOWN, Rect2i(2, 2, W - 4, 13))
	var props := r.get_node("BackgroundProps")
	_sprite(props, "Table", S6 + "table_notes.png", Vector2(300, 240)).scale = Vector2(2, 2)
	_sprite(props, "Shelf", S6 + "bookshelf.png", Vector2(200, 240))
	_sprite(props, "Window", BGS + "castle_window.png", Vector2(380, 230), false, Color(1.1, 1.05, 0.95)).scale = Vector2(0.5, 0.5)
	_sprite(props, "Bed", PROPS + "town_crate.png", Vector2(120, 144), false, Color(0.9, 0.8, 0.75)).scale = Vector2(1.4, 0.8)
	_candles(props, "Candle", Vector2(286, 208), 2)
	var it := r.get_node("Objects/Interactables")
	_door(it, "StreetDoor", Vector2(40, 240), _p("l2_03_main_street"), "from_guest", "Улица")
	_npc2(it, "martha", "Марта", Vector2(150, 240), 1.0)
	_lore_book(it, "SupplyOrder", Vector2(300, 208), "a2_supply_order", "letter")
	_chest2(it, "Chest03Room", Vector2(60, 144), {"bandage": 2, "herb_bundle": 1, "gold": 20}, "Сундук в верхней комнате",
		{"any": [{"flag": "martha_met"}, {"flag": "martha_house_told"}]}, "Чужая комната. Сначала стоит спросить хозяйку.")
	var lighting := r.get_node("Lighting")
	_light(lighting, "Hearth", Vector2(300, 200), WARM, 0.9, 1.2, true)
	_light(lighting, "Upstairs", Vector2(120, 100), CANDLE, 0.6, 0.9, true)
	_entrance(r, "from_street", Vector2(70, 240), 1.0, true)
	return r


# ================================================================ 4. ПЛОЩАДЬ ТИХОГО СВЕТА

func _square() -> Node:
	var W := 72
	var H := 22
	var r := _l2("l2_04_square", "Площадь Тихого Света", W, H, AMB_A, "village_a", "village", true)
	r.set(&"checkpoint_entrance", &"checkpoint")
	var g := _grid(W, H)
	_shell(g, W, H, 19, [], [], false, false)
	_fill(g, 30, 16, 37, 18)             # сцена для проповедей: y = 256
	_fill(g, 12, 14, 16, 14, "=")        # навес рынка
	_terrain(r, g, SRC_TOWN)
	_town_sky(r)
	var props := r.get_node("BackgroundProps")
	_sprite(props, "Statue", BGS + "castle_statue.png", Vector2(536, 256), false, Color(1.15, 1.1, 1.0))
	_hang(props, "PulpitCloth", "banner", Vector2(536, 150), 0.03, Color(1.5, 1.45, 1.3))
	_sprite(props, "Stall", TOWN + "wagon.png", Vector2(180, 304))
	_sprite(props, "Crates", TOWN + "crate_stack.png", Vector2(260, 304))
	_house(props, "Grandma", "house_c.png", Vector2(760, 304)).scale = Vector2(0.75, 0.75)
	_house(props, "Office", "house_a.png", Vector2(960, 304), true).scale = Vector2(0.75, 0.75)
	_sprite(props, "TowerFoot", BGS + "castle_gate.png", Vector2(1090, 304), false, Color(0.9, 0.88, 0.85))
	var a := _cond(props, "FountainA", {"village": ["A", "B"]}, 1.2)
	_sprite(a, "Fountain", TOWN + "well.png", Vector2(370, 304), false, Color(1.15, 1.15, 1.2))
	_particles(a, "Spray", "motes", Rect2(350, 250, 40, 30))
	var c := _cond(props, "FountainC", {"village": ["C"]}, 1.2)
	_sprite(c, "Dry", TOWN + "well.png", Vector2(370, 304), false, Color(0.55, 0.55, 0.62))
	for i in 3:
		_lamp(r, "Lamp%d" % i, Vector2(120 + i * 400, 304))
	var it := r.get_node("Objects/Interactables")
	_npc2(it, "ella", "Элла", Vector2(410, 304), -1.0, {}, 0.72)
	_npc2(it, "traveler", "Путник", Vector2(680, 304), -1.0, {"flag": "grandmother_house_visited"})
	_phantom(it, "Merchant", "ph_beard", Vector2(200, 304), 12.0, BARKS_MARKET)
	_phantom(it, "Buyer", "ph_woman", Vector2(290, 304), 36.0, BARKS_TIRED, true)
	_phantom(it, "Listener", "ph_old", Vector2(620, 304), 20.0, BARKS_WALK, true)
	_door(it, "GrandmaDoor", Vector2(760, 304), _p("l2_05_grandmother_house"), "from_square", "Дом бабушки")
	_door(it, "OfficeDoor", Vector2(960, 304), _p("l2_elder_office"), "from_square", "Дом старосты")
	_checkpoint(it, "SquareShrine", Vector2(470, 304))
	_entrance(r, "checkpoint", Vector2(440, 304), 1.0)
	# сокращение §7.8: лестница с колокольни (после рычага наверху)
	var lad := _cond(it, "BellLadder", {"flag": "bell_ladder_down"})
	for i in 4:
		_sprite(lad, "Rung%d" % i, ARCH + "castle_chain.png", Vector2(1090, 304 - i * 64), false, Color(0.75, 0.6, 0.45))
	_door(lad, "LadderUp", Vector2(1120, 304), _p("l2_08_bell_tower"), "from_ladder", "Лестница колокольни", {}, "", false, ARCH + "castle_steps_a.png")
	_light(r.get_node("Lighting"), "Sun", Vector2(560, 30), GOLDEN, 0.5, 4.0)
	_light(r.get_node("Lighting"), "Pulpit", Vector2(536, 200), HOLY, 0.5, 1.4)
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(0, 80, W * T, 200))
	_c_overlay(r, W, H)
	_ambient(r, ["bird", "bell_far"], 9.0, 18.0, -18.0)
	_exit(r, "ToStreet", Rect2(-20, 0, 24, 304), _p("l2_03_main_street"), "from_square")
	_exit(r, "ToChapel", Rect2(W * T - 4, 0, 24, 304), _p("l2_06_chapel"), "from_square")
	_entrance(r, "from_street", Vector2(48, 304), 1.0, true)
	_entrance(r, "from_chapel", Vector2(W * T - 48, 304), -1.0)
	_entrance(r, "from_grandmother", Vector2(790, 304), 1.0)
	_entrance(r, "from_office", Vector2(990, 304), -1.0)
	_entrance(r, "from_ladder", Vector2(1060, 304), -1.0)
	return r


func _elder_office() -> Node:
	var W := 24
	var H := 14
	var r := _l2("l2_elder_office", "Дом старосты", W, H, Color(0.82, 0.74, 0.64), "village_a", "", true, Color(0.46, 0.48, 0.58))
	var g := _grid(W, H)
	_shell(g, W, H, 11)
	_terrain(r, g, SRC_TOWN, Rect2i(2, 2, W - 4, 9))
	var props := r.get_node("BackgroundProps")
	_sprite(props, "Desk", S6 + "table_notes.png", Vector2(250, 176)).scale = Vector2(2, 2)
	_sprite(props, "Shelf", S6 + "bookshelf.png", Vector2(320, 176))
	_sprite(props, "ShelfB", S6 + "bookshelf.png", Vector2(354, 176))
	_candles(props, "Candle", Vector2(236, 144), 2)
	var it := r.get_node("Objects/Interactables")
	_door(it, "SquareDoor", Vector2(40, 176), _p("l2_04_square"), "from_office", "Площадь")
	_npc2(it, "stefan", "Стефан", Vector2(210, 176), -1.0, {"not_flag": "village_illusion_disabled"})
	_light(r.get_node("Lighting"), "Desk", Vector2(250, 130), CANDLE, 0.8, 1.0, true)
	_entrance(r, "from_square", Vector2(70, 176), 1.0, true)
	return r


# ================================================================ 5. ДОМ БАБУШКИ

func _grandmother() -> Node:
	var W := 36
	var H := 14
	var r := _l2("l2_05_grandmother_house", "Дом бабушки", W, H, Color(0.84, 0.74, 0.62), "grandmother", "", true, Color(0.5, 0.5, 0.6), "grandmother")
	var g := _grid(W, H)
	_shell(g, W, H, 11)
	_fill(g, 18, 2, 18, 6)               # перегородка кухня | спальня (проём снизу)
	_terrain(r, g, SRC_TOWN, Rect2i(2, 2, W - 4, 9))
	var props := r.get_node("BackgroundProps")
	_sprite(props, "Window", BGS + "castle_window.png", Vector2(90, 150), false, Color(1.15, 1.08, 0.95)).scale = Vector2(0.55, 0.55)
	_sprite(props, "Table", S6 + "table_notes.png", Vector2(160, 176)).scale = Vector2(2.2, 2.0)
	_sprite(props, "Shelf", S6 + "bookshelf.png", Vector2(250, 176))
	_sprite(props, "Bed", PROPS + "town_crate.png", Vector2(390, 176), false, Color(0.95, 0.85, 0.8)).scale = Vector2(1.6, 0.7)
	_sprite(props, "SisterBed", PROPS + "town_crate.png", Vector2(330, 176), false, Color(0.85, 0.8, 0.9)).scale = Vector2(1.2, 0.6)
	_sprite(props, "SisterSack", S6 + "sack.png", Vector2(306, 176))
	_sprite(props, "Wardrobe", S6 + "bookshelf.png", Vector2(500, 176), false, Color(0.8, 0.65, 0.5)).scale = Vector2(1.3, 1.4)
	var it := r.get_node("Objects/Interactables")
	_lantern(it, "GrandmaLamp", Vector2(196, 144))
	_story_item(it, "SisterRibbon", Vector2(150, 144), "sister_ribbon", "Лента", ["sister_ribbon_found"])
	_chest(it, "Chest02Wardrobe", Vector2(460, 176), {"pilgrim_robe": 1}, "Сундук у шкафа")
	_door(it, "SquareDoor", Vector2(40, 176), _p("l2_04_square"), "from_grandmother", "Площадь")
	var o := r.get_node("Objects")
	# §7.5: без монолога — музыка дома при входе, остановка героя у места сестры, флаг осмотра
	_flag_trigger(o, "Enter", Rect2(60, 112, 40, 64), [], "grandmother")
	_flag_trigger(o, "SisterCorner", Rect2(300, 112, 40, 64), ["grandmother_house_visited"], "", 1.6)
	var lighting := r.get_node("Lighting")
	_light(lighting, "Window", Vector2(90, 110), Color(1.0, 0.9, 0.75), 0.5, 1.4)
	_light(lighting, "Bedroom", Vector2(400, 110), CANDLE, 0.35, 1.2, true)
	_particles(r.get_node("AtmosphericEffects"), "Dust", "dust", Rect2(40, 60, W * T - 80, 100))
	_entrance(r, "from_square", Vector2(70, 176), 1.0, true)
	return r


# ================================================================ 6. ЧАСОВНЯ БЛАГОДАТИ

func _chapel() -> Node:
	var W := 64
	var H := 30
	var r := _l2("l2_06_chapel", "Часовня Благодати", W, H, Color(0.86, 0.76, 0.62), "chapel", "", true, Color(0.46, 0.5, 0.64), "chapel")
	var g := _grid(W, H)
	_shell(g, W, H, 28, [17, 20], [17, 20])
	_fill(g, 0, 8, 1, 11, ".")           # верхний левый проём — сокращение из Сада покоя
	_fill(g, 2, 21, 16, 22)              # главный пол: y = 336 (провал 17–19 — вниз, к боковой комнате)
	_fill(g, 20, 21, W - 3, 22)
	_fill(g, 20, 23, W - 3, 27)          # под залом — камень
	_fill(g, 13, 23, 14, 23)             # стена боковой комнаты (ниже — ложная фреска)
	_fill(g, 16, 25, 19, 25, "=")        # подъём из нижнего яруса: y = 400
	_fill(g, 2, 12, 9, 12)               # левый уступ к Саду: y = 192
	_fill(g, 9, 17, 12, 17, "=")
	_fill(g, 22, 18, 25, 18, "=")        # к верхнему правому балкону
	_fill(g, 28, 15, 31, 15, "=")
	_fill(g, 35, 12, 38, 12, "=")
	_fill(g, 46, 9, W - 3, 10)           # балкон: y = 144
	_terrain(r, g, SRC_CHURCH, Rect2i(2, 2, W - 4, 19))
	_church_back(r, W, 336)
	var props := r.get_node("BackgroundProps")
	for i in 6:
		_sprite(props, "Pew%d" % i, PROPS + "church_balustrade.png", Vector2(380 + i * 90, 336), false, Color(0.75, 0.55, 0.4))
	_sprite(props, "Altar", BGS + "church_altar.png", Vector2(860, 336), false, Color(1.1, 1.0, 0.9))
	var cand := _candles(props, "Candle", Vector2(830, 304), 5, 12.0)
	_hang(props, "ClothA", "banner", Vector2(300, 40), 0.03, Color(1.5, 1.45, 1.3))
	_hang(props, "ClothB", "banner", Vector2(700, 40), 0.03, Color(1.5, 1.45, 1.3))
	var it := r.get_node("Objects/Interactables")
	var o := r.get_node("Objects")
	# §24: LUMEN — страница на верхнем правом балконе, рядом наставление о сдвиге букв
	_note(it, "PageLumen", Vector2(970, 144), "Страница гримуара", "", "page_lumen")
	_sprite(props, "Lectern", S6 + "lectern.png", Vector2(900, 144))
	_lore_book(it, "FiveSteps", Vector2(900, 120), "a2_five_steps", "book_stack")
	_lore_book(it, "Promise", Vector2(760, 336), "a2_promise_of_protection", "letter")
	# первое применение: фреска на правой стене скрывает проход в Жилые кварталы
	_illusion(o, "RightFresco", Rect2(992, 272, 32, 64), BGS + "church_niche.png", Color(1.1, 0.95, 0.75), true,
		"Фреска рассыпалась светом. За ней — проход.", "chapel_fresco_revealed", 25)
	# сундук 04: нижняя левая боковая комната за ложным изображением
	_illusion(o, "SideFresco", Rect2(208, 384, 32, 64), BGS + "church_niche.png", Color(0.95, 0.85, 0.7), true, "", "", 15)
	_chest(it, "Chest04Censer", Vector2(110, 448), {"censer_mace": 1}, "Сундук ризницы")
	# Тайный архив: дверь в центре, открывается после проявления скрытого знака
	var glyph := _glow_sprite(o, "ArchiveGlyph", Vector2(548, 300), Color(1.0, 0.85, 0.45), Vector2(22, 22))
	_illusion(o, "ArchiveSigil", Rect2(536, 288, 24, 24), BGS + "castle_brick.png", Color(0.75, 0.68, 0.62), false,
		"На камне проступил знак. Замок двери щёлкнул.", "", 20, [glyph])
	_door(it, "ArchiveDoor", Vector2(512, 336), _p("l2_secret_archive"), "from_chapel", "Дверь архива",
		{"done": "illusion/l2_06_chapel/ArchiveSigil"}, "Дверь без ручки и замочной скважины. Рядом на камне — едва заметный стёртый след.")
	# сокращение из Сада покоя (§7.11): отсюда не открыть
	var sc := _shortcut(it, "GardenShortcut", Vector2(56, 192), -1.0)
	sc.set(&"shared_key", "garden_chapel")
	_enemy(o, "servant_of_grace", "Servant1", Vector2(620, 336), -1.0)
	_enemy(o, "servant_of_grace", "Servant2", Vector2(760, 336), -1.0)
	var lighting := r.get_node("Lighting")
	_light(lighting, "Altar", Vector2(860, 250), HOLY, 0.8, 1.6, true)
	_light(lighting, "Balcony", Vector2(940, 100), CANDLE, 0.6, 1.0, true)
	_light(lighting, "Nave", Vector2(400, 200), GOLDEN, 0.4, 2.6)
	_light(lighting, "Side", Vector2(100, 420), CANDLE, 0.4, 0.8, true)
	_dark_room(r, W, H)
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(300, 120, 600, 200))
	_ambient(r, ["choir_far", "wood_creak"], 10.0, 18.0, -18.0)
	_exit(r, "ToSquare", Rect2(-20, 272, 24, 64), _p("l2_04_square"), "from_chapel")
	_exit(r, "ToQuarters", Rect2(W * T - 4, 272, 24, 64), _p("l2_07_quarters"), "from_chapel")
	_exit(r, "ToGarden", Rect2(-20, 128, 24, 64), _p("l2_11_garden"), "from_chapel")
	_entrance(r, "from_square", Vector2(48, 336), 1.0, true)
	_entrance(r, "from_quarters", Vector2(W * T - 48, 336), -1.0)
	_entrance(r, "from_garden", Vector2(24, 192), 1.0)
	_entrance(r, "from_archive", Vector2(540, 336), 1.0)
	return r


func _archive() -> Node:
	var W := 30
	var H := 14
	var r := _l2("l2_secret_archive", "Тайный архив", W, H, Color(0.62, 0.56, 0.5), "chapel", "")
	var g := _grid(W, H)
	_shell(g, W, H, 11)
	_fill(g, 10, 7, 13, 7, "=")
	_terrain(r, g, SRC_CHURCH, Rect2i(2, 2, W - 4, 9))
	var props := r.get_node("BackgroundProps")
	for i in 5:
		_sprite(props, "Shelf%d" % i, S6 + "bookshelf.png", Vector2(110 + i * 56, 176), i % 2 == 1, Color(0.85, 0.8, 0.75))
	_candles(props, "Candle", Vector2(180, 112), 2)
	var it := r.get_node("Objects/Interactables")
	_door(it, "ChapelDoor", Vector2(40, 176), _p("l2_06_chapel"), "from_archive", "Часовня")
	_lore_book(it, "SequentialKeys", Vector2(300, 176), "a2_sequential_keys", "book_stack")
	_chest(it, "Chest05Grimoire", Vector2(430, 176), {"reflected_light_grimoire": 1}, "Сундук архива")
	_light(r.get_node("Lighting"), "Candle", Vector2(190, 90), CANDLE, 0.8, 1.2, true)
	_light(r.get_node("Lighting"), "Far", Vector2(420, 120), CANDLE, 0.4, 0.8, true)
	_dark_room(r, W, H)
	_entrance(r, "from_chapel", Vector2(70, 176), 1.0, true)
	return r


# ================================================================ 7. ЖИЛЫЕ КВАРТАЛЫ

func _quarters() -> Node:
	var W := 96
	var H := 30
	var r := _l2("l2_07_quarters", "Жилые кварталы", W, H, AMB_A.darkened(0.05), "village_a", "village", true)
	var g := _grid(W, H)
	_shell(g, W, H, 27, [], [], false, false)
	_fill(g, 8, 22, 16, 22, "=")         # балкон: y = 352
	_fill(g, 20, 17, 30, 18)             # крыша: y = 272
	_fill(g, 31, 17, 40, 17, "=")        # мостик
	_fill(g, 44, 13, 56, 14)             # крыша: y = 208
	_fill(g, 57, 13, 64, 13, "=")
	_fill(g, 68, 10, 80, 11)             # крыша: y = 160
	_fill(g, 81, 10, W - 1, 10, "=")     # переход к Колокольне
	_fill(g, 36, 24, 40, 24, "=")        # к мостику с улицы
	_fill(g, 41, 20, 43, 20, "=")
	_fill(g, 60, 18, 63, 18, "=")        # обход снизу
	_fill(g, 84, 14, 87, 14, "=")        # с тройным прыжком — сразу на крышу
	_terrain(r, g, SRC_TOWN)
	_town_sky(r)
	var props := r.get_node("BackgroundProps")
	var hx := [120, 330, 560, 800, 1010, 1240, 1440]
	var ht := ["house_a.png", "house_b.png", "house_c.png", "house_a.png", "house_b.png", "house_c.png", "house_a.png"]
	for i in hx.size():
		_house(props, "House%d" % i, ht[i], Vector2(hx[i], 432), i % 2 == 1).scale = Vector2(0.85, 0.85)
	_sprite(props, "Crates", TOWN + "crate_stack.png", Vector2(700, 432))
	_sprite(props, "Barrel", TOWN + "barrel.png", Vector2(1330, 432))
	for i in 4:
		_lamp(r, "Lamp%d" % i, Vector2(260 + i * 340, 432))
	var it := r.get_node("Objects/Interactables")
	_door(it, "WorkshopDoor", Vector2(200, 432), _p("l2_icon_workshop"), "from_quarters", "Мастерская иконописца")
	_door(it, "HerbalistDoor", Vector2(560, 432), _p("l2_herbalist_house"), "from_quarters", "Дом травницы")
	_door(it, "StoreDoor", Vector2(1100, 432), _p("l2_storehouses"), "from_quarters", "Склады")
	_door(it, "WellDoor", Vector2(800, 208), _p("l2_reflection_well"), "from_quarters", "Колодец отражений")
	_phantom(it, "Washer", "ph_woman", Vector2(400, 432), 30.0, BARKS_TIRED, true)
	_phantom(it, "Walker", "ph_man", Vector2(1260, 432), 40.0, BARKS_WALK)
	var o := r.get_node("Objects")
	# §27.1: здесь впервые появляются служители Люция
	_enemy(o, "servant_of_grace", "Servant1", Vector2(460, 432), -1.0)
	_enemy(o, "servant_of_grace", "Servant2", Vector2(920, 432), -1.0)
	_enemy(o, "servant_of_grace", "BridgeServant", Vector2(580, 272), -1.0)
	var c := _cond(o, "UndeadC", {"village": ["C"]})
	_enemy(c, "village_undead", "Undead1", Vector2(320, 432), -1.0)
	_enemy(c, "village_undead", "Undead2", Vector2(700, 432), -1.0)
	_enemy(c, "village_undead", "Undead3", Vector2(1360, 432), -1.0)
	_light(r.get_node("Lighting"), "Sun", Vector2(760, 40), GOLDEN, 0.4, 5.0)
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(0, 100, W * T, 300))
	_c_overlay(r, W, H)
	_ambient(r, ["wood_creak", "bird"], 8.0, 16.0, -18.0)
	_exit(r, "ToChapel", Rect2(-20, 0, 24, 432), _p("l2_06_chapel"), "from_quarters")
	_exit(r, "ToBell", Rect2(W * T - 4, 64, 24, 96), _p("l2_08_bell_tower"), "from_quarters")
	_entrance(r, "from_chapel", Vector2(48, 432), 1.0, true)
	_entrance(r, "from_bell", Vector2(W * T - 40, 160), -1.0)
	_entrance(r, "from_workshop", Vector2(230, 432), 1.0)
	_entrance(r, "from_herbalist", Vector2(590, 432), 1.0)
	_entrance(r, "from_store", Vector2(1130, 432), 1.0)
	_entrance(r, "from_well", Vector2(830, 208), 1.0)
	return r


func _workshop() -> Node:
	var W := 32
	var H := 20
	var r := _l2("l2_icon_workshop", "Мастерская иконописца", W, H, Color(0.8, 0.72, 0.62), "village_a", "", true, Color(0.46, 0.48, 0.6))
	var g := _grid(W, H)
	_shell(g, W, H, 17)
	_fill(g, 12, 10, W - 3, 11)          # верхняя комната: y = 160
	_fill(g, 6, 14, 9, 14, "=")
	_fill(g, 21, 2, 22, 5)               # стена за полотном (проём 6–9 — иллюзия)
	_terrain(r, g, SRC_TOWN, Rect2i(2, 2, W - 4, 15))
	var props := r.get_node("BackgroundProps")
	_sprite(props, "Table", S6 + "table_notes.png", Vector2(300, 272)).scale = Vector2(2, 2)
	_sprite(props, "Lectern", S6 + "lectern.png", Vector2(240, 272))
	_sprite(props, "IconA", BGS + "church_window.png", Vector2(400, 272), false, Color(1.0, 0.85, 0.65)).scale = Vector2(0.45, 0.45)
	_candles(props, "Candle", Vector2(280, 240), 3)
	var it := r.get_node("Objects/Interactables")
	_door(it, "QuartersDoor", Vector2(40, 272), _p("l2_07_quarters"), "from_workshop", "Кварталы")
	_illusion(r.get_node("Objects"), "BigCanvas", Rect2(336, 96, 32, 64), BGS + "church_niche.png", Color(1.15, 0.95, 0.7), true,
		"Полотно исчезло. За ним — дверь.", "", 20)
	_chest(it, "Chest06Rose", Vector2(440, 160), {"white_rose": 1}, "Сундук иконописца")
	_light(r.get_node("Lighting"), "Lamp", Vector2(280, 210), CANDLE, 0.8, 1.2, true)
	_light(r.get_node("Lighting"), "Upper", Vector2(300, 110), CANDLE, 0.5, 1.0, true)
	_dark_room(r, W, H)
	_entrance(r, "from_quarters", Vector2(70, 272), 1.0, true)
	return r


func _herbalist() -> Node:
	var W := 28
	var H := 14
	var r := _l2("l2_herbalist_house", "Заброшенный дом травницы", W, H, Color(0.7, 0.72, 0.62), "village_a", "", true, Color(0.44, 0.5, 0.56))
	var g := _grid(W, H)
	_shell(g, W, H, 11)
	_terrain(r, g, SRC_TOWN, Rect2i(2, 2, W - 4, 9))
	var props := r.get_node("BackgroundProps")
	_sprite(props, "Table", S6 + "table_notes.png", Vector2(250, 176)).scale = Vector2(2, 2)
	for i in 4:
		_sprite(props, "Herb%d" % i, PROPS + "cemetery_grass.png", Vector2(120 + i * 26, 70), i % 2 == 1, Color(0.7, 0.85, 0.6)).flip_v = true
	_sprite(props, "SackA", S6 + "sack.png", Vector2(300, 176))
	_sprite(props, "SackB", S6 + "sack.png", Vector2(318, 176), true)
	_sprite(props, "Cabinet", S6 + "bookshelf.png", Vector2(400, 176), false, Color(0.7, 0.6, 0.5)).scale = Vector2(1.2, 1.3)
	var it := r.get_node("Objects/Interactables")
	_door(it, "QuartersDoor", Vector2(40, 176), _p("l2_07_quarters"), "from_herbalist", "Кварталы")
	_npc2(it, "greta", "Грета", Vector2(200, 176), -1.0)
	_chest2(it, "Chest07Cabinet", Vector2(370, 176), {"quiet_breath_amulet": 1}, "Закрытый шкаф", {"flag": "greta_met"}, "Шкаф заперт.")
	_light(r.get_node("Lighting"), "Lamp", Vector2(250, 130), CANDLE, 0.6, 1.0, true)
	_dark_room(r, W, H)
	_entrance(r, "from_quarters", Vector2(70, 176), 1.0, true)
	return r


func _storehouses() -> Node:
	var W := 48
	var H := 26
	var r := _l2("l2_storehouses", "Деревенские склады", W, H, Color(0.7, 0.66, 0.6), "village_a", "", true, Color(0.44, 0.48, 0.58))
	var g := _grid(W, H)
	_shell(g, W, H, 23)
	_fill(g, 30, 19, 34, 19, "=")        # деревянный настил вверх (сундук 09)
	_fill(g, 36, 15, 40, 15, "=")
	_fill(g, 30, 11, 34, 11, "=")
	_fill(g, 38, 7, 45, 7, "=")
	_terrain(r, g, SRC_TOWN, Rect2i(2, 2, W - 4, 21))
	var props := r.get_node("BackgroundProps")
	for i in 6:
		_sprite(props, "Crates%d" % i, TOWN + "crate_stack.png", Vector2(110 + i * 70, 368), i % 2 == 1, Color(0.8, 0.75, 0.7))
	_sprite(props, "Barrels", TOWN + "barrel.png", Vector2(560, 368))
	_sprite(props, "SackA", S6 + "sack.png", Vector2(600, 368))
	var it := r.get_node("Objects/Interactables")
	_door(it, "QuartersDoor", Vector2(40, 368), _p("l2_07_quarters"), "from_store", "Кварталы")
	var enc := _encounter(r, "GuardFight", Rect2(180, 304, 32, 64))
	enc.set(&"permanent", true)
	enc.set(&"music", &"fight")
	enc.set(&"after_music", &"")
	var en := enc.get_node("Enemies")
	_wave_enemy(en, "servant_of_grace", "Guard1", Vector2(380, 368), 0)
	_wave_enemy(en, "servant_of_grace", "Guard2", Vector2(460, 368), 0)
	_wave_enemy(en, "bell_guard", "Warden", Vector2(420, 368), 1)
	_chest2(it, "Chest08Armor", Vector2(520, 368), {"church_guard_armor": 1}, "Сундук стражи",
		{"done": "l2_storehouses/GuardFight/cleared"}, "Сундук прикован цепью к стене.")
	_chest(it, "Chest09Loft", Vector2(670, 112), {"gold": 50}, "Сундук на настиле")
	_light(r.get_node("Lighting"), "Lamp", Vector2(300, 300), WARM, 0.7, 1.4, true)
	_light(r.get_node("Lighting"), "Loft", Vector2(660, 80), CANDLE, 0.4, 1.0, true)
	_dark_room(r, W, H)
	_entrance(r, "from_quarters", Vector2(70, 368), 1.0, true)
	return r


func _well() -> Node:
	var W := 32
	var H := 36
	var r := _l2("l2_reflection_well", "Колодец отражений", W, H, Color(0.56, 0.62, 0.72), "cavern", "water")
	var g := _grid(W, H)
	_shell(g, W, H, 33)
	_fill(g, 2, 6, 12, 6)                # верхний уступ у входа: y = 96
	_fill(g, 14, 10, 17, 10, "=")
	_fill(g, 6, 14, 9, 14, "=")
	_fill(g, 2, 18, 10, 18)              # средний уровень: y = 288
	_fill(g, 22, 11, 29, 11)             # потолок ниши
	_fill(g, 22, 18, 29, 18)             # пол ниши: y = 288
	_fill(g, 17, 20, 19, 20, "=")
	_fill(g, 10, 22, 14, 22, "=")
	_fill(g, 20, 26, 24, 26, "=")
	_fill(g, 18, 30, 22, 30, "=")
	_fill(g, 8, 25, 9, 28)               # стена тайной нижней комнаты (ниже — иллюзия)
	_terrain(r, g, SRC_CASTLE, Rect2i(2, 2, W - 4, 31))
	var it := r.get_node("Objects/Interactables")
	var o := r.get_node("Objects")
	_door(it, "QuartersDoor", Vector2(40, 96), _p("l2_07_quarters"), "from_well", "Наверх")
	# сундук 10: кристалл в нише за решёткой — Resilio рикошетом через потолок ниши
	var gate := _gate(o, "NicheGate", Vector2(360, 288))
	_mechanism(o, "NicheCrystal", Vector2(440, 260), "orb", "niche", [gate], "Кристалл отзывается только на отражённую сферу.")
	_chest(it, "Chest10Ring", Vector2(424, 288), {"reflected_light_ring": 1}, "Сундук в нише")
	# сундук 11: иллюзорная стена нижней комнаты, страница IMAGO и копия трактата о Виженере
	_illusion(o, "LowerWall", Rect2(128, 464, 32, 64), BGS + "castle_brick.png", Color(0.62, 0.66, 0.74), true,
		"Стена растворилась. За ней — тесная комната.", "", 20)
	_chest(it, "Chest11Imago", Vector2(56, 528), {"page_imago": 1}, "Сундук в тайной комнате")
	_lore_book(it, "KeysCopy", Vector2(96, 528), "a2_sequential_keys_copy", "book_stack")
	_water(r.get_node("Objects/Decorations"), "Water", Rect2(160, 520, W * T - 192, 12))
	var lighting := r.get_node("Lighting")
	_light(lighting, "Top", Vector2(120, 60), COLD, 0.5, 1.5)
	_light(lighting, "Water", Vector2(300, 500), AETHER, 0.5, 2.0)
	_light(lighting, "Niche", Vector2(430, 240), Color(0.62, 0.5, 1.0), 0.35, 0.8)
	_particles(r.get_node("AtmosphericEffects"), "Drips", "dust", Rect2(40, 40, W * T - 80, 480))
	_ambient(r, ["drip"], 3.0, 7.0, -16.0)
	_entrance(r, "from_quarters", Vector2(70, 96), 1.0, true)
	return r


# ================================================================ 8. КОЛОКОЛЬНЯ

func _bell(parent: Node, name: String, top: Vector2, s := 1.0) -> void:
	var p := Polygon2D.new()
	p.position = top
	p.polygon = PackedVector2Array([Vector2(-4, 0), Vector2(4, 0), Vector2(8, 6), Vector2(10, 18), Vector2(14, 24),
		Vector2(-14, 24), Vector2(-10, 18), Vector2(-8, 6)])
	p.scale = Vector2(s, s)
	p.color = Color(0.62, 0.46, 0.26)
	_add(parent, p, name)
	var rope := _sprite(parent, name + "Chain", ARCH + "castle_chain.png", top, false, Color(0.7, 0.6, 0.5))
	rope.scale = Vector2(0.6, 0.5)


func _bell_tower() -> Node:
	var W := 40
	var H := 56
	var r := _l2("l2_08_bell_tower", "Колокольня", W, H, Color(0.8, 0.74, 0.66), "bell_tower", "wind", true, Color(0.44, 0.5, 0.64), "bell_tower")
	var g := _grid(W, H)
	_shell(g, W, H, 53, [49, 52], [5, 8])
	_fill(g, 26, 49, 31, 49, "=")        # подъём (каждые 4 ряда — двойной прыжок)
	_fill(g, 14, 45, 19, 45, "=")
	_fill(g, 4, 41, 9, 41, "=")
	_fill(g, 16, 37, 21, 37, "=")
	_fill(g, 28, 33, 33, 33, "=")
	_fill(g, 18, 29, 22, 29, "=")
	_fill(g, 2, 29, 14, 30)              # средняя площадка: y = 464 (дом звонаря)
	_fill(g, 6, 25, 10, 25, "=")
	_fill(g, 16, 21, 20, 21, "=")
	_fill(g, 26, 17, 31, 17, "=")
	_fill(g, 16, 13, 20, 13, "=")
	_fill(g, 32, 23, 35, 23, "=")        # с тройным прыжком — короче по правой стороне
	_fill(g, 2, 9, 14, 10)               # верхний этаж: y = 144
	_fill(g, 15, 9, 23, 9, "=")
	_fill(g, 24, 9, W - 3, 10)
	_terrain(r, g, SRC_CHURCH, Rect2i(2, 2, W - 4, 51))
	var props := r.get_node("BackgroundProps")
	for i in 4:
		_sprite(props, "Window%d" % i, BGS + "castle_window.png", Vector2(160 + (i % 2) * 320, 800 - i * 200), false, Color(1.1, 1.05, 0.95)).scale = Vector2(0.6, 0.6)
	var bells := _node2d(props, "Bells")
	_bell(bells, "BellA", Vector2(200, 40), 1.6)
	_bell(bells, "BellB", Vector2(330, 40), 2.2)
	_bell(bells, "BellC", Vector2(460, 40), 1.4)
	for i in 3:
		_sprite(props, "Chain%d" % i, ARCH + "castle_chain.png", Vector2(120 + i * 200, 560), false, Color(0.7, 0.6, 0.5))
	var it := r.get_node("Objects/Interactables")
	var o := r.get_node("Objects")
	_door(it, "BellringerDoor", Vector2(48, 464), _p("l2_bellringer_house"), "from_bell", "Дом звонаря", {}, "", true)
	# §24: VINCULA — страница наверху, рядом записка о зеркальных буквах (Атбаш)
	_note(it, "PageVincula", Vector2(560, 144), "Страница гримуара", "", "page_vincula")
	_lore_book(it, "MirrorLetters", Vector2(510, 144), "a2_mirror_letters", "letter")
	var gate := _gate(o, "HospiceGate", Vector2(600, 144))
	var mech := _mechanism(o, "BellSwitch", Vector2(330, 84), "chain", "bell", [gate], "Переключатель высоко под колоколами — рукой не достать.")
	mech.set(&"set_flag", "bell_mechanism_on")
	# первое большое сокращение: рычаг опускает лестницу к Площади
	_lever(it, "LadderLever", Vector2(96, 144), "bell_ladder_down", [], "Лестница с грохотом опустилась до самой площади.")
	var lad := _cond(it, "LadderDown", {"flag": "bell_ladder_down"})
	_door(lad, "LadderToSquare", Vector2(48, 144), _p("l2_04_square"), "from_ladder", "Лестница на площадь", {}, "", false, ARCH + "castle_steps_a.png")
	_enemy(o, "bell_guard", "GuardLow", Vector2(420, 848), -1.0)
	_enemy(o, "choir_sister", "ChoirMid", Vector2(150, 464), 1.0)
	_enemy(o, "choir_sister", "ChoirHigh", Vector2(460, 272), -1.0)
	_enemy(o, "bell_guard", "GuardTop", Vector2(440, 144), -1.0)
	var lighting := r.get_node("Lighting")
	for i in 4:
		_light(lighting, "Window%d" % i, Vector2(160 + (i % 2) * 320, 720 - i * 200), GOLDEN, 0.45, 1.6)
	_light(lighting, "Belfry", Vector2(330, 60), HOLY, 0.5, 2.0)
	_particles(r.get_node("AtmosphericEffects"), "Dust", "dust", Rect2(40, 40, W * T - 80, H * T - 80))
	_ambient(r, ["bell_far", "wood_creak", "chain_clink"], 7.0, 14.0, -16.0)
	_exit(r, "ToQuarters", Rect2(-20, 784, 24, 64), _p("l2_07_quarters"), "from_bell")
	_exit(r, "ToHospice", Rect2(W * T - 4, 80, 24, 64), _p("l2_09_hospice"), "from_bell")
	_entrance(r, "from_quarters", Vector2(48, 848), 1.0, true)
	_entrance(r, "from_hospice", Vector2(W * T - 48, 144), -1.0)
	_entrance(r, "from_ladder", Vector2(72, 144), 1.0)
	_entrance(r, "from_bellringer", Vector2(80, 464), 1.0)
	return r


func _bellringer() -> Node:
	var W := 26
	var H := 14
	var r := _l2("l2_bellringer_house", "Дом звонаря", W, H, Color(0.78, 0.7, 0.6), "bell_tower", "", true, Color(0.46, 0.48, 0.58), "bell_tower")
	var g := _grid(W, H)
	_shell(g, W, H, 11)
	_fill(g, 14, 7, 22, 7, "=")          # верхнее помещение: y = 112
	_fill(g, 9, 9, 11, 9, "=")
	_terrain(r, g, SRC_TOWN, Rect2i(2, 2, W - 4, 9))
	var props := r.get_node("BackgroundProps")
	_sprite(props, "Table", S6 + "table_notes.png", Vector2(150, 176)).scale = Vector2(2, 2)
	_sprite(props, "Rope", ARCH + "castle_chain.png", Vector2(260, 112), false, Color(0.8, 0.65, 0.45))
	_sprite(props, "Sack", S6 + "sack.png", Vector2(300, 112))
	var it := r.get_node("Objects/Interactables")
	_door(it, "TowerDoor", Vector2(40, 176), _p("l2_08_bell_tower"), "from_bellringer", "Колокольня")
	_npc2(it, "adrian", "Адриан", Vector2(220, 176), -1.0)
	_lore_book(it, "BellringerNotes", Vector2(150, 144), "a2_bellringer_notes", "book_stack")
	_chest2(it, "Chest12Halberd", Vector2(340, 112), {"bellringer_halberd": 1}, "Сундук звонаря", {"flag": "adrian_met"}, "Чужой сундук. Хозяин рядом.")
	_light(r.get_node("Lighting"), "Lamp", Vector2(150, 130), CANDLE, 0.7, 1.1, true)
	_entrance(r, "from_bell", Vector2(70, 176), 1.0, true)
	return r


# ================================================================ 9. СТАРЫЙ ЛЕЧЕБНЫЙ ПРИЮТ

func _hospice() -> Node:
	var W := 64
	var H := 22
	var r := _l2("l2_09_hospice", "Старый лечебный приют", W, H, Color(0.72, 0.72, 0.68), "hospice", "", true, Color(0.42, 0.48, 0.6), "hospice")
	var g := _grid(W, H)
	_shell(g, W, H, 19, [15, 18], [15, 18])
	_fill(g, 32, 2, 33, 14)              # стена между залом и дальней комнатой
	_fill(g, 50, 2, W - 3, 5)            # над служебной комнатой
	_fill(g, 50, 10, W - 3, 11)          # пол служебной комнаты: y = 160
	_fill(g, 40, 15, 44, 15, "=")
	_fill(g, 45, 12, 48, 12, "=")
	_fill(g, 36, 11, 39, 11, "=")
	_fill(g, 10, 14, 14, 14, "=")
	_terrain(r, g, SRC_CASTLE, Rect2i(2, 2, W - 4, 17))
	var props := r.get_node("BackgroundProps")
	for i in 5:
		_sprite(props, "Bed%d" % i, PROPS + "town_crate.png", Vector2(90 + i * 80, 304), false, Color(0.9, 0.9, 0.88)).scale = Vector2(1.4, 0.6)
	_sprite(props, "TableA", S6 + "table_notes.png", Vector2(430, 304)).scale = Vector2(2, 2)
	for i in 3:
		_sprite(props, "Cabinet%d" % i, S6 + "bookshelf.png", Vector2(220 + i * 40, 224), false, Color(0.75, 0.75, 0.8))
	_sprite(props, "Sample", S6 + "mephirite_sample.png", Vector2(440, 272))
	var it := r.get_node("Objects/Interactables")
	var o := r.get_node("Objects")
	_lore_book(it, "TransferLog", Vector2(416, 272), "a2_transfer_log", "book_stack")
	_npc2(it, "stefan", "Стефан", Vector2(300, 304), 1.0, {"flag": "village_illusion_disabled"})
	# сундук 13: служебная комната справа, решётку открывает удалённый механизм (VINCULA)
	var sgate := _gate(o, "ServiceGate", Vector2(816, 160))
	_mechanism(o, "ServiceSwitch", Vector2(720, 64), "chain", "svc", [sgate], "Переключатель под потолком — рукой не дотянуться.")
	_chest(it, "Chest13Wand", Vector2(930, 160), {"hospice_wand": 1}, "Сундук служебной комнаты")
	# §7.9: механизм иллюзии — LUMEN на двух символах и VINCULA на удалённом переключателе
	var core := Node2D.new()
	core.set_script(load("res://scripts/act2/illusion_core.gd"))
	core.position = Vector2(736, 304)
	_add(o, core, "IllusionCore")
	var cs := _sprite(core, "Device", P5 + "resonance_crystal.png", Vector2.ZERO, false, Color(1.6, 1.5, 1.1))
	cs.scale = Vector2(2.2, 2.2)
	_glow_sprite(core, "Halo", Vector2(0, -36), Color(1.0, 0.9, 0.6, 0.8), Vector2(90, 90))
	_light(core, "Light", Vector2(0, -36), GOLDEN, 1.2, 2.2)
	_particles(core, "Motes", "motes", Rect2(-40, -90, 80, 80))
	var cgate := _gate(o, "CellsGate", Vector2(984, 304))
	_mechanism(o, "SymbolLeft", Vector2(608, 250), "light", "core", [core, cgate], "Символ ждёт другого света.")
	_mechanism(o, "SymbolRight", Vector2(920, 250), "light", "core", [core, cgate], "Символ ждёт другого света.")
	_mechanism(o, "CoreSwitch", Vector2(600, 96), "chain", "core", [core, cgate], "Переключатель высоко — рукой не достать.")
	_enemy(o, "servant_of_grace", "Orderly1", Vector2(360, 304), -1.0)
	_enemy(o, "servant_of_grace", "Orderly2", Vector2(480, 304), -1.0)
	var lighting := r.get_node("Lighting")
	_light(lighting, "Hall", Vector2(250, 220), Color(0.9, 0.92, 1.0), 0.5, 2.4)
	_light(lighting, "Lamp", Vector2(430, 250), CANDLE, 0.6, 1.0, true)
	_dark_room(r, W, H)
	_ambient(r, ["drip", "chain_clink"], 8.0, 15.0, -18.0)
	_exit(r, "ToBell", Rect2(-20, 240, 24, 64), _p("l2_08_bell_tower"), "from_hospice")
	_exit(r, "ToCells", Rect2(W * T - 4, 240, 24, 64), _p("l2_10_cells"), "from_hospice")
	_entrance(r, "from_bell", Vector2(48, 304), 1.0, true)
	_entrance(r, "from_cells", Vector2(W * T - 48, 304), -1.0)
	return r


# ================================================================ 10. ПОДЗЕМНЫЕ КАМЕРЫ

func _cells() -> Node:
	var W := 72
	var H := 30
	var r := _l2("l2_10_cells", "Подземные камеры", W, H, Color(0.46, 0.5, 0.6), "hospice", "cave")
	var g := _grid(W, H)
	_shell(g, W, H, 28, [17, 20], [17, 20])
	_fill(g, 2, 21, 11, 27)              # пол коридора: y = 336 (провал 12–17 — к кладбищу)
	_fill(g, 18, 21, W - 3, 27)
	_fill(g, 12, 25, 14, 25, "=")
	_fill(g, 56, 13, W - 3, 14)          # боковая комната перед выходом в сад: y = 208
	_fill(g, 52, 17, 55, 17, "=")
	_terrain(r, g, SRC_CASTLE, Rect2i(2, 2, W - 4, 19))
	var props := r.get_node("BackgroundProps")
	for i in 6:
		_sprite(props, "Bars%d" % i, BGS + "castle_gate.png", Vector2(330 + i * 110, 336), false, Color(0.6, 0.6, 0.66))
	for i in 3:
		_sprite(props, "Archive%d" % i, S6 + "bookshelf.png", Vector2(980 + i * 36, 208), false, Color(0.7, 0.7, 0.76))
	_sprite(props, "Device", P5 + "resonance_crystal.png", Vector2(560, 336), false, Color(0.7, 0.9, 1.0))
	var it := r.get_node("Objects/Interactables")
	var o := r.get_node("Objects")
	# Эмиль — на основном маршруте; решётка исчезает после освобождения
	var bars := _cond(props, "EmilBars", {"not_flag": "emil_rescued"})
	_sprite(bars, "Bars", BGS + "castle_gate.png", Vector2(720, 336), false, Color(0.75, 0.72, 0.68))
	_npc2(it, "emil", "Эмиль", Vector2(712, 336), -1.0)
	_enemy(o, "servant_of_grace", "Jailer", Vector2(520, 336), -1.0, {"cell_key": 1})
	_enemy(o, "village_undead", "Undead1", Vector2(380, 336), -1.0)
	_enemy(o, "village_undead", "Undead2", Vector2(860, 336), -1.0)
	_enemy(o, "village_undead", "Undead3", Vector2(210, 448), 1.0)
	_enemy(o, "servant_of_grace", "Keeper", Vector2(960, 336), -1.0)
	_chest(it, "Chest14Side", Vector2(1040, 208), {"gold": 60, "bandage": 1, "herb_bundle": 1}, "Сундук кладовой")
	_door(it, "CemeteryGrate", Vector2(240, 448), _p("l2_cemetery"), "from_cells", "Проход к кладбищу")
	var lighting := r.get_node("Lighting")
	_light(lighting, "Torch1", Vector2(300, 280), WARM, 0.7, 1.0, true)
	_light(lighting, "Torch2", Vector2(760, 280), WARM, 0.7, 1.0, true)
	_light(lighting, "Device", Vector2(560, 300), AETHER, 0.5, 1.0)
	_dark_room(r, W, H)
	_ambient(r, ["drip", "chain_clink", "distant_rumble"], 6.0, 12.0, -16.0)
	_exit(r, "ToHospice", Rect2(-20, 272, 24, 64), _p("l2_09_hospice"), "from_cells")
	_exit(r, "ToGarden", Rect2(W * T - 4, 272, 24, 64), _p("l2_11_garden"), "from_cells")
	_entrance(r, "from_hospice", Vector2(48, 336), 1.0, true)
	_entrance(r, "from_garden", Vector2(W * T - 48, 336), -1.0)
	_entrance(r, "from_cemetery", Vector2(270, 448), 1.0)
	return r


func _cemetery() -> Node:
	var W := 40
	var H := 16
	var r := _l2("l2_cemetery", "Малое кладбище", W, H, Color(0.52, 0.56, 0.68), "cavern", "wind")
	var g := _grid(W, H)
	_shell(g, W, H, 13, [], [], false)
	_fill(g, 16, 10, 18, 12)             # склеп между плитами: обычное решение — успеть перебежать
	_terrain(r, g, SRC_TOWN)
	_town_sky(r, true)
	var props := r.get_node("BackgroundProps")
	for i in 6:
		_sprite(props, "Stone%d" % i, PROPS + ("cemetery_stone_a.png" if i % 2 == 0 else "cemetery_stone_b.png"), Vector2(80 + i * 70, 208), i % 3 == 0)
	_sprite(props, "Tree", PROPS + "cemetery_tree_big.png", Vector2(330, 208), false, Color(0.7, 0.75, 0.85))
	_sprite(props, "Arch", ARCH + "castle_arch.png", Vector2(560, 160), false, Color(0.8, 0.82, 0.9))
	_sprite(props, "ArchL", BGS + "castle_pillar_a.png", Vector2(520, 208), false, Color(0.8, 0.82, 0.9))
	_sprite(props, "ArchR", BGS + "castle_pillar_b.png", Vector2(600, 208), false, Color(0.8, 0.82, 0.9))
	var it := r.get_node("Objects/Interactables")
	var o := r.get_node("Objects")
	_door(it, "CellsDoor", Vector2(40, 208), _p("l2_10_cells"), "from_cemetery", "Назад, в камеры")
	var gate := _gate(o, "ArchGate", Vector2(536, 208))
	# сундук 15: две магические плиты — IMAGO держит одну, или нужно быстро перебежать через склеп
	_plate(o, "PlateA", Vector2(130, 208), "cem", [gate], 4.0)
	_plate(o, "PlateB", Vector2(440, 208), "cem", [gate], 4.0)
	_chest(it, "Chest15Arch", Vector2(580, 208), {"gold": 75}, "Сундук за аркой")
	var lighting := r.get_node("Lighting")
	_light(lighting, "Moon", Vector2(320, 20), MOON, 0.55, 3.0)
	_fog(r.get_node("AtmosphericEffects"), "Mist", Rect2(-40, 170, W * T + 80, 50), 0.25)
	_particles(r.get_node("AtmosphericEffects"), "Fireflies", "fireflies", Rect2(0, 100, W * T, 100))
	_entrance(r, "from_cells", Vector2(70, 208), 1.0, true)
	return r


# ================================================================ 11. САД ПОКОЯ

func _garden() -> Node:
	var W := 64
	var H := 22
	var r := _l2("l2_11_garden", "Сад покоя", W, H, AMB_A, "village_a", "village", true)
	r.set(&"checkpoint_entrance", &"checkpoint")
	var g := _grid(W, H)
	_shell(g, W, H, 19, [], [], false, false)
	_fill(g, 0, 12, 8, 12)               # уступ у выхода из камер: y = 192
	_fill(g, 40, 15, 44, 15, "=")        # беседка
	_terrain(r, g, SRC_TOWN)
	_town_sky(r)
	var props := r.get_node("BackgroundProps")
	var a := _cond(props, "Tended", {"village": ["A", "B"]}, 1.5)
	for i in 6:
		_sprite(a, "Bush%d" % i, PROPS + "cemetery_bush.png", Vector2(160 + i * 130, 304), i % 2 == 1, Color(0.85, 1.05, 0.8))
	_sprite(a, "Fountain", TOWN + "well.png", Vector2(700, 304), false, Color(1.15, 1.15, 1.2))
	_particles(a, "Spray", "motes", Rect2(680, 250, 40, 30))
	var c := _cond(props, "Overgrown", {"village": ["C"]}, 1.5)
	for i in 10:
		_sprite(c, "Weed%d" % i, PROPS + "cemetery_grass.png", Vector2(120 + i * 80, 304), i % 2 == 0, Color(0.55, 0.6, 0.55))
	_sprite(c, "DryFountain", TOWN + "well.png", Vector2(700, 304), false, Color(0.5, 0.5, 0.58))
	_sprite(c, "DeadTree", PROPS + "cemetery_tree_b.png", Vector2(300, 304), false, Color(0.6, 0.62, 0.7))
	for i in 2:
		_sprite(props, "Gazebo%d" % i, BGS + "castle_arch.png", Vector2(650 + i * 80, 304), i == 1, Color(1.1, 1.05, 1.0))
	_sprite(props, "CathedralFar", BGS + "church_window.png", Vector2(960, 304), false, Color(0.9, 0.88, 0.85))
	var it := r.get_node("Objects/Interactables")
	_checkpoint(it, "GardenShrine", Vector2(512, 304))
	_entrance(r, "checkpoint", Vector2(540, 304), 1.0)
	# §7.11: внизу слева — механизм, открывающий сокращение к Часовне Благодати
	var sc := _shortcut(it, "ChapelShortcut", Vector2(40, 304), 1.0)
	sc.set(&"shared_key", "garden_chapel")
	_phantom(it, "Gardener", "ph_old", Vector2(260, 304), 30.0, ["Сад сегодня особенно красив.", "Апостол любит белые цветы."], true)
	var o := r.get_node("Objects")
	var uc := _cond(o, "UndeadC", {"village": ["C"]})
	_enemy(uc, "village_undead", "Undead1", Vector2(400, 304), -1.0)
	_enemy(uc, "village_undead", "Undead2", Vector2(820, 304), -1.0)
	_light(r.get_node("Lighting"), "Sun", Vector2(500, 30), GOLDEN, 0.45, 4.0)
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(0, 80, W * T, 200))
	_c_overlay(r, W, H)
	_ambient(r, ["bird"], 8.0, 16.0, -18.0)
	_exit(r, "ToCells", Rect2(-20, 128, 24, 64), _p("l2_10_cells"), "from_garden")
	_exit(r, "ToChapel", Rect2(-20, 240, 24, 64), _p("l2_06_chapel"), "from_garden")
	_exit(r, "ToCathedral", Rect2(W * T - 4, 0, 24, 304), _p("l2_12_cathedral"), "from_garden")
	_entrance(r, "from_cells", Vector2(40, 192), 1.0)
	_entrance(r, "from_chapel", Vector2(70, 304), 1.0, true)
	_entrance(r, "from_cathedral", Vector2(W * T - 48, 304), -1.0)
	return r


# ================================================================ 12. СОБОР СВЕТЛОГО МИЛОСЕРДИЯ

func _chandelier(r: Node, name: String, top: Vector2) -> void:
	var props := r.get_node("BackgroundProps")
	var ch := _sprite(props, name + "Chain", ARCH + "castle_chain.png", top + Vector2(0, 64), false, Color(0.8, 0.7, 0.5))
	ch.scale = Vector2(0.8, 1.0)
	var ring := Polygon2D.new()
	ring.position = top + Vector2(0, 66)
	ring.polygon = PackedVector2Array([Vector2(-26, 0), Vector2(26, 0), Vector2(20, 6), Vector2(-20, 6)])
	ring.color = Color(0.62, 0.48, 0.24)
	_add(props, ring, name)
	_candles(props, name + "C", top + Vector2(-22, 66), 4, 14.0)
	_light(r.get_node("Lighting"), name, top + Vector2(0, 60), CANDLE, 0.7, 1.5, true)


func _cathedral() -> Node:
	var W := 96
	var H := 34
	var r := _l2("l2_12_cathedral", "Собор Светлого Милосердия", W, H, Color(0.84, 0.78, 0.7), "cathedral", "", true, Color(0.44, 0.48, 0.62), "cathedral")
	var g := _grid(W, H)
	_shell(g, W, H, 31, [27, 30], [27, 30])
	_fill(g, 0, 6, 1, 9, ".")            # верхний левый проём — Верхняя галерея (необязательно)
	_fill(g, 2, 10, 12, 10)              # уступ галереи: y = 160
	_fill(g, 14, 27, 17, 27, "=")
	_fill(g, 8, 23, 11, 23, "=")
	_fill(g, 14, 19, 17, 19, "=")
	_fill(g, 8, 15, 11, 15, "=")
	_fill(g, 22, 21, 30, 22)             # балконы хора: y = 336
	_fill(g, 52, 21, 62, 22)
	_fill(g, 34, 26, 37, 26, "=")
	_fill(g, 46, 26, 49, 26, "=")
	# комната испытания перед предбоссовой зоной (сундук 17)
	_fill(g, 74, 14, 93, 18)
	_fill(g, 76, 23, 93, 24)             # пол комнаты: y = 368
	_fill(g, 71, 27, 74, 27, "=")
	_terrain(r, g, SRC_CHURCH, Rect2i(2, 2, W - 4, 29))
	_church_back(r, W, 496, Color(0.9, 0.86, 0.82))
	var props := r.get_node("BackgroundProps")
	_sprite(props, "Rose", BGS + "church_window.png", Vector2(760, 330), false, Color(1.15, 1.05, 0.9)).scale = Vector2(1.4, 1.4)
	for i in 3:
		_sprite(props, "Statue%d" % i, BGS + "castle_statue.png", Vector2(300 + i * 450, 496), i == 1, Color(1.05, 1.0, 0.95))
	for i in 4:
		_hang(props, "Cloth%d" % i, "banner", Vector2(200 + i * 380, 40), 0.03, Color(1.5, 1.45, 1.3))
	for i in 3:
		_chandelier(r, "Chandelier%d" % i, Vector2(380 + i * 400, 32))
	var it := r.get_node("Objects/Interactables")
	var o := r.get_node("Objects")
	_enemy(o, "light_acolyte", "Acolyte1", Vector2(460, 496), -1.0)
	_enemy(o, "choir_sister", "ChoirL", Vector2(420, 336), -1.0)
	_enemy(o, "lucius_confessor", "Confessor", Vector2(760, 496), -1.0, {"bandage": 1})
	_enemy(o, "choir_sister", "ChoirR", Vector2(920, 336), -1.0)
	_enemy(o, "light_acolyte", "Acolyte2", Vector2(1100, 496), -1.0)
	var enc := _encounter(r, "Trial", Rect2(1290, 304, 32, 64))
	enc.set(&"permanent", true)
	enc.set(&"music", &"fight")
	enc.set(&"after_music", &"cathedral")
	var tg := _gate(o, "TrialGate", Vector2(1224, 368))
	tg.set(&"start_open", true)
	_enc_gates(enc, [tg])
	var en := enc.get_node("Enemies")
	_wave_enemy(en, "servant_of_grace", "T1", Vector2(1380, 368), 0)
	_wave_enemy(en, "light_acolyte", "T2", Vector2(1450, 368), 0)
	_wave_enemy(en, "choir_sister", "T3", Vector2(1440, 368), 1)
	_wave_enemy(en, "servant_of_grace", "T4", Vector2(1360, 368), 1)
	_chest2(it, "Chest17Trial", Vector2(1470, 368), {"gold": 80, "bandage": 2, "herb_bundle": 2}, "Сундук испытания",
		{"done": "l2_12_cathedral/Trial/cleared"}, "Сундук прикован к полу цепью.")
	var lighting := r.get_node("Lighting")
	_light(lighting, "Rose", Vector2(760, 220), HOLY, 0.7, 3.0)
	_light(lighting, "Nave", Vector2(400, 300), GOLDEN, 0.4, 3.5)
	_dark_room(r, W, H)
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(200, 100, 1100, 300))
	_ambient(r, ["choir_far", "wood_creak"], 9.0, 16.0, -17.0)
	_exit(r, "ToGarden", Rect2(-20, 432, 24, 64), _p("l2_11_garden"), "from_cathedral")
	_exit(r, "ToGallery", Rect2(-20, 96, 24, 64), _p("l2_upper_gallery"), "from_cathedral")
	_exit(r, "ToAltar", Rect2(W * T - 4, 432, 24, 64), _p("l2_13_altar"), "from_cathedral")
	_entrance(r, "from_garden", Vector2(48, 496), 1.0, true)
	_entrance(r, "from_gallery", Vector2(40, 160), 1.0)
	_entrance(r, "from_altar", Vector2(W * T - 48, 496), -1.0)
	return r


func _gallery() -> Node:
	var W := 72
	var H := 24
	var r := _l2("l2_upper_gallery", "Верхняя галерея собора", W, H, Color(0.8, 0.76, 0.72), "cathedral", "wind", true, Color(0.44, 0.48, 0.62), "cathedral")
	var g := _grid(W, H)
	_shell(g, W, H, 21, [4, 7])
	_fill(g, 2, 8, 10, 8)                # вход: y = 128
	_fill(g, 4, 17, 7, 17, "=")          # подъём обратно с нижнего яруса
	_fill(g, 10, 13, 13, 13, "=")
	# продвинутый маршрут к правому балкону (сундук 16): двойной прыжок + рывок + зацеп,
	# или проще — тройной прыжок (кольцо третьего неба)
	_fill(g, 15, 9, 17, 9, "=")
	_fill(g, 23, 7, 24, 7, "=")
	_fill(g, 30, 10, 31, 10, "=")
	_fill(g, 37, 7, 38, 7, "=")
	_fill(g, 44, 9, 45, 9, "=")
	_fill(g, 51, 5, 52, 5, "=")
	_fill(g, 57, 9, 58, 20)              # колонна: зацеп за край (y = 144)
	_fill(g, 62, 6, W - 3, 7)            # высокий правый балкон: y = 96
	_terrain(r, g, SRC_CHURCH, Rect2i(2, 2, W - 4, 19))
	_church_back(r, W, 336, Color(0.85, 0.82, 0.8))
	var props := r.get_node("BackgroundProps")
	for i in 5:
		_sprite(props, "Rail%d" % i, PROPS + "church_balustrade.png", Vector2(160 + i * 200, 336), false, Color(0.8, 0.75, 0.7))
	var it := r.get_node("Objects/Interactables")
	_chest(it, "Chest16Vestments", Vector2(1060, 96), {"choir_vestments": 1}, "Сундук хора")
	_enemy(r.get_node("Objects"), "choir_sister", "GalleryChoir", Vector2(620, 336), -1.0)
	var lighting := r.get_node("Lighting")
	_light(lighting, "Window", Vector2(560, 120), HOLY, 0.5, 3.0)
	_light(lighting, "Balcony", Vector2(1050, 70), CANDLE, 0.6, 1.0, true)
	_dark_room(r, W, H)
	_exit(r, "ToCathedral", Rect2(-20, 64, 24, 64), _p("l2_12_cathedral"), "from_gallery")
	_entrance(r, "from_cathedral", Vector2(40, 128), 1.0, true)
	return r


# ================================================================ 13. АЛТАРНЫЙ ЗАЛ АПОСТОЛА

func _altar() -> Node:
	var W := 60
	var H := 22
	var r := _l2("l2_13_altar", "Алтарный зал Апостола", W, H, Color(0.86, 0.78, 0.66), "", "")
	r.set(&"checkpoint_entrance", &"checkpoint")
	var g := _grid(W, H)
	_shell(g, W, H, 19, [15, 18], [15, 18])
	_fill(g, 22, 15, 25, 15, "=")        # безопасные промежутки над ареной
	_fill(g, 44, 15, 47, 15, "=")
	_fill(g, 33, 11, 36, 11, "=")
	_terrain(r, g, SRC_CHURCH, Rect2i(2, 2, W - 4, 17))
	var props := r.get_node("BackgroundProps")
	var win := _sprite(props, "Window", BGS + "church_window.png", Vector2(600, 300), false, Color(1.2, 1.1, 0.95))
	win.scale = Vector2(1.5, 1.5)
	var cracks := _node2d(props, "Cracks")
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	for i in 9:
		var ln := Line2D.new()
		ln.width = 1.5
		ln.default_color = Color(0.55, 0.75, 1.0, 0.85)
		var p := Vector2(rng.randf_range(300, 900), rng.randf_range(60, 260))
		for k in 6:
			ln.add_point(p)
			p += Vector2(rng.randf_range(-22, 22), rng.randf_range(8, 26))
		_add(cracks, ln, "Crack%d" % i)
	for i in 4:
		_sprite(props, "Pillar%d" % i, BGS + ("castle_pillar_a.png" if i % 2 == 0 else "castle_pillar_b.png"), Vector2(300 + i * 160, 304), false, Color(1.1, 1.05, 1.0))
	_sprite(props, "Altar", BGS + "church_altar.png", Vector2(820, 304), false, Color(1.1, 1.0, 0.9))
	var candle_nodes: Array = []
	for i in 8:
		candle_nodes.append_array(_candles(props, "Row%d" % i, Vector2(280 + i * 80, 304), 2, 10.0))
	var it := r.get_node("Objects/Interactables")
	var o := r.get_node("Objects")
	_checkpoint(it, "AltarShrine", Vector2(100, 304))
	_entrance(r, "checkpoint", Vector2(130, 304), 1.0)
	var arena := Node2D.new()
	arena.set_script(load("res://scripts/bosses/lucius/lucius_arena.gd"))
	_add(o, arena, "LuciusArena")
	var boss := _inst(arena, "res://scenes/bosses/lucius.tscn", "Lucius", Vector2(760, 304))
	var eg := _gate(o, "EntranceGate", Vector2(216, 304))
	eg.set(&"start_open", true)
	var xg := _gate(o, "ExitGate", Vector2(W * T - 40, 304))
	arena.set(&"boss_path", arena.get_path_to(boss))
	arena.set(&"entrance_gate", arena.get_path_to(eg))
	arena.set(&"exit_gate", arena.get_path_to(xg))
	arena.set(&"lighting_path", arena.get_path_to(r.get_node("Lighting")))
	arena.set(&"floor_y", 304.0)
	arena.set(&"arena_rect", Rect2(232, 48, W * T - 40 - 232 - 16, 256))
	var cp: Array[NodePath] = []
	for n in candle_nodes:
		cp.append(arena.get_path_to(n))
	arena.set(&"candles", cp)
	arena.set(&"window_path", arena.get_path_to(win))
	arena.set(&"cracks_path", arena.get_path_to(cracks))
	# §26: награды — в сундуке 18 после победы; арена даёт опыт и запись архива
	arena.set(&"reward_items", {})
	var no_eq: Array[StringName] = []
	arena.set(&"reward_equipment", no_eq)
	arena.set(&"reward_gold", 0)
	var tr := Area2D.new()
	tr.position = Vector2(300, 272)
	_add(arena, tr, "Trigger")
	_rect_shape(tr, Vector2(24, 64), Vector2.ZERO)
	var after := _cond(it, "AfterLucius", {"flag": "lucius_defeated"})
	_chest(after, "Chest18Altar", Vector2(860, 304), {"false_halo_shard": 1, "gold": 200, "apostle_seal": 1}, "Сундук за алтарём")
	var lighting := r.get_node("Lighting")
	_light(lighting, "Window", Vector2(600, 160), HOLY, 0.8, 3.2)
	_light(lighting, "Altar", Vector2(820, 220), GOLDEN, 0.8, 1.6, true)
	_light(lighting, "Left", Vector2(320, 220), CANDLE, 0.6, 1.4, true)
	_light(lighting, "Mid", Vector2(560, 240), CANDLE, 0.6, 1.4, true)
	_light(lighting, "Ante", Vector2(100, 230), CANDLE, 0.6, 1.0, true)
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(240, 80, 640, 200))
	_exit(r, "ToCathedral", Rect2(-20, 240, 24, 64), _p("l2_12_cathedral"), "from_altar")
	_exit(r, "ToLab", Rect2(W * T - 4, 240, 24, 64), _p("l2_14_lab"), "from_altar")
	_entrance(r, "from_cathedral", Vector2(48, 304), 1.0, true)
	_entrance(r, "from_lab", Vector2(W * T - 64, 304), -1.0)
	return r


# ================================================================ 14. ЛАБОРАТОРИЯ ЛЮЦИЯ

func _lab() -> Node:
	var W := 64
	var H := 20
	var r := _l2("l2_14_lab", "Лаборатория Люция", W, H, Color(0.52, 0.62, 0.68), "lab", "cave")
	var g := _grid(W, H)
	_shell(g, W, H, 17, [13, 16], [13, 16])
	_fill(g, 20, 12, 27, 12, "=")
	_fill(g, 36, 10, 44, 10, "=")
	_terrain(r, g, SRC_LAB, Rect2i(2, 2, W - 4, 15))
	var props := r.get_node("BackgroundProps")
	for i in 6:
		_sprite(props, "Shelf%d" % i, S6 + "bookshelf.png", Vector2(120 + i * 36, 272), false, Color(0.7, 0.8, 0.85))
	for i in 4:
		var d := _sprite(props, "Device%d" % i, P5 + "resonance_crystal.png", Vector2(420 + i * 110, 272), false, Color(0.6, 1.1, 1.1))
		d.scale = Vector2(1.6, 1.6)
		_light(r.get_node("Lighting"), "Device%d" % i, Vector2(420 + i * 110, 240), AETHER, 0.55, 0.9)
	for i in 3:
		_sprite(props, "Ward%d" % i, BGS + "castle_gate.png", Vector2(860 + i * 50, 272), false, Color(0.55, 0.65, 0.7))
	_sprite(props, "TableA", S6 + "table_notes.png", Vector2(330, 272)).scale = Vector2(2.2, 2.0)
	_sprite(props, "TableB", S6 + "table_notes.png", Vector2(700, 160)).scale = Vector2(2.0, 2.0)
	for i in 5:
		_sprite(props, "Sample%d" % i, S6 + "mephirite_sample.png", Vector2(316 + i * 8, 240))
	# измерительный механизм: медленно вращающееся кольцо с делениями
	var gauge := Line2D.new()
	gauge.width = 2.0
	gauge.default_color = Color(0.5, 0.85, 0.85, 0.8)
	for k in 25:
		var a := TAU * k / 24.0
		gauge.add_point(Vector2(560, 120) + Vector2(cos(a), sin(a)) * 26.0)
	_add(props, gauge, "Gauge")
	var it := r.get_node("Objects/Interactables")
	_lore_book(it, "LabRecord", Vector2(330, 240), "a2_lab_record", "book_stack")
	var lighting := r.get_node("Lighting")
	_light(lighting, "Cold", Vector2(500, 60), COLD, 0.5, 4.0)
	_dark_room(r, W, H)
	_particles(r.get_node("AtmosphericEffects"), "Aether", "motes", Rect2(380, 160, 400, 100))
	_ambient(r, ["drip", "distant_rumble"], 7.0, 14.0, -18.0)
	_exit(r, "ToAltar", Rect2(-20, 208, 24, 64), _p("l2_13_altar"), "from_lab")
	_exit(r, "ToWard", Rect2(W * T - 4, 208, 24, 64), _p("l2_15_ward"), "from_lab")
	_entrance(r, "from_altar", Vector2(48, 272), 1.0, true)
	_entrance(r, "from_ward", Vector2(W * T - 48, 272), -1.0)
	return r


# ================================================================ 15. ПАЛАТА МЛАДШЕЙ СЕСТРЫ

func _ward() -> Node:
	var W := 36
	var H := 14
	var r := _l2("l2_15_ward", "Палата", W, H, Color(0.5, 0.58, 0.7), "", "")
	var g := _grid(W, H)
	_shell(g, W, H, 11, [7, 10], [7, 10])
	_terrain(r, g, SRC_LAB, Rect2i(2, 2, W - 4, 9))
	var props := r.get_node("BackgroundProps")
	_sprite(props, "Table", S6 + "table_notes.png", Vector2(150, 176)).scale = Vector2(2, 2)
	_sprite(props, "Notes", S6 + "letter.png", Vector2(150, 146))
	_sprite(props, "Window", BGS + "castle_window.png", Vector2(420, 150), false, Color(0.75, 0.85, 1.0)).scale = Vector2(0.5, 0.5)
	var bed := _sprite(props, "Bed", PROPS + "town_crate.png", Vector2(400, 176), false, Color(0.82, 0.84, 0.9))
	bed.scale = Vector2(1.8, 0.7)
	var o := r.get_node("Objects")
	var scene := Area2D.new()
	scene.set_script(load("res://scripts/act2/ward_scene.gd"))
	scene.position = Vector2(220, 144)
	_add(o, scene, "WardScene")
	_rect_shape(scene, Vector2(24, 64), Vector2.ZERO)
	var sis := _anim_sprite(scene, "Sister", CHAR + "npc/sister", &"sit_away")
	sis.position = Vector2(180, 30)
	_node2d(scene, "Traveler", Vector2(-260, 32))
	var glow := _light(scene, "SisterGlow", Vector2(180, 0), AETHER, 0.7, 1.0)
	glow.set_meta(&"base", 0.7)
	var xg := _gate(o, "ExitGate", Vector2(W * T - 40, 176))
	scene.set(&"exit_gate", scene.get_path_to(xg))
	scene.set(&"east_road", _p("l2_16_east_road"))
	var lighting := r.get_node("Lighting")
	_light(lighting, "Window", Vector2(420, 100), MOON, 0.5, 1.4)
	_light(lighting, "Lamp", Vector2(150, 120), CANDLE, 0.5, 0.9, true)
	_exit(r, "ToLab", Rect2(-20, 112, 24, 64), _p("l2_14_lab"), "from_ward")
	_exit(r, "ToRoad", Rect2(W * T - 4, 112, 24, 64), _p("l2_16_east_road"), "from_ward")
	_entrance(r, "from_lab", Vector2(48, 176), 1.0, true)
	_entrance(r, "from_road", Vector2(W * T - 64, 176), -1.0)
	return r


# ================================================================ 16. ВОСТОЧНАЯ ДОРОГА

func _east_road() -> Node:
	var W := 48
	var H := 16
	var r := _l2("l2_16_east_road", "Восточная дорога", W, H, Color(0.9, 0.78, 0.72), "dawn", "wind")
	var g := _grid(W, H)
	_shell(g, W, H, 13, [], [], false, false)
	_fill(g, W - 2, 2, W - 1, 12)
	_terrain(r, g, SRC_SHORE)
	var bg := r.get_node("ParallaxBackground")
	var far := bg.get_node("FarLayer") as Parallax2D
	far.repeat_size = Vector2(192, 0)
	_strip(far, "Mountains", BGS + "cold_mountains.png", Vector2(0, 30), 192 * 5, Color(1.1, 0.85, 0.8))
	var mid := bg.get_node("MidLayer") as Parallax2D
	mid.repeat_size = Vector2(320, 0)
	_strip(mid, "City", BGS + "night_far_buildings.png", Vector2(0, 120), 320 * 4, Color(0.9, 0.7, 0.7))
	var props := r.get_node("BackgroundProps")
	_sprite(props, "Tree", PROPS + "cemetery_tree_a.png", Vector2(160, 208), false, Color(0.9, 0.8, 0.8))
	_sprite(props, "Sign", TOWN + "sign.png", Vector2(420, 208))
	var lighting := r.get_node("Lighting")
	_light(lighting, "Dawn", Vector2(700, 60), Color(1.0, 0.7, 0.55), 0.7, 4.0)
	_fog(r.get_node("AtmosphericEffects"), "Mist", Rect2(-40, 170, W * T + 80, 50), 0.22, Color(0.9, 0.75, 0.75))
	_exit(r, "ToWard", Rect2(-20, 0, 24, 208), _p("l2_15_ward"), "from_road")
	_entrance(r, "from_ward", Vector2(48, 208), 1.0, true)
	_entrance(r, "ending", Vector2(380, 208), 1.0)
	return r
