extends "res://tools/build_side.gd"
## Этап 03: первый уровень «Dies Mortis — Забытая дорога».
##   godot --headless --path . --import
##   godot --headless --path . --script res://tools/build_level_01.gd
## Строит (и перезаписывает): тайлсет, кадры героя, героя с боевыми узлами, противников,
## босса, заклинания, объекты и 11 комнат уровня в scenes/levels/level_01/.
## Правки, сделанные в редакторе, переносите сюда — иначе следующая сборка их сотрёт.

const WORLD := 1
const PLAYER_BODY := 1 << 1
const ENEMY_HURT := 1 << 3
const PLAYER_HURT := 1 << 4
const ONEWAY := 1 << 6
## Слой 8: механизмы, на которые действуют заклинания (огненные чаши, кристаллы).
const MECHANISM := 1 << 7

const CHAR := ADAPTED + "characters/"
const FX := ADAPTED + "effects/"
const OBJ := "res://scenes/objects/"

const R01 := LEVEL_DIR + "room_01_shore.tscn"
const R02 := LEVEL_DIR + "room_02_entrance.tscn"
const R03 := LEVEL_DIR + "room_03_first_fight.tscn"
const R04 := LEVEL_DIR + "room_04_secret.tscn"
const R05 := LEVEL_DIR + "room_05_cavern.tscn"
const R06 := LEVEL_DIR + "room_06_library.tscn"
const R07 := LEVEL_DIR + "room_07_hall_of_echoes.tscn"
const R08 := LEVEL_DIR + "room_08_sanctuary.tscn"
const R09 := LEVEL_DIR + "room_09_boss.tscn"
const R10 := LEVEL_DIR + "room_10_forest.tscn"
const R11 := LEVEL_DIR + "room_11_outskirts.tscn"
const R12 := LEVEL_DIR + "room_12_barracks.tscn"
const R13 := LEVEL_DIR + "room_13_armory.tscn"
const R14 := LEVEL_DIR + "room_14_chasm.tscn"
const R15 := LEVEL_DIR + "room_15_mirror_hall.tscn"
const R16 := LEVEL_DIR + "room_16_catacombs.tscn"
const R17 := LEVEL_DIR + "room_17_trial.tscn"
const R18 := LEVEL_DIR + "room_18_sky_vault.tscn"
const R19 := LEVEL_DIR + "room_19_mage_sanctum.tscn"
## Этап 07: скрытый босс — Апостол Люций за треснувшей стеной Арены испытаний.
const R20 := LEVEL_DIR + "room_20_hidden_altar.tscn"

const STONE_TINT := Color(1.5, 1.5, 1.55)

var death_frames: SpriteFrames
var spark_frames: SpriteFrames


func _initialize() -> void:
	for d in ["res://resources/tilesets", "res://resources/characters", "res://resources/effects",
			"res://scenes/enemies", "res://scenes/bosses", "res://scenes/objects", "res://scenes/spells", LEVEL_DIR]:
		DirAccess.make_dir_recursive_absolute(d)
	tileset = _build_tileset()
	_save_res(tileset, TILESET_PATH)
	var frames := _build_frames()
	_extend_hero_frames(frames)
	_save_res(frames, FRAMES_PATH)
	death_frames = _strip_frames(FX + "aether_death.png", Vector2i(81, 66), 9, &"default", 16, false)
	_save_res(death_frames, "res://resources/effects/aether_death_frames.tres")
	spark_frames = _strip_frames(FX + "magic_spark.png", Vector2i(32, 32), 8, &"pop", 24, false, 3)
	var layer_frames := _build_layer_frames()
	_save(_build_combat_player(layer_frames), "res://scenes/player/player.tscn")
	_save(_build_room_base(), "res://scenes/levels/room_base.tscn")

	_save(_build_husk_bolt(), "res://scenes/enemies/husk_bolt.tscn")
	_save(_build_enemy("hollow_wanderer"), "res://scenes/enemies/hollow_wanderer.tscn")
	_save(_build_enemy("aether_husk"), "res://scenes/enemies/aether_husk.tscn")
	_save(_build_enemy("cave_golem"), "res://scenes/enemies/cave_golem.tscn")
	_save(_build_boss_fireball(false), "res://scenes/bosses/boss_fireball.tscn")
	_save(_build_boss_fireball(true), "res://scenes/bosses/boss_fireball_blue.tscn")
	_save(_build_blue_pillar(), "res://scenes/bosses/blue_pillar.tscn")
	_save(_build_custos(), "res://scenes/bosses/custos.tscn")
	DirAccess.make_dir_recursive_absolute("res://resources/bosses")
	_save_res(load("res://scripts/bosses/lucius/lucius_data.gd").new(), "res://resources/bosses/lucius.tres")
	_save(_build_lucius(), "res://scenes/bosses/lucius.tscn")
	_save(_build_spell_projectile("fireball"), "res://scenes/spells/fireball.tscn")
	_save(_build_spell_projectile("ricochet_orb"), "res://scenes/spells/ricochet_orb.tscn")
	_save(_build_noctis(), "res://scenes/spells/noctis.tscn")
	_save(_build_pickup(), OBJ + "pickup.tscn")
	_save(_build_gate(), OBJ + "gate.tscn")

	_save(_r01(), R01)
	_save(_r02(), R02)
	_save(_r03(), R03)
	_save(_r04(), R04)
	_save(_r05(), R05)
	_save(_r06(), R06)
	_save(_r07(), R07)
	_save(_r08(), R08)
	_save(_r09(), R09)
	_save(_r10(), R10)
	_save(_r11(), R11)
	_save(_r12(), R12)
	_save(_r13(), R13)
	_save(_r14(), R14)
	_save(_r15(), R15)
	_save(_r16(), R16)
	_save(_r17(), R17)
	_save(_r18(), R18)
	_save(_r19(), R19)
	_save(_r20(), R20)
	# комнаты этапа 02 заменены комнатами уровня
	for old in ["room_01_moonlit_shore", "room_02_forgotten_passage", "room_03_mephirite_cavern", "room_04_alchemical_chamber", "room_06_alchemy"]:
		var p := ProjectSettings.globalize_path(LEVEL_DIR + old + ".tscn")
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
			print("removed ", old)
	print("BUILD_LEVEL_01 ", "OK" if ok else "FAILED")
	quit(0 if ok else 1)


## Вложенные сцены (instance) сохраняются ссылкой: их детей не присваиваем.
func _own(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		if c.scene_file_path == "":
			_own(c, owner_node)


func _inst(parent: Node, path: String, name: String, pos: Vector2) -> Node:
	var n: Node = load(path).instantiate()
	if n is Node2D:
		n.position = pos
	return _add(parent, n, name)


# ================================================================ КАДРЫ

func _strip_frames(path: String, cell: Vector2i, count: int, anim: StringName, fps: float, loop: bool, first := 0) -> SpriteFrames:
	var tex: Texture2D = load(path)
	var cols := tex.get_width() / cell.x
	var sf := SpriteFrames.new()
	if anim != &"default":
		sf.remove_animation(&"default")
		sf.add_animation(anim)
	sf.set_animation_speed(anim, fps)
	sf.set_animation_loop(anim, loop)
	for i in range(first, count):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2((i % cols) * cell.x, (i / cols) * cell.y, cell.x, cell.y)
		sf.add_frame(anim, at)
	return sf


func _copy_anim(dst: SpriteFrames, src: SpriteFrames, from: StringName, to: StringName, fps := -1.0, loop := -1) -> void:
	if not dst.has_animation(to):
		dst.add_animation(to)
	dst.set_animation_speed(to, src.get_animation_speed(from) if fps < 0.0 else fps)
	dst.set_animation_loop(to, src.get_animation_loop(from) if loop < 0 else loop == 1)
	for i in src.get_frame_count(from):
		dst.add_frame(to, src.get_frame_texture(from, i))


## Кадры персонажа из адаптированного листа (json: cell, feet, anims{frames,fps,loop}).
func _char_frames(path_no_ext: String) -> Array:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path_no_ext + ".json"))
	var tex: Texture2D = load(path_no_ext + ".png")
	var cw: int = meta.cell[0]
	var ch: int = meta.cell[1]
	var cols := tex.get_width() / cw
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	for a in meta.anims:
		var d: Dictionary = meta.anims[a]
		sf.add_animation(a)
		sf.set_animation_speed(a, d.fps)
		sf.set_animation_loop(a, d.loop)
		for f in d.frames:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2((int(f) % cols) * cw, (int(f) / cols) * ch, cw, ch)
			sf.add_frame(a, at)
	# ступни — в начале координат узла
	var offset := Vector2(cw * 0.5 - float(meta.feet[0]), ch * 0.5 - float(meta.feet[1]))
	return [sf, offset]


func _extend_hero_frames(sf: SpriteFrames) -> void:
	# второй удар связки — те же кадры замаха, быстрее и с другим акцентом в коде
	_copy_anim(sf, sf, &"attack", &"attack2", 20.0, 0)
	# защита: удерживаемая поза (кадр «присесть/взаимодействие»)
	sf.add_animation(&"block")
	sf.set_animation_loop(&"block", true)
	sf.set_animation_speed(&"block", 1.0)
	sf.add_frame(&"block", sf.get_frame_texture(&"interact", 1))


## Этап 05: кадры слоёв героя (тело и плащ трёх комплектов, руны мантии) с общей таблицей анимаций.
func _build_layer_frames() -> Dictionary:
	var dir := CHAR + "player/"
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "hero_layers.json"))
	var table: Dictionary = load("res://scripts/player/character_appearance.gd").call(&"anim_table", meta)
	var out := {}
	var sheets := {"runes": "runes_mage"}
	for st in meta.sets:
		for layer in ["body", "cloak"]:
			sheets["%s_%s" % [layer, st]] = "%s_%s" % [layer, st]
	for key in sheets:
		var tex: Texture2D = load(dir + sheets[key] + ".png")
		var cw: int = meta.cell[0]
		var chh: int = meta.cell[1]
		var cols: int = meta.cols
		var sf := SpriteFrames.new()
		sf.remove_animation(&"default")
		for a in table:
			sf.add_animation(a)
			sf.set_animation_speed(a, table[a].fps)
			sf.set_animation_loop(a, table[a].loop)
			for fr in table[a].frames:
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2((int(fr) % cols) * cw, (int(fr) / cols) * chh, cw, chh)
				sf.add_frame(a, at)
		_save_res(sf, "res://resources/characters/hero_%s.tres" % key)
		out[key] = sf
	return out


# ================================================================ ГЕРОЙ С БОЕВЫМИ УЗЛАМИ

func _build_combat_player(lf: Dictionary) -> Node:
	var p := _build_player(lf["body_traveler"])
	# VisualRoot поднят к поясу: сальто двойного прыжка вращается вокруг центра тела
	var vr: Node2D = p.get_node("VisualRoot")
	vr.position = Vector2(0, -20)
	var body: AnimatedSprite2D = vr.get_node("AnimatedSprite2D")
	body.position = Vector2(0, 20)
	var cloak := AnimatedSprite2D.new()
	cloak.sprite_frames = lf["cloak_traveler"]
	cloak.animation = &"idle"
	cloak.offset = body.offset
	cloak.position = body.position
	_add(vr, cloak, "Cloak")
	vr.move_child(cloak, 0)  # плащ позади тела
	var runes := AnimatedSprite2D.new()
	runes.sprite_frames = lf["runes"]
	runes.animation = &"idle"
	runes.offset = body.offset
	runes.position = body.position
	runes.visible = false
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	runes.material = add
	_add(vr, runes, "Runes")
	var pivot := _node2d(vr, "WeaponPivot")
	var ws := Sprite2D.new()
	ws.centered = false
	_add(pivot, ws, "WeaponSprite")
	var mfx := _node2d(vr, "MagicEffects")
	var book := Sprite2D.new()
	book.texture = load(ADAPTED + "ui/icons/novice_grimoire.png")
	book.visible = false
	_add(mfx, book, "Grimoire")

	var comps := p.get_node("Components")
	for n in ["ParrySystem", "PlayerCombat", "PlayerMagic"]:
		var c := Node.new()
		c.set_script(load("res://scripts/player/%s.gd" % n.to_snake_case()))
		_add(comps, c, n)
	var app := Node.new()
	app.set_script(load("res://scripts/player/character_appearance.gd"))
	_add(comps, app, "CharacterAppearance")

	var hb := Area2D.new()
	hb.set_script(load("res://scripts/combat/hitbox.gd"))
	hb.collision_layer = 0
	hb.collision_mask = ENEMY_HURT
	hb.position = Vector2(20, -20)
	_add(p, hb, "AttackHitbox")
	hb.set(&"damage", 15.0)
	hb.set(&"knockback", Vector2(140, -50))
	_rect_shape(hb, Vector2(34, 30), Vector2.ZERO)

	var hurt := Area2D.new()
	hurt.set_script(load("res://scripts/combat/hurtbox.gd"))
	hurt.collision_layer = PLAYER_HURT
	hurt.collision_mask = 0
	_add(p, hurt, "Hurtbox")
	_rect_shape(hurt, Vector2(10, 34), Vector2(0, -18))
	return p


# ================================================================ ПРОТИВНИКИ

func _glow_sprite(parent: Node, name: String, pos: Vector2, color: Color, size: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _light_texture()
	s.position = pos
	s.scale = size / 256.0
	s.modulate = color
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	return _add(parent, s, name)


func _build_enemy(kind: String) -> Node:
	var e := CharacterBody2D.new()
	e.name = kind.to_pascal_case()
	var husk := kind == "aether_husk"
	e.set_script(load("res://scripts/enemies/aether_husk.gd" if husk else "res://scripts/enemies/enemy_base.gd"))
	e.collision_layer = 0  # тела противников не мешают снарядам: бьём по Hurtbox
	e.collision_mask = WORLD | ONEWAY
	e.floor_snap_length = 4.0
	var fo := _char_frames(CHAR + "enemies/" + kind)
	var sf: SpriteFrames = fo[0]
	if husk and not sf.has_animation(&"walk"):
		_copy_anim(sf, sf, &"idle", &"walk", 8.0, 1)
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = sf
	spr.offset = fo[1]
	spr.animation = &"idle" if sf.has_animation(&"idle") else &"walk"
	_add(e, spr, "AnimatedSprite2D")
	_rect_shape(e, Vector2(14, 30), Vector2(0, -15))
	var hc := Node.new()
	hc.set_script(load("res://scripts/combat/health_component.gd"))
	_add(e, hc, "HealthComponent")

	var hurt := Area2D.new()
	hurt.set_script(load("res://scripts/combat/hurtbox.gd"))
	hurt.collision_layer = ENEMY_HURT
	hurt.collision_mask = 0
	_add(e, hurt, "Hurtbox")
	_rect_shape(hurt, Vector2(22, 40) if husk else Vector2(22, 44), Vector2(0, -22))

	var atk := Area2D.new()
	atk.set_script(load("res://scripts/combat/hitbox.gd"))
	atk.collision_layer = 0
	atk.collision_mask = PLAYER_HURT
	atk.position = Vector2(22, -20)
	_add(e, atk, "AttackArea")
	atk.set(&"knockback", Vector2(150, -70))
	_rect_shape(atk, Vector2(32, 28), Vector2.ZERO)

	var ray := RayCast2D.new()
	ray.position = Vector2(12, -4)
	ray.target_position = Vector2(0, 16)
	ray.collision_mask = WORLD | ONEWAY
	_add(e, ray, "LedgeRay")

	# предупреждение о замахе: вспышка там, откуда придёт удар
	var tel := _node2d(e, "Telegraph", Vector2(14, -30) if not husk else Vector2(16, -30))
	var warn := Color(1.0, 0.55, 0.35) if not husk else Color(0.45, 1.0, 0.92)
	_glow_sprite(tel, "Flare", Vector2.ZERO, warn, Vector2(40, 40))
	_light(tel, "Light", Vector2.ZERO, warn, 0.9, 0.35)

	var ap := AudioStreamPlayer2D.new()
	ap.bus = &"SFX"
	_add(e, ap, "AudioStreamPlayer2D")
	_light(e, "Glow", Vector2(0, -24), AETHER, 0.35, 0.35)

	if husk:
		e.set(&"display_name", "Aether Husk")
		e.set(&"max_health", 60.0)
		e.set(&"damage", 15.0)
		e.set(&"move_speed", 40.0)
		e.set(&"patrol_speed", 18.0)
		e.set(&"detect_range", 200.0)
		e.set(&"attack_range", 170.0)
		e.set(&"attack_height", 90.0)
		e.set(&"windup_time", 0.8)
		e.set(&"active_time", 0.1)
		e.set(&"recovery_time", 1.3)
		e.set(&"poise", 0.5)
	elif kind == "cave_golem":
		# этап 04: каменный голем пещеры (Enemy Galore I, Admurin, CC-BY 4.0) — медленный, тяжёлый удар о землю
		spr.scale = Vector2(1.5, 1.5)
		(hurt.get_node(^"CollisionShape2D") as CollisionShape2D).shape.size = Vector2(34, 44)
		e.set(&"display_name", "Пещерный голем")
		e.set(&"max_health", 90.0)
		e.set(&"damage", 18.0)
		e.set(&"move_speed", 32.0)
		e.set(&"patrol_speed", 15.0)
		e.set(&"detect_range", 170.0)
		e.set(&"attack_range", 40.0)
		e.set(&"recovery_time", 0.9)
		e.set(&"poise", 0.8)
		var ga: Array[Dictionary] = [
			{"anim": "slam", "range": 46.0, "windup": 0.75, "active": 0.2, "damage": 1.0, "lunge": 40.0,
				"size": Vector2(64, 26), "offset": Vector2(26, -12), "knockback": Vector2(220, -160),
				"shake": 0.45, "fx": "dust", "sfx": "boss_slam"},
		]
		e.set(&"attacks", ga)
	else:
		e.set(&"display_name", "Hollow Wanderer")
		e.set(&"max_health", 45.0)
		e.set(&"damage", 10.0)
		e.set(&"move_speed", 55.0)
		# этап 04: удар эфирной ладонью (дальше достаёт) и пинок с подбросом
		var wa: Array[Dictionary] = [
			{"anim": "palm", "range": 46.0, "windup": 0.5, "active": 0.18, "damage": 1.0, "lunge": 60.0,
				"size": Vector2(46, 22), "offset": Vector2(34, -26), "knockback": Vector2(170, -60), "fx": "wave"},
			{"anim": "kick", "range": 30.0, "windup": 0.42, "active": 0.16, "damage": 1.3, "lunge": 150.0,
				"size": Vector2(36, 34), "offset": Vector2(22, -22), "knockback": Vector2(200, -140), "shake": 0.15},
		]
		e.set(&"attacks", wa)
	return e


func _build_husk_bolt() -> Node:
	var b := Area2D.new()
	b.name = "HuskBolt"
	b.set_script(load("res://scripts/combat/projectile.gd"))
	b.collision_layer = 0
	b.collision_mask = WORLD | PLAYER_HURT
	b.set(&"kind", &"bolt")
	b.set(&"lifetime", 3.0)
	b.set(&"deflectable", true)  # золотая кайма: отбивается парированием
	b.set(&"knockback", Vector2(90, -40))
	var sf := _strip_frames(FX + "husk_bolt.png", Vector2i(26, 26), 3, &"fly", 12, true)
	_copy_anim(sf, spark_frames, &"pop", &"pop")
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = sf
	spr.animation = &"fly"
	spr.modulate = Color(1.15, 0.85, 1.2)
	_add(b, spr, "Sprite")
	var rim := _glow_sprite(b, "GoldRim", Vector2.ZERO, Color(1.0, 0.78, 0.3, 0.75), Vector2(22, 22))
	rim.z_index = -1
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 5.0
	cs.shape = c
	_add(b, cs, "CollisionShape2D")
	_light(b, "Light", Vector2.ZERO, Color(0.7, 0.5, 0.9), 0.8, 0.3)
	return b


## Снаряды заклинаний этапа 05: огненный шар (тёплый оранжевый) и сфера рикошета (холодный фиолетовый).
func _build_spell_projectile(id: String) -> Node:
	var fire := id == "fireball"
	var b := Area2D.new()
	b.name = "Fireball" if fire else "RicochetOrb"
	b.set_script(load("res://scripts/spells/%s.gd" % id))
	b.collision_layer = 0
	b.collision_mask = (WORLD if fire else 0) | ENEMY_HURT | MECHANISM
	b.set(&"kind", &"spell")
	var sf := _strip_frames(FX + id + ".png", Vector2i(24, 16) if fire else Vector2i(14, 14), 4, &"fly", 14, true)
	_copy_anim(sf, spark_frames, &"pop", &"pop")
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = sf
	spr.animation = &"fly"
	if not fire:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		spr.material = m
	_add(b, spr, "Sprite")
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 5.0 if fire else 4.0
	cs.shape = c
	_add(b, cs, "CollisionShape2D")
	var col := Color(1.0, 0.55, 0.2) if fire else Color(0.62, 0.5, 1.0)
	_light(b, "Light", Vector2.ZERO, col, 1.3, 0.5)
	var tr := CPUParticles2D.new()
	tr.amount = 22 if fire else 16
	tr.lifetime = 0.4 if fire else 0.55
	tr.local_coords = false
	tr.direction = Vector2(-1, 0)
	tr.spread = 30.0 if fire else 10.0
	tr.initial_velocity_min = 6.0
	tr.initial_velocity_max = 22.0
	tr.gravity = Vector2(0, -30) if fire else Vector2.ZERO
	tr.scale_amount_min = 1.0
	tr.scale_amount_max = 2.5 if fire else 1.8
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.4, 0.95) if fire else Color(0.85, 0.8, 1.0, 0.9))
	g.set_color(1, Color(0.8, 0.2, 0.05, 0.0) if fire else Color(0.35, 0.3, 0.9, 0.0))
	tr.color_ramp = g
	_add(b, tr, "Trail")
	return b


func _build_noctis() -> Node:
	var n := Node2D.new()
	n.name = "Noctis"
	n.set_script(load("res://scripts/spells/noctis_shell.gd"))
	var ring := AnimatedSprite2D.new()
	ring.sprite_frames = _strip_frames(FX + "aether_ring.png", Vector2i(64, 64), 3, &"default", 10, true)
	ring.modulate = Color(0.75, 0.6, 1.1, 0.9)
	_add(n, ring, "Ring")
	_light(n, "Light", Vector2.ZERO, Color(0.55, 0.45, 0.9), 0.9, 0.5)
	return n


# ================================================================ БОСС

## Огненный шар из пасти Хранителя (этап 05): 4 кадра 40×26, оранжевый или синий (фаза 2).
func _build_boss_fireball(blue: bool) -> Node:
	var b := Area2D.new()
	b.name = "BossFireballBlue" if blue else "BossFireball"
	b.set_script(load("res://scripts/bosses/boss_fireball.gd"))
	b.collision_layer = 0
	b.collision_mask = PLAYER_HURT
	b.add_to_group(&"boss_fx", true)
	b.set(&"kind", &"fireball")
	b.set(&"lifetime", 4.0)
	b.set(&"knockback", Vector2(150, -90))
	var sf := _strip_frames(FX + ("boss_fireball_blue.png" if blue else "boss_fireball.png"), Vector2i(40, 26), 4, &"fly", 14, true)
	_copy_anim(sf, spark_frames, &"pop", &"pop")
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = sf
	spr.animation = &"fly"
	spr.offset = Vector2(-8, 0)
	_add(b, spr, "Sprite")
	var col := Color(0.45, 0.65, 1.0) if blue else Color(1.0, 0.5, 0.18)
	var halo := _glow_sprite(b, "Halo", Vector2.ZERO, Color(col.r, col.g, col.b, 0.55), Vector2(48, 34))
	halo.z_index = -1
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 9.0
	cs.shape = c
	_add(b, cs, "CollisionShape2D")
	_light(b, "Light", Vector2.ZERO, col, 1.5, 0.7)
	var tr := CPUParticles2D.new()
	tr.amount = 28
	tr.lifetime = 0.5
	tr.local_coords = false
	tr.direction = Vector2(-1, 0)
	tr.spread = 25.0
	tr.initial_velocity_min = 8.0
	tr.initial_velocity_max = 28.0
	tr.gravity = Vector2(0, -40)
	tr.scale_amount_min = 1.5
	tr.scale_amount_max = 3.5
	var g := Gradient.new()
	g.set_color(0, Color(0.8, 0.9, 1.0, 0.95) if blue else Color(1.0, 0.85, 0.4, 0.95))
	g.set_color(1, Color(0.2, 0.3, 0.9, 0.0) if blue else Color(0.7, 0.15, 0.05, 0.0))
	tr.color_ramp = g
	_add(b, tr, "Trail")
	return b


## Столб синего пламени: сигил на полу → предупреждение → столб (blue_pillar.png, 6×28×160).
func _build_blue_pillar() -> Node:
	var p := Node2D.new()
	p.name = "BluePillar"
	p.set_script(load("res://scripts/bosses/blue_pillar.gd"))
	var sig := Sprite2D.new()
	sig.texture = load(FX + "pillar_sigil.png")
	sig.position = Vector2(0, -3)
	var am := CanvasItemMaterial.new()
	am.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sig.material = am
	_add(p, sig, "Sigil")
	var fl := AnimatedSprite2D.new()
	fl.sprite_frames = _strip_frames(FX + "blue_pillar.png", Vector2i(28, 160), 6, &"default", 16, true)
	fl.centered = true
	fl.offset = Vector2(0, -80)
	fl.material = am
	_add(p, fl, "Flame")
	var core := _glow_sprite(p, "Core", Vector2(0, -70), Color(0.75, 0.9, 1.0, 1.0), Vector2(26, 150))
	core.z_index = 1
	_light(p, "Light", Vector2(0, -40), Color(0.4, 0.6, 1.0), 0.0, 0.9)
	var sp := CPUParticles2D.new()
	sp.amount = 18
	sp.lifetime = 0.7
	sp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sp.emission_rect_extents = Vector2(14, 2)
	sp.direction = Vector2(0, -1)
	sp.spread = 12.0
	sp.gravity = Vector2(0, -30)
	sp.initial_velocity_min = 20.0
	sp.initial_velocity_max = 50.0
	sp.scale_amount_min = 1.0
	sp.scale_amount_max = 2.0
	sp.color = Color(0.55, 0.75, 1.0, 0.9)
	_add(p, sp, "Sparks")
	var hb := Area2D.new()
	hb.set_script(load("res://scripts/combat/hitbox.gd"))
	hb.collision_layer = 0
	hb.collision_mask = PLAYER_HURT
	hb.set(&"knockback", Vector2(60, -220))
	_add(p, hb, "Hitbox")
	_rect_shape(hb, Vector2(22, 150), Vector2(0, -75))
	return p


func _build_custos() -> Node:
	var b := CharacterBody2D.new()
	b.name = "Custos"
	b.set_script(load("res://scripts/bosses/custos.gd"))
	b.collision_layer = 0
	b.collision_mask = 0
	b.set(&"fireball_scene", load("res://scenes/bosses/boss_fireball.tscn"))
	b.set(&"fireball_blue_scene", load("res://scenes/bosses/boss_fireball_blue.tscn"))
	b.set(&"pillar_scene", load("res://scenes/bosses/blue_pillar.tscn"))
	var fo := _char_frames(CHAR + "bosses/custos")
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = fo[0]
	spr.offset = fo[1]
	spr.animation = &"idle"
	_add(b, spr, "AnimatedSprite2D")
	_rect_shape(b, Vector2(40, 80), Vector2(0, -40))
	var hc := Node.new()
	hc.set_script(load("res://scripts/combat/health_component.gd"))
	_add(b, hc, "HealthComponent")
	var hurt := Area2D.new()
	hurt.set_script(load("res://scripts/combat/hurtbox.gd"))
	hurt.collision_layer = ENEMY_HURT
	hurt.collision_mask = 0
	_add(b, hurt, "Hurtbox")
	_rect_shape(hurt, Vector2(56, 96), Vector2(0, -52))
	var slam := Area2D.new()
	slam.set_script(load("res://scripts/combat/hitbox.gd"))
	slam.collision_layer = 0
	slam.collision_mask = PLAYER_HURT
	slam.position = Vector2(48, -22)
	_add(b, slam, "SlamHitbox")
	slam.set(&"knockback", Vector2(230, -130))
	slam.set(&"parryable", true)  # золотое свечение головы — сигнал «можно парировать»
	_rect_shape(slam, Vector2(84, 44), Vector2.ZERO)

	_light(b, "AetherGlow", Vector2(0, -70), AETHER, 0.0, 1.4)
	var gm := _glow_sprite(b, "GroundMark", Vector2(50, -2), Color(0.5, 1.0, 0.9, 0.9), Vector2(110, 14))
	gm.texture = _light_texture()
	var motes := CPUParticles2D.new()
	motes.position = Vector2(0, -60)
	motes.amount = 24
	motes.lifetime = 1.6
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(40, 50)
	motes.direction = Vector2(0, -1)
	motes.spread = 30.0
	motes.gravity = Vector2(0, -12)
	motes.initial_velocity_min = 4.0
	motes.initial_velocity_max = 12.0
	motes.scale_amount_min = 1.0
	motes.scale_amount_max = 2.0
	motes.color = Color(0.5, 1.0, 0.9, 0.7)
	_add(b, motes, "Motes")
	_glow_sprite(b, "HeadGlow", Vector2(-19, -85), Color(1.0, 0.82, 0.3, 0.0), Vector2(56, 48))
	_glow_sprite(b, "MouthGlow", Vector2(-24, -80), Color(1.6, 0.85, 0.35, 0.0), Vector2(40, 34))
	_light(b, "MouthLight", Vector2(-24, -80), Color(1.0, 0.55, 0.2), 0.0, 0.8)
	var suck := CPUParticles2D.new()
	suck.position = Vector2(-24, -80)
	suck.amount = 30
	suck.lifetime = 0.5
	suck.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	suck.emission_sphere_radius = 30.0
	suck.radial_accel_min = -160.0
	suck.radial_accel_max = -110.0
	suck.gravity = Vector2.ZERO
	suck.scale_amount_min = 1.0
	suck.scale_amount_max = 2.0
	suck.color = Color(1.0, 0.6, 0.25)
	suck.emitting = false
	_add(b, suck, "MouthSuck")
	var aura := CPUParticles2D.new()
	aura.position = Vector2(0, -50)
	aura.amount = 40
	aura.lifetime = 1.1
	aura.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	aura.emission_rect_extents = Vector2(34, 46)
	aura.direction = Vector2(0, -1)
	aura.spread = 15.0
	aura.gravity = Vector2(0, -60)
	aura.initial_velocity_min = 10.0
	aura.initial_velocity_max = 30.0
	aura.scale_amount_min = 1.5
	aura.scale_amount_max = 3.0
	var ag := Gradient.new()
	ag.set_color(0, Color(0.7, 0.85, 1.0, 0.85))
	ag.set_color(1, Color(0.15, 0.3, 1.0, 0.0))
	aura.color_ramp = ag
	aura.emitting = false
	_add(b, aura, "BlueAura")
	var pc := Node.new()
	pc.set_script(load("res://scripts/bosses/boss_phase_controller.gd"))
	_add(b, pc, "BossPhaseController")
	return b


# ================================================================ ОБЪЕКТЫ

func _build_pickup() -> Node:
	var p := Area2D.new()
	p.name = "Pickup"
	p.set_script(load("res://scripts/objects/pickup.gd"))
	var s := Sprite2D.new()
	s.texture = load(TEMP + "mephirite.png")
	s.offset = Vector2(0, -8)
	_add(p, s, "Sprite")
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 9.0
	cs.shape = c
	cs.position = Vector2(0, -8)
	_add(p, cs, "CollisionShape2D")
	_light(p, "Glow", Vector2(0, -8), AETHER, 0.6, 0.3)
	return p


func _build_gate() -> Node:
	var g := Node2D.new()
	g.name = "Gate"
	g.set_script(load("res://scripts/objects/gate.gd"))
	g.set(&"lift", 60.0)
	var s := Sprite2D.new()
	s.texture = load(ENV + "backgrounds/castle_gate.png")
	s.scale = Vector2(0.5, 0.5)
	s.offset = Vector2(0, -64)  # нижний край — на полу (после масштаба: 24×64)
	s.modulate = STONE_TINT
	_add(g, s, "Sprite")
	var body := StaticBody2D.new()
	body.collision_layer = WORLD
	_add(g, body, "Body")
	_rect_shape(body, Vector2(14, 64), Vector2(0, -32))
	return g


func _gate(parent: Node, name: String, foot: Vector2) -> Node:
	return _inst(parent, OBJ + "gate.tscn", name, foot)


func _enemy(parent: Node, kind: String, name: String, foot: Vector2, face := -1.0, drops := {}) -> Node:
	var e := _inst(parent, "res://scenes/enemies/%s.tscn" % kind, name, foot)
	e.set(&"facing", face)
	e.set(&"drops", drops)
	return e


func _chest(parent: Node, name: String, foot: Vector2, loot: Dictionary, label: String, after: Array = [], tex := "") -> Area2D:
	var c := _interactable(parent, name, "res://scripts/objects/chest.gd", foot, TEMP + "chest_closed.png" if tex == "" else tex)
	c.set(&"display_name", label)
	c.set(&"action_verb", "Открыть")
	c.set(&"open_texture", load(TEMP + "chest_open.png") if tex == "" else load(tex))
	c.set(&"loot", loot)
	return c


func _note(parent: Node, name: String, foot: Vector2, label: String, note_id := "", page_id := "", after: Array = []) -> Area2D:
	var m := _interactable(parent, name, "res://scripts/objects/manuscript.gd", foot, TEMP + "manuscript.png", label)
	m.set(&"action_verb", "Прочитать")
	m.set(&"note_id", StringName(note_id))
	m.set(&"page_id", StringName(page_id))
	_light(m, "Glint", Vector2(0, -6), CANDLE, 0.4, 0.25)
	return m


func _deposit(parent: Node, name: String, foot: Vector2, amount: int) -> Area2D:
	var d := _mineral(parent, name, foot, true) as Area2D
	d.set(&"amount", amount)
	d.set(&"display_name", "Мефиритовая жила")
	d.set(&"action_verb", "Отколоть")
	d.set(&"glow", d.get_node("Glow"))
	return d


func _trigger(parent: Node, name: String, rect: Rect2, lines: Array = [], hint := "", extra := {}) -> Area2D:
	var t := Area2D.new()
	t.set_script(load("res://scripts/objects/event_trigger.gd"))
	t.position = rect.get_center()
	_add(parent, t, name)
	# этап 06: внутренние монологи героя убраны — строки lines больше не записываются
	t.set(&"hint_text", hint)
	for k in extra:
		t.set(StringName(k), extra[k])
	_rect_shape(t, rect.size, Vector2.ZERO)
	return t


func _checkpoint(parent: Node, name: String, foot: Vector2, entrance := "checkpoint") -> Area2D:
	var c := _interactable(parent, name, "res://scripts/objects/checkpoint.gd", foot, ENV + "props/cemetery_hooded_statue.png")
	c.set(&"entrance", StringName(entrance))
	var l := _light(c, "Flame", Vector2(0, -40), CANDLE, 0.35, 1.3, true)
	c.set(&"light", l)
	_glow_sprite(c, "Ember", Vector2(0, -38), Color(1.0, 0.7, 0.4, 0.8), Vector2(18, 18))
	return c


# ---------------------------------------------------------------- этап 06: жители, книги, жизнь

const S6 := "res://assets/environment/stage06/"
const NPC_DIR := "res://assets/adapted/characters/npc/"


func _npc(parent: Node, npc_id: String, display: String, foot: Vector2, face: float, behavior: String, look_dir := 1.0) -> Area2D:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(NPC_DIR + npc_id + ".json"))
	var a := Area2D.new()
	a.set_script(load("res://scripts/npc/npc.gd"))
	a.position = foot
	_add(parent, a, npc_id.to_pascal_case())
	a.set(&"npc_id", npc_id)
	a.set(&"display_name", display)
	a.set(&"sheet_path", NPC_DIR + npc_id + ".png")
	a.set(&"frame_count", int(meta.frames))
	a.set(&"facing", face)
	a.set(&"idle_behavior", StringName(behavior))
	a.set(&"look_dir", look_dir)
	_rect_shape(a, Vector2(28, 40), Vector2(0, -20))
	return a


func _lore_book(parent: Node, name: String, foot: Vector2, book_id: String, tex: String) -> Area2D:
	var b := _interactable(parent, name, "res://scripts/objects/lore_book.gd", foot, S6 + tex + ".png")
	b.set(&"book_id", book_id)
	_light(b, "Glint", Vector2(0, -6), CANDLE, 0.4, 0.25)
	return b


func _hang(parent: Node, name: String, tex: String, top: Vector2, amp := 0.04, tint := Color.WHITE) -> Sprite2D:
	var t: Texture2D = load(S6 + tex + ".png")
	var s := _sprite(parent, name, S6 + tex + ".png", top + Vector2(0, t.get_height()), false, tint)
	s.set_script(load("res://scripts/levels/sway.gd"))
	s.set(&"amplitude", amp)
	return s


func _ambient(r: Node, sounds: Array, lo := 6.0, hi := 14.0, vol := -14.0) -> void:
	var n := Node2D.new()
	n.set_script(load("res://scripts/levels/ambient_sounds.gd"))
	_add(r.get_node("AtmosphericEffects"), n, "AmbientSounds")
	n.set(&"sounds", PackedStringArray(sounds))
	n.set(&"min_interval", lo)
	n.set(&"max_interval", hi)
	n.set(&"volume_db", vol)


func _critter(r: Node, name: String, kind: String, pos: Vector2, x_min := -60.0, x_max := 60.0) -> void:
	var n := Node2D.new()
	n.set_script(load("res://scripts/levels/critter.gd"))
	n.position = pos
	_add(r.get_node("Objects/Decorations"), n, name)
	n.set(&"kind", kind)
	n.set(&"x_min", x_min)
	n.set(&"x_max", x_max)


func _paint_back(r: Node, rect: Rect2i, rows := 4) -> void:
	var btm := r.get_node("BackgroundTileMap") as TileMapLayer
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			btm.set_cell(Vector2i(x, y), SRC_CASTLE, Vector2i(x % 8, rows + y % 2))


func _castle_parallax(r: Node) -> void:
	var bg := r.get_node("ParallaxBackground")
	var far := bg.get_node("FarLayer") as Parallax2D
	far.repeat_size = Vector2(960, 0)
	_strip(far, "Hall", ENV + "backgrounds/castle_interior_bg.png", Vector2(0, 0), 960 * 2, Color(0.8, 0.8, 0.85))
	var near := bg.get_node("NearLayer") as Parallax2D
	near.repeat_size = Vector2(150, 0)
	_sprite(near, "PillarA", ENV + "backgrounds/castle_pillar_a.png", Vector2(20, 304), false, Color(1.1, 1.1, 1.15))
	_sprite(near, "PillarB", ENV + "backgrounds/castle_pillar_b.png", Vector2(95, 304), false, Color(1.1, 1.1, 1.15))


func _cave_parallax(r: Node) -> void:
	var bg := r.get_node("ParallaxBackground")
	var far := bg.get_node("FarLayer") as Parallax2D
	far.repeat_size = Vector2(192, 0)
	_strip(far, "Depths", ENV + "backgrounds/cave_far.png", Vector2(0, 0), 192 * 5)
	var mid := bg.get_node("MidLayer") as Parallax2D
	mid.repeat_size = Vector2(512, 0)
	_strip(mid, "BackWalls", ENV + "backgrounds/cave_back_walls.png", Vector2(0, 16), 512 * 3, Color(0.8, 0.85, 0.85))


## Этап 04: живые частицы окружения (код, без внешних ассетов).
##   drips — капли с потолка пещеры, motes — эфирные искры, dust — пыль в лучах,
##   fireflies — светлячки, embers — искры у огня, leaves — падающие листья.
func _particles(parent: Node, name: String, kind: String, rect: Rect2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = rect.get_center()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = rect.size * 0.5
	p.local_coords = false
	var g := Gradient.new()
	var col := Color.WHITE
	var add := true
	match kind:
		"drips":
			p.amount = 10
			p.lifetime = 1.6
			p.gravity = Vector2(0, 260)
			p.direction = Vector2.DOWN
			p.initial_velocity_min = 0.0
			p.initial_velocity_max = 5.0
			p.scale_amount_min = 1.0
			p.scale_amount_max = 1.0
			col = Color(0.62, 0.85, 0.9, 0.8)
			add = false
		"motes":
			p.amount = 26
			p.lifetime = 6.0
			p.gravity = Vector2.ZERO
			p.direction = Vector2(0.15, -1)
			p.spread = 35.0
			p.initial_velocity_min = 3.0
			p.initial_velocity_max = 9.0
			p.scale_amount_min = 1.0
			p.scale_amount_max = 2.0
			col = Color(0.65, 1.0, 0.92, 0.9)
		"dust":
			p.amount = 22
			p.lifetime = 9.0
			p.gravity = Vector2(0, 1.5)
			p.direction = Vector2(1, 0.1)
			p.spread = 50.0
			p.initial_velocity_min = 1.5
			p.initial_velocity_max = 5.0
			p.scale_amount_min = 1.0
			p.scale_amount_max = 1.0
			col = Color(0.78, 0.8, 0.86, 0.45)
		"fireflies":
			p.amount = 16
			p.lifetime = 5.0
			p.gravity = Vector2.ZERO
			p.direction = Vector2(1, -0.3)
			p.spread = 180.0
			p.initial_velocity_min = 4.0
			p.initial_velocity_max = 10.0
			p.angular_velocity_min = 0.0
			p.scale_amount_min = 1.0
			p.scale_amount_max = 2.0
			col = Color(0.85, 1.0, 0.55, 0.95)
		"embers":
			p.amount = 14
			p.lifetime = 2.2
			p.gravity = Vector2(0, -18)
			p.direction = Vector2.UP
			p.spread = 30.0
			p.initial_velocity_min = 6.0
			p.initial_velocity_max = 16.0
			p.scale_amount_min = 1.0
			p.scale_amount_max = 1.5
			col = Color(1.0, 0.68, 0.32, 0.95)
		"leaves":
			p.amount = 8
			p.lifetime = 8.0
			p.gravity = Vector2(4, 10)
			p.direction = Vector2(1, 1)
			p.spread = 40.0
			p.initial_velocity_min = 4.0
			p.initial_velocity_max = 10.0
			p.scale_amount_min = 2.0
			p.scale_amount_max = 2.0
			col = Color(0.35, 0.32, 0.22, 0.9)
			add = false
	p.preprocess = p.lifetime
	g.set_color(0, Color(col, 0.0))
	g.set_color(1, Color(col, 0.0))
	g.add_point(0.15, col)
	g.add_point(0.8, col)
	p.color_ramp = g
	if add:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		p.material = m
	_add(parent, p, name)
	return p


func _set_room(r: Node, music: String, ambience: String, cp := "") -> void:
	r.set(&"music", StringName(music))
	r.set(&"ambience", StringName(ambience))
	r.set(&"checkpoint_entrance", StringName(cp))


# ================================================================ R01 ЛУННЫЙ БЕРЕГ

func _r01() -> Node:
	var W := 64
	var r := _room("room_01_shore", "Лунный берег", Vector2i(W, 16), Color(0.50, 0.56, 0.70))
	_set_room(r, "shore", "water", "Start")
	var g := _grid(W, 16)
	_fill(g, 0, 13, W - 1, 15)
	_fill(g, 0, 7, 2, 12)
	_fill(g, 10, 13, 25, 14, ".")
	_fill(g, 10, 14, 11, 14)
	_fill(g, 24, 14, 25, 14)
	_fill(g, 42, 11, 47, 12)
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_SHORE)

	var bg := r.get_node("ParallaxBackground")
	_strip(bg.get_node("FarLayer"), "MoonSky", ENV + "backgrounds/moon_sky.png", Vector2(0, -4), 384 * 4)
	(bg.get_node("FarLayer") as Parallax2D).repeat_size = Vector2(384, 0)
	_strip(bg.get_node("MidLayer"), "Mountains", ENV + "backgrounds/cold_mountains.png", Vector2(0, 36), 192 * 5, Color(0.8, 0.85, 0.95))
	(bg.get_node("MidLayer") as Parallax2D).repeat_size = Vector2(192, 0)
	var near := bg.get_node("NearLayer") as Parallax2D
	near.repeat_size = Vector2(64, 0)
	_strip(near, "Forest", ENV + "backgrounds/night_forest.png", Vector2(0, 104), 64 * 10)
	_strip(near, "Lake", ENV + "water/water_strip.png", Vector2(0, 184), 64 * 10, Color(0.75, 0.8, 0.9))

	var props := r.get_node("BackgroundProps")
	_sprite(props, "DeadTreeCliff", ENV + "props/cemetery_tree_a.png", Vector2(40, 116))
	_sprite(props, "Bush", ENV + "props/cemetery_bush.png", Vector2(150, 212))
	_sprite(props, "CartRemains", ENV + "props/town_cart.png", Vector2(470, 212), true, Color(0.85, 0.85, 0.9))
	_sprite(props, "Crates", ENV + "props/town_crate.png", Vector2(430, 210), false, Color(0.8, 0.8, 0.85))
	_sprite(props, "StoneA", ENV + "props/cemetery_stone_a.png", Vector2(540, 210))
	_sprite(props, "BigTree", ENV + "props/cemetery_tree_big.png", Vector2(640, 212))
	_sprite(props, "Grass1", ENV + "props/cemetery_grass.png", Vector2(420, 210))
	_sprite(props, "Grass2", ENV + "props/cemetery_grass.png", Vector2(720, 178), true)
	_sprite(props, "HoodedStatue", ENV + "props/cemetery_hooded_statue.png", Vector2(810, 210))
	_sprite(props, "StoneB", ENV + "props/cemetery_stone_b.png", Vector2(880, 210))
	_sprite(props, "PassageGate", ENV + "backgrounds/castle_gate.png", Vector2(1000, 210), false, Color(1.6, 1.6, 1.7))
	_water(r.get_node("Objects/Decorations"), "ShoreWater", Rect2(160, 226, 256, 32))

	var it := r.get_node("Objects/Interactables")
	_chest(it, "CartChest", Vector2(500, 208), {"tinder": 1, "bandage": 2, "gold": 6}, "Ящик в повозке", [
		"Огниво, чистая ткань и пара монет. Ткань сгодится на повязки.",
		"Кто бросил повозку посреди дороги? Колёса целы, лошади нет.",
	])
	_note(it, "ShoreJournal", Vector2(580, 208), "Обрывок дорожного журнала", "shore_journal")
	_lantern(it, "Lantern", Vector2(950, 208))
	_npc(it, "edgar", "Эдгар", Vector2(906, 208), -1.0, "look", 1.0)
	_critter(r, "Moth", "moth", Vector2(949, 120))
	_ambient(r, ["wood_creak", "distant_rumble"], 10.0, 22.0, -18.0)

	var trig := r.get_node("Objects")
	_trigger(trig, "WakeUp", Rect2(40, 140, 60, 70), [
		"Холодно… Вода у самых ног.",
		"Как я здесь оказался? Последнее, что помню, — дорога и туман.",
		"Нужно подняться. Дом не мог остаться так далеко.",
	], "{move_left} / {move_right} — идти, {jump} — прыжок, {interact} — взаимодействие.")
	_trigger(trig, "CartHint", Rect2(380, 140, 60, 70), [], "")

	var lighting := r.get_node("Lighting")
	_light(lighting, "Moonlight", Vector2(300, 40), MOON, 0.55, 3.0)
	_light(lighting, "MoonOnWater", Vector2(290, 230), MOON, 0.35, 1.2)
	var fx := r.get_node("AtmosphericEffects")
	_fog(fx, "FogLow", Rect2(-40, 168, W * T + 80, 56), 0.30)
	_fog(fx, "FogHigh", Rect2(-40, 120, W * T + 80, 40), 0.12)
	_particles(fx, "Fireflies", "fireflies", Rect2(0, 150, W * T, 70))
	var fg := r.get_node("Foreground") as Parallax2D
	_foreground(fg, "TreeFg", ENV + "props/cemetery_tree_b.png", Vector2(860, 270), Color(0.14, 0.15, 0.2), true)
	_foreground(fg, "TreeFgB", ENV + "props/cemetery_tree_a.png", Vector2(240, 280), Color(0.14, 0.15, 0.2))

	_entrance(r, "Start", Vector2(72, 208), 1.0, true)
	_entrance(r, "from_entrance", Vector2(990, 208), -1.0)
	_exit(r, "ToEntrance", Rect2(1020, 96, 24, 128), R02, "from_shore")
	return r


# ================================================================ R02 ВХОД В ПОДЗЕМЕЛЬЕ

func _r02() -> Node:
	var W := 72
	var H := 22
	var r := _room("room_02_entrance", "Забытый проход", Vector2i(W, H), Color(0.56, 0.58, 0.68))
	_set_room(r, "dungeon", "cave")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 19, W - 1, H - 1)
	_fill(g, 0, 2, 1, 14)
	_fill(g, 46, 9, W - 1, 10)       # верхняя галерея — боковая ветка
	_fill(g, 68, 2, W - 1, 4)        # конец галереи: проём (ряды 5–8) к катакомбам
	_fill(g, 70, 11, W - 1, 14)      # проём дальше — ряды 15–18
	_fill(g, 12, 17, 13, 18)
	_fill(g, 22, 17, 25, 17, "=")
	_fill(g, 28, 15, 31, 15, "=")
	_fill(g, 34, 13, 37, 13, "=")
	_fill(g, 40, 11, 43, 11, "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_paint_back(r, Rect2i(46, 11, 24, 8))
	_paint_back(r, Rect2i(50, 2, 18, 7))

	var bg := r.get_node("ParallaxBackground")
	_castle_parallax(r)
	var mid := bg.get_node("MidLayer") as Parallax2D
	mid.repeat_size = Vector2(420, 0)
	_sprite(mid, "Window", ENV + "backgrounds/castle_window.png", Vector2(90, 250), false, Color(1.3, 1.3, 1.35))
	_sprite(mid, "Statue", ENV + "backgrounds/castle_statue.png", Vector2(300, 260), false, Color(1.2, 1.2, 1.25))

	var props := r.get_node("BackgroundProps")
	_sprite(props, "LampWallA", ENV + "backgrounds/castle_lamp_wall.png", Vector2(200, 304), false, STONE_TINT)
	_sprite(props, "Arch", ENV + "backgrounds/castle_arch.png", Vector2(470, 304), false, STONE_TINT)
	_sprite(props, "Gargoyle", ENV + "backgrounds/castle_gargoyle.png", Vector2(620, 304), false, STONE_TINT)
	_sprite(props, "LampWallB", ENV + "backgrounds/castle_lamp_wall.png", Vector2(900, 304), false, STONE_TINT)
	_sprite(props, "GalleryWindow", ENV + "architecture/church_window_candle.png", Vector2(880, 120))
	_sprite(props, "Stairs", ENV + "backgrounds/castle_hall_stairs.png", Vector2(780, 304), false, Color(1.4, 1.4, 1.45))
	for i in 3:
		_sprite(props, "Chain%d" % i, ENV + "architecture/castle_chain.png", Vector2(330 + i * 170, 96))

	var it := r.get_node("Objects/Interactables")
	_lantern(it, "Lantern", Vector2(560, 304))
	_note(it, "PlagueNote", Vector2(820, 144), "Записка привратника", "plague_note")
	_chest(it, "GalleryChest", Vector2(1040, 144), {"bandage": 1, "mephirite": 1}, "Сундук привратника")

	var lighting := r.get_node("Lighting")
	_light(lighting, "LampA", Vector2(200, 230), WARM, 1.0, 1.0, true)
	_light(lighting, "LampB", Vector2(900, 230), WARM, 1.0, 1.0, true)
	_light(lighting, "GalleryCandle", Vector2(880, 92), CANDLE, 0.9, 0.7, true)
	_light(lighting, "ColdShaft", Vector2(420, 60), MOON, 0.45, 2.2)
	_fog(r.get_node("AtmosphericEffects"), "Dust", Rect2(-40, 250, W * T + 80, 60), 0.16, Color(0.55, 0.58, 0.66))
	_particles(r.get_node("AtmosphericEffects"), "Dust", "dust", Rect2(0, 40, W * T, 260))
	_particles(r.get_node("AtmosphericEffects"), "Drips", "drips", Rect2(60, 34, W * T - 120, 4))
	_ambient(r, ["drip", "chain_clink", "distant_rumble"], 5.0, 12.0)
	_critter(r, "Rat", "rat", Vector2(560, 304), -120.0, 140.0)
	var fg := r.get_node("Foreground") as Parallax2D
	for i in 3:
		_foreground(fg, "Column%d" % i, ENV + "foregrounds/church_column.png", Vector2(260 + i * 460, 370), Color(0.22, 0.22, 0.28))

	_trigger(r.get_node("Objects"), "EnterDark", Rect2(40, 240, 60, 64), [
		"Своды старше, чем любой дом в округе. Кто их выстроил — и зачем так глубоко?",
	])
	_exit(r, "ToShore", Rect2(-20, 240, 24, 64), R01, "from_entrance")
	_exit(r, "ToFight", Rect2(W * T - 4, 240, 24, 64), R03, "from_entrance")
	_exit(r, "ToCatacombs", Rect2(W * T - 4, 80, 24, 64), R16, "from_entrance")
	_entrance(r, "from_catacombs", Vector2(W * T - 40, 144), -1.0)
	_entrance(r, "from_shore", Vector2(48, 304), 1.0, true)
	_entrance(r, "from_fight", Vector2(W * T - 48, 304), -1.0)
	return r


# ================================================================ R03 ПЕРВАЯ ВСТРЕЧА

func _r03() -> Node:
	var W := 40
	var H := 18
	var r := _room("room_03_first_fight", "Нижний коридор", Vector2i(W, H), Color(0.52, 0.54, 0.64))
	_set_room(r, "dungeon", "cave", "from_entrance")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 15, W - 1, H - 1)     # пол: поверхность y = 240
	_fill(g, 0, 2, 1, 10)             # слева проём — ряды 11–14
	_fill(g, 27, 9, W - 1, 10)        # верхний уступ: поверхность y = 144
	_fill(g, 38, 2, W - 1, 4)         # над треснувшей кладкой (ряды 5–8)
	_fill(g, 18, 13, 21, 13, "=")
	_fill(g, 22, 11, 25, 11, "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_paint_back(r, Rect2i(2, 2, 36, 13))
	_castle_parallax(r)

	var props := r.get_node("BackgroundProps")
	_sprite(props, "Lamp", ENV + "backgrounds/castle_lamp_wall.png", Vector2(120, 240), false, STONE_TINT)
	_sprite(props, "Statue", ENV + "backgrounds/castle_statue.png", Vector2(300, 240), false, Color(1.1, 1.1, 1.15))
	_sprite(props, "Chain", ENV + "architecture/castle_chain.png", Vector2(250, 96))
	_sprite(props, "Barrel", ENV + "props/town_barrel.png", Vector2(60, 240), false, Color(0.8, 0.8, 0.85))

	# треснувшая кладка: другой камень и эфирный свет из щелей
	var wall := StaticBody2D.new()
	wall.set_script(load("res://scripts/objects/breakable_wall.gd"))
	wall.collision_layer = WORLD
	wall.position = Vector2(616, 144)
	_add(r.get_node("Objects"), wall, "CrackedWall")
	var ws := _sprite(wall, "Sprite", ENV + "architecture/castle_wall_block.png", Vector2.ZERO, false, Color(0.95, 0.9, 0.85))
	ws.region_enabled = true
	ws.region_rect = Rect2(0, 19, 32, 64)
	ws.offset = Vector2(0, -32)
	_rect_shape(wall, Vector2(32, 64), Vector2(0, -32))
	var wh := Area2D.new()
	wh.set_script(load("res://scripts/combat/hurtbox.gd"))
	wh.collision_layer = ENEMY_HURT
	_add(wall, wh, "Hurtbox")
	_rect_shape(wh, Vector2(40, 64), Vector2(-4, -32))
	var rub := CPUParticles2D.new()
	rub.emitting = false
	rub.one_shot = true
	rub.amount = 30
	rub.lifetime = 0.9
	rub.explosiveness = 0.9
	rub.position = Vector2(0, -32)
	rub.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rub.emission_rect_extents = Vector2(14, 30)
	rub.direction = Vector2(-1, -0.5)
	rub.spread = 50.0
	rub.initial_velocity_min = 40.0
	rub.initial_velocity_max = 110.0
	rub.gravity = Vector2(0, 400)
	rub.scale_amount_min = 1.5
	rub.scale_amount_max = 3.0
	rub.color = Color(0.55, 0.52, 0.5)
	_add(wall, rub, "Rubble")
	var crack := _light(wall, "Leak", Vector2(-10, -30), AETHER, 0.35, 0.5)
	crack.set_script(load("res://scripts/levels/mineral_glow.gd"))
	wall.set(&"sprite", ws)
	wall.set(&"hint_light", crack)

	var enc := Node2D.new()
	enc.set_script(load("res://scripts/levels/encounter.gd"))
	_add(r.get_node("Objects"), enc, "FirstEncounter")
	var en := _node2d(enc, "Enemies")
	_enemy(en, "hollow_wanderer", "Wanderer", Vector2(470, 240), -1.0, {"mephirite": 1})
	var tr := Area2D.new()
	tr.position = Vector2(240, 208)
	_add(enc, tr, "Trigger")
	_rect_shape(tr, Vector2(32, 64), Vector2.ZERO)
	var gate := _gate(r.get_node("Objects"), "ExitGate", Vector2(584, 240))
	var gp: Array[NodePath] = [enc.get_path_to(gate)]
	enc.set(&"gates", gp)
	enc.set(&"tutorial", true)
	enc.set(&"clear_lines", PackedStringArray([
		"Оно… рассыпалось светом. Это был человек — когда-то.",
		"В пыли осталось что-то мерцающее. Камень тёплый на ощупь.",
	]))

	_trigger(r.get_node("Objects"), "LedgeHint", Rect2(440, 100, 48, 44), [
		"Кладка в углу другая — светлее, и из щелей тянет холодным светом.",
	], "")

	var lighting := r.get_node("Lighting")
	_light(lighting, "Lamp", Vector2(120, 170), WARM, 1.0, 1.0, true)
	_light(lighting, "Shaft", Vector2(380, 60), MOON, 0.4, 1.8)
	_light(lighting, "Gate", Vector2(584, 200), WARM, 0.5, 0.6, true)
	_fog(r.get_node("AtmosphericEffects"), "Dust", Rect2(-40, 190, W * T + 80, 56), 0.14, Color(0.55, 0.58, 0.66))
	_particles(r.get_node("AtmosphericEffects"), "Dust", "dust", Rect2(0, 40, W * T, 170))
	_particles(r.get_node("AtmosphericEffects"), "Drips", "drips", Rect2(40, 34, W * T - 80, 4))
	_ambient(r, ["drip", "chain_clink"], 5.0, 12.0)
	_hang(props, "HangChain", "chain", Vector2(160, 32), 0.03)

	_exit(r, "ToEntrance", Rect2(-20, 176, 24, 64), R02, "from_fight")
	_exit(r, "ToCavern", Rect2(W * T - 4, 176, 24, 64), R05, "from_fight")
	_exit(r, "ToSecret", Rect2(W * T - 4, 80, 24, 64), R04, "from_fight")
	_entrance(r, "from_entrance", Vector2(48, 240), 1.0, true)
	_entrance(r, "from_cavern", Vector2(W * T - 40, 240), -1.0)
	_entrance(r, "from_secret", Vector2(W * T - 56, 144), -1.0)
	return r


# ================================================================ R04 ТАЙНАЯ КОМНАТА

func _r04() -> Node:
	var W := 27
	var H := 15
	var r := _room("room_04_secret", "Тайная келья", Vector2i(W, H), Color(0.42, 0.40, 0.52))
	_set_room(r, "cavern", "cave")
	r.set(&"fixed_camera", true)
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 12, W - 1, H - 1)
	_fill(g, 0, 2, 1, 7)
	_fill(g, 25, 2, W - 1, 11)
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_paint_back(r, Rect2i(2, 2, 23, 10))

	var props := r.get_node("BackgroundProps")
	_sprite(props, "Niche", ENV + "backgrounds/church_niche.png", Vector2(120, 192))
	_sprite(props, "Gargoyle", ENV + "backgrounds/church_gargoyle.png", Vector2(330, 192), false, Color(0.85, 0.85, 0.9))
	_sprite(props, "WindowDark", ENV + "architecture/church_window_dark.png", Vector2(220, 120))
	_sprite(props, "Crates", ENV + "props/town_crates.png", Vector2(60, 192), false, Color(0.7, 0.72, 0.8))

	var it := r.get_node("Objects/Interactables")
	_chest(it, "SealChest", Vector2(250, 192), {"sigillum_antiquum": 1, "noctarium": 3}, "Запечатанный ларец", [
		"Печать старше всего, что я видел. Рядом с ней эфир будто легче.",
		"И тёмные кристаллы — не мефирит. Холодные, как ночная вода.",
	])
	_note(it, "NoctisFormula", Vector2(170, 192), "Тёмный лист", "", "page_noctis")
	_note(it, "SecretNote", Vector2(300, 192), "Заметки на полях", "secret_note")

	var lighting := r.get_node("Lighting")
	_light(lighting, "Candle", Vector2(220, 100), CANDLE, 0.8, 0.8, true)
	_light(lighting, "Aether", Vector2(250, 170), Color(0.55, 0.45, 0.9), 0.8, 1.0)
	_fog(r.get_node("AtmosphericEffects"), "Haze", Rect2(0, 140, W * T, 60), 0.12, Color(0.55, 0.5, 0.7))
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(0, 100, W * T, 80))

	_trigger(r.get_node("Objects"), "Found", Rect2(40, 128, 40, 64), [
		"Тайник. Кто-то прятал здесь вещи от чужих глаз — и от того, что бродит внизу.",
	])
	_exit(r, "ToFight", Rect2(-20, 128, 24, 64), R03, "from_secret")
	_entrance(r, "from_fight", Vector2(48, 192), 1.0, true)
	return r


# ================================================================ R05 МЕФИРИТОВАЯ ПЕЩЕРА

func _r05() -> Node:
	var W := 52
	var H := 20
	var r := _room("room_05_cavern", "Мефиритовая пещера", Vector2i(W, H), Color(0.42, 0.52, 0.58))
	_set_room(r, "cavern", "cave")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 2)
	_fill(g, 8, 3, 12, 3)
	_fill(g, 26, 3, 33, 4)
	_fill(g, 40, 3, 43, 3)
	_fill(g, 0, 3, 1, 12)
	_fill(g, 0, 17, W - 1, H - 1)
	_fill(g, 20, 17, 28, 18, ".")
	_fill(g, 14, 15, 16, 16)
	_fill(g, 36, 13, W - 1, 16)       # верхний уступ: поверхность y = 208
	_fill(g, 49, 3, W - 1, 8)         # проём дальше — ряды 9–12
	_fill(g, 31, 15, 34, 15, "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CAVE)
	_cave_parallax(r)

	var props := r.get_node("BackgroundProps")
	_sprite(props, "Crates", ENV + "props/town_crates.png", Vector2(110, 272), false, Color(0.75, 0.8, 0.85))
	_sprite(props, "Barrel", ENV + "props/town_barrel.png", Vector2(160, 272), false, Color(0.75, 0.8, 0.85))
	_sprite(props, "Chain", ENV + "architecture/castle_chain.png", Vector2(450, 112))

	var deco := r.get_node("Objects/Decorations")
	_water(deco, "Pool", Rect2(320, 278, 144, 34))
	_mineral(deco, "CrystalA", Vector2(240, 240), false)
	_mineral(deco, "CrystalEntry", Vector2(120, 272), false)
	_mineral(deco, "CrystalB", Vector2(600, 208), false)
	_mineral(deco, "CrystalC", Vector2(760, 208), false)

	var res := r.get_node("Objects/ResourceLocations")
	_deposit(res, "DepositA", Vector2(294, 272), 3)
	_deposit(res, "DepositB", Vector2(700, 208), 2)
	_note(r.get_node("Objects/Interactables"), "MinerNote", Vector2(190, 272), "Записка рудокопа", "miner_note")
	_enemy(r.get_node("Objects"), "hollow_wanderer", "CaveWanderer", Vector2(520, 272), -1.0)
	# этап 04: каменный голем сторожит верхнюю жилу и выход к лаборатории
	_enemy(r.get_node("Objects"), "cave_golem", "CaveGolem", Vector2(640, 208), -1.0, {"mephirite": 1})
	_mineral(deco, "CrystalD", Vector2(470, 272), false)
	_mineral(deco, "CrystalE", Vector2(810, 208), false)
	_sprite(props, "ChainB", ENV + "architecture/castle_chain.png", Vector2(620, 112))
	_sprite(props, "StoneA", ENV + "props/cemetery_stone_a.png", Vector2(60, 272), false, Color(0.6, 0.7, 0.75))
	# этап 06: Мира разложила бумаги и образцы на сухом выступе над лужей
	_sprite(props, "MiraPapers", S6 + "letter.png", Vector2(230, 240))
	_sprite(props, "MiraSample", S6 + "mephirite_sample.png", Vector2(270, 240))
	_npc(r.get_node("Objects/Interactables"), "mira", "Мира", Vector2(252, 240), -1.0, "study")
	_ambient(r, ["drip", "drip", "distant_rumble"], 3.0, 8.0, -12.0)

	var lighting := r.get_node("Lighting")
	_light(lighting, "PoolGlow", Vector2(390, 290), AETHER, 0.6, 1.4)
	_light(lighting, "LedgeGlow", Vector2(700, 190), AETHER, 0.7, 1.6)
	_light(lighting, "Torch", Vector2(120, 220), WARM, 0.8, 0.9, true)
	_fog(r.get_node("AtmosphericEffects"), "Mist", Rect2(-40, 240, W * T + 80, 64), 0.22, Color(0.45, 0.75, 0.75))
	_particles(r.get_node("AtmosphericEffects"), "Drips", "drips", Rect2(40, 48, W * T - 80, 4))
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(200, 200, W * T - 200, 80))

	_trigger(r.get_node("Objects"), "SeeOre", Rect2(200, 220, 48, 52), [
		"Камень светится сам по себе. Под пальцами — лёгкое покалывание, как перед грозой.",
	], "")
	_exit(r, "ToFight", Rect2(-20, 208, 24, 64), R03, "from_cavern")
	_exit(r, "ToAlchemy", Rect2(W * T - 4, 144, 24, 64), R06, "from_cavern")
	_entrance(r, "from_fight", Vector2(48, 272), 1.0, true)
	_entrance(r, "from_alchemy", Vector2(W * T - 40, 208), -1.0)
	return r


# ================================================================ R06 ДРЕВНЯЯ БИБЛИОТЕКА

func _r06() -> Node:
	var W := 44
	var H := 16
	var r := _room("room_06_library", "Древняя библиотека", Vector2i(W, H), Color(0.48, 0.44, 0.50))
	_set_room(r, "alchemy", "cave", "from_cavern")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 13, W - 1, H - 1)        # пол: y = 208
	_fill(g, 0, 2, 1, 8)
	_fill(g, W - 2, 2, W - 1, 8)         # справа проём (ряды 9–12) за огненной решёткой
	_fill(g, 14, 10, 17, 10, "=")
	_fill(g, 20, 7, 27, 7)               # галерея читальни: y = 112
	_fill(g, 30, 9, 33, 9, "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_paint_back(r, Rect2i(2, 2, W - 4, 11))

	var props := r.get_node("BackgroundProps")
	_sprite(props, "Niche", ENV + "backgrounds/church_niche.png", Vector2(72, 208))
	_sprite(props, "Window", ENV + "backgrounds/church_window.png", Vector2(260, 112))
	_sprite(props, "SkullColumn", ENV + "backgrounds/church_skull_column.png", Vector2(600, 208), false, Color(0.85, 0.85, 0.9))
	for i in 4:
		_sprite(props, "Shelf%d" % i, ENV + "props/town_crates.png", Vector2(140 + i * 110, 208), i % 2 == 0, Color(0.6, 0.5, 0.45))
	_sprite(props, "CandleL", ENV + "architecture/church_window_candle.png", Vector2(180, 150))
	_sprite(props, "CandleR", ENV + "architecture/church_window_candle.png", Vector2(500, 150))

	var it := r.get_node("Objects/Interactables")
	_note(it, "LabNote", Vector2(112, 208), "Лабораторный журнал", "lab_note")
	_note(it, "LibraryNote", Vector2(200, 208), "Каталог библиотеки", "library_note")
	_chest(it, "GrimoireLectern", Vector2(380, 112), {"novice_grimoire": 1}, "Пюпитр с гримуаром", [
		"Книга пустая… нет. Чернила проступают, стоит взять её в руки.",
		"Учитель говорил: магию нельзя получить. Её нужно понять.",
	])
	_note(it, "IgnisPage", Vector2(340, 112), "Обгоревшая страница", "", "page_ignis")
	var gate := _gate(r.get_node("Objects"), "FireGate", Vector2(W * T - 48, 208))
	_mechanism(it, "BrazierA", Vector2(560, 208), "fire", "library", [gate], "Сталь чашу не разожжёт. Нужен огонь.")
	_mechanism(it, "BrazierB", Vector2(504, 144), "fire", "library", [gate], "Сталь чашу не разожжёт. Нужен огонь.")
	_gold(it, "ShelfCoins", Vector2(248, 160), 8)
	# этап 06: Теофил и книги библиотеки
	_sprite(props, "BookshelfA", S6 + "bookshelf.png", Vector2(170, 208), false, Color(0.85, 0.82, 0.8))
	_sprite(props, "BookshelfB", S6 + "bookshelf.png", Vector2(470, 208), false, Color(0.85, 0.82, 0.8))
	_sprite(props, "Candles", S6 + "candles.png", Vector2(372, 208))
	_npc(it, "theophil", "Теофил", Vector2(318, 208), -1.0, "pages")
	_lore_book(it, "BookForgottenWorld", Vector2(350, 208), "b1_forgotten_world", "lectern")
	_lore_book(it, "BookCrownPlague", Vector2(400, 208), "b2_crown_and_plague", "book_stack")
	_lore_book(it, "BookEmireim", Vector2(440, 208), "b4_emireim_expedition", "book_stack")
	_lore_book(it, "BookMirrors", Vector2(152, 208), "b7_mirrors_and_symbols", "book_stack")
	_lore_book(it, "BookEightieth", Vector2(424, 112), "b8_eightieth_year", "book_stack")
	_ambient(r, ["wood_creak", "ui_page"], 9.0, 18.0, -20.0)
	_critter(r, "Moth", "moth", Vector2(180, 110))

	var lighting := r.get_node("Lighting")
	_light(lighting, "CandleLeft", Vector2(180, 118), CANDLE, 1.0, 0.8, true)
	_light(lighting, "CandleRight", Vector2(500, 118), CANDLE, 0.9, 0.8, true)
	_light(lighting, "WindowCold", Vector2(260, 60), MOON, 0.5, 1.3)
	_light(lighting, "Lectern", Vector2(380, 90), Color(1.0, 0.8, 0.5), 0.6, 0.6)
	_fog(r.get_node("AtmosphericEffects"), "Haze", Rect2(0, 150, W * T, 60), 0.12, Color(0.7, 0.62, 0.55))
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(40, 100, W * T - 80, 90))

	_trigger(r.get_node("Objects"), "Shelves", Rect2(60, 144, 40, 64), [
		"Книги. Сотни книг — и все истлели. Кроме одной, там, наверху.",
	])
	_trigger(r.get_node("Objects"), "GateHint", Rect2(600, 144, 32, 64), [
		"Решётка держится на двух холодных чашах. Если их разжечь…",
	], "")
	_exit(r, "ToCavern", Rect2(-20, 144, 24, 64), R05, "from_alchemy")
	_exit(r, "ToHall", Rect2(W * T - 4, 144, 24, 64), R07, "from_alchemy")
	_entrance(r, "from_cavern", Vector2(56, 208), 1.0, true)
	_entrance(r, "from_hall", Vector2(W * T - 24, 208), -1.0)
	return r




# ================================================================ R07 ЗАЛ ЭХА

func _r07() -> Node:
	var W := 48
	var H := 16
	var r := _room("room_07_hall_of_echoes", "Зал эха", Vector2i(W, H), Color(0.50, 0.52, 0.62))
	_set_room(r, "dungeon", "cave")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 13, W - 1, H - 1)      # пол: y = 208
	_fill(g, 0, 2, 1, 8)
	_fill(g, 46, 2, W - 1, 8)
	_fill(g, 35, 10, 40, 12)           # каменный помост: y = 160
	_fill(g, 31, 11, 33, 11, "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_paint_back(r, Rect2i(2, 2, 44, 11))
	_castle_parallax(r)

	var props := r.get_node("BackgroundProps")
	_sprite(props, "Gargoyle", ENV + "backgrounds/castle_gargoyle.png", Vector2(110, 208), false, STONE_TINT)
	_sprite(props, "Arch", ENV + "backgrounds/castle_arch.png", Vector2(330, 208), false, STONE_TINT)
	_sprite(props, "Statue", ENV + "backgrounds/castle_statue.png", Vector2(470, 208), false, Color(1.1, 1.1, 1.15))
	_sprite(props, "Lamp", ENV + "backgrounds/castle_lamp_wall.png", Vector2(690, 208), false, STONE_TINT)

	var enc := Node2D.new()
	enc.set_script(load("res://scripts/levels/encounter.gd"))
	_add(r.get_node("Objects"), enc, "EchoEncounter")
	var en := _node2d(enc, "Enemies")
	_enemy(en, "hollow_wanderer", "Wanderer", Vector2(470, 208), -1.0, {"mephirite": 1})
	_enemy(en, "aether_husk", "Husk", Vector2(608, 160), -1.0, {"mephirite": 1})
	var tr := Area2D.new()
	tr.position = Vector2(380, 176)
	_add(enc, tr, "Trigger")
	_rect_shape(tr, Vector2(24, 64), Vector2.ZERO)
	var gate := _gate(r.get_node("Objects"), "ExitGate", Vector2(728, 208))
	var gp: Array[NodePath] = [enc.get_path_to(gate)]
	enc.set(&"gates", gp)
	enc.set(&"clear_lines", PackedStringArray([
		"Огонь слушается. Немного — но слушается.",
	]))


	var lighting := r.get_node("Lighting")
	_light(lighting, "LampA", Vector2(690, 140), WARM, 0.9, 1.0, true)
	_light(lighting, "Shaft", Vector2(330, 60), MOON, 0.4, 2.0)
	_light(lighting, "Dais", Vector2(608, 140), AETHER, 0.5, 1.0)
	_fog(r.get_node("AtmosphericEffects"), "Dust", Rect2(-40, 160, W * T + 80, 56), 0.14, Color(0.55, 0.58, 0.66))
	_particles(r.get_node("AtmosphericEffects"), "Dust", "dust", Rect2(0, 30, W * T, 160))
	var fg := r.get_node("Foreground") as Parallax2D
	_foreground(fg, "Column", ENV + "foregrounds/church_column.png", Vector2(420, 290), Color(0.22, 0.22, 0.28))

	_exit(r, "ToLibrary", Rect2(-20, 144, 24, 64), R06, "from_hall")
	_exit(r, "ToBarracks", Rect2(W * T - 4, 144, 24, 64), R12, "from_hall")
	_entrance(r, "from_alchemy", Vector2(48, 208), 1.0, true)
	_entrance(r, "from_barracks", Vector2(W * T - 40, 208), -1.0)
	return r


# ================================================================ R08 СВЯТИЛИЩЕ (часовня перед Хранителем)

func _r08() -> Node:
	var W := 40
	var H := 20
	var r := _room("room_08_sanctuary", "Часовня", Vector2i(W, H), Color(0.52, 0.48, 0.50))
	_set_room(r, "sanctuary", "cave", "checkpoint")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 17, W - 1, H - 1)        # пол: y = 272
	_fill(g, 0, 2, 1, 12)                # слева проём (ряды 13–16) к казарме
	_fill(g, W - 2, 2, W - 1, 3)
	_fill(g, W - 2, 8, W - 1, 12)        # справа: зал отражений (ряды 4–7), Хранитель (13–16)
	_fill(g, 28, 8, W - 1, 9)            # верхний уступ: y = 128
	_fill(g, 18, 14, 21, 14, "=")
	_fill(g, 24, 11, 27, 11, "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_paint_back(r, Rect2i(2, 2, W - 4, 15))

	var props := r.get_node("BackgroundProps")
	_sprite(props, "Altar", ENV + "backgrounds/church_altar.png", Vector2(320, 274))
	_sprite(props, "NicheL", ENV + "backgrounds/church_niche.png", Vector2(200, 272))
	_sprite(props, "NicheR", ENV + "backgrounds/church_niche.png", Vector2(440, 272))
	_sprite(props, "Balustrade", ENV + "props/church_balustrade.png", Vector2(520, 128))
	_sprite(props, "Window", ENV + "architecture/church_arch_window.png", Vector2(320, 150))

	var it := r.get_node("Objects/Interactables")
	_checkpoint(it, "Sanctuary", Vector2(320, 272))
	_note(it, "ChapelNote", Vector2(420, 272), "Строки на стене часовни", "chapel_note")
	_shortcut(it, "BarracksDoor", Vector2(72, 272), 1.0)
	_sprite(props, "PrayerCandles", S6 + "candles.png", Vector2(248, 272))
	_lore_book(it, "Prayer", Vector2(228, 272), "n4_prayer", "letter")
	_ambient(r, ["distant_rumble"], 14.0, 26.0, -20.0)
	var lighting := r.get_node("Lighting")
	_light(lighting, "Warm", Vector2(320, 200), CANDLE, 0.8, 1.6, true)
	_light(lighting, "Window", Vector2(320, 90), MOON, 0.45, 1.4)
	_fog(r.get_node("AtmosphericEffects"), "Haze", Rect2(0, 220, W * T, 60), 0.1, Color(0.8, 0.65, 0.5))
	_particles(r.get_node("AtmosphericEffects"), "Embers", "embers", Rect2(280, 230, 80, 20))
	_trigger(r.get_node("Objects"), "Calm", Rect2(470, 64, 40, 64), [
		"Здесь тише. Даже эфир будто дышит ровнее.",
		"За той дверью внизу что-то большое. Я слышу, как оно ворочается во сне.",
	], "")

	_entrance(r, "checkpoint", Vector2(350, 272), 1.0)
	_exit(r, "ToBarracks", Rect2(-20, 208, 24, 64), R12, "from_sanctuary")
	_exit(r, "ToMirror", Rect2(W * T - 4, 64, 24, 64), R15, "from_sanctuary")
	_exit(r, "ToBoss", Rect2(W * T - 4, 208, 24, 64), R09, "from_sanctuary")
	_entrance(r, "from_barracks", Vector2(32, 272), 1.0)
	_entrance(r, "from_mirror", Vector2(W * T - 48, 128), -1.0, true)
	_entrance(r, "from_boss", Vector2(W * T - 40, 272), -1.0)
	return r




# ================================================================ R09 АРЕНА ХРАНИТЕЛЯ

func _r09() -> Node:
	var W := 42
	var H := 18
	var r := _room("room_09_boss", "Порог Хранителя", Vector2i(W, H), Color(0.46, 0.48, 0.58))
	_set_room(r, "", "cave")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 2)
	_fill(g, 0, 15, W - 1, H - 1)        # пол: y = 240
	_fill(g, 0, 3, 0, 10)
	_fill(g, W - 1, 3, W - 1, 10)
	_fill(g, 5, 12, 8, 12, "=")          # боковые настилы — уйти от столба пламени
	_fill(g, 33, 12, 36, 12, "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_paint_back(r, Rect2i(1, 3, W - 2, 12))
	_castle_parallax(r)

	var props := r.get_node("BackgroundProps")
	_sprite(props, "SkullColumnL", ENV + "backgrounds/church_skull_column.png", Vector2(100, 240), false, Color(0.8, 0.8, 0.88))
	_sprite(props, "SkullColumnR", ENV + "backgrounds/church_skull_column.png", Vector2(572, 240), false, Color(0.8, 0.8, 0.88))
	_sprite(props, "Gargoyle", ENV + "backgrounds/church_gargoyle.png", Vector2(336, 240), false, Color(0.75, 0.75, 0.85))
	_sprite(props, "PillarL", ENV + "backgrounds/castle_pillar_a.png", Vector2(220, 240), false, STONE_TINT)
	_sprite(props, "PillarR", ENV + "backgrounds/castle_pillar_b.png", Vector2(452, 240), false, STONE_TINT)

	var arena := Node2D.new()
	arena.set_script(load("res://scripts/levels/boss_arena.gd"))
	_add(r.get_node("Objects"), arena, "BossArena")
	var boss := _inst(arena, "res://scenes/bosses/custos.tscn", "Custos", Vector2(470, 240))
	var eg := _gate(r.get_node("Objects"), "EntranceGate", Vector2(20, 240))
	eg.set(&"start_open", true)
	var xg := _gate(r.get_node("Objects"), "ExitGate", Vector2(W * T - 20, 240))
	arena.set(&"boss_path", arena.get_path_to(boss))
	arena.set(&"entrance_gate", arena.get_path_to(eg))
	arena.set(&"exit_gate", arena.get_path_to(xg))
	arena.set(&"lighting_path", arena.get_path_to(r.get_node("Lighting")))
	arena.set(&"floor_y", 240.0)
	arena.set(&"arena_rect", Rect2(16, 48, W * T - 32, 192))
	arena.set(&"victory_lines", PackedStringArray([
		"Тишина. Только пыль оседает в свете.",
		"Он не нападал — он сторожил. Что можно охранять в таком месте?",
		"Впереди тянет свежим воздухом. Лес. Значит, дорога рядом.",
	]))
	var tr := Area2D.new()
	tr.position = Vector2(150, 208)
	_add(arena, tr, "Trigger")
	_rect_shape(tr, Vector2(24, 64), Vector2.ZERO)

	var lighting := r.get_node("Lighting")
	_light(lighting, "Shaft", Vector2(336, 40), MOON, 0.5, 2.8)
	_light(lighting, "TorchL", Vector2(100, 130), WARM, 0.8, 1.0, true)
	_light(lighting, "TorchR", Vector2(572, 130), WARM, 0.8, 1.0, true)
	_light(lighting, "TorchC", Vector2(336, 110), WARM, 0.6, 1.2, true)
	_fog(r.get_node("AtmosphericEffects"), "Dust", Rect2(-40, 196, W * T + 80, 50), 0.16, Color(0.55, 0.6, 0.66))
	_particles(r.get_node("AtmosphericEffects"), "Dust", "dust", Rect2(0, 20, W * T, 200))
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(80, 160, W * T - 160, 40))

	_exit(r, "ToSanctuary", Rect2(-20, 176, 24, 64), R08, "from_boss")
	_exit(r, "ToForest", Rect2(W * T - 4, 176, 24, 64), R10, "from_boss")
	_entrance(r, "from_sanctuary", Vector2(48, 240), 1.0, true)
	_entrance(r, "from_forest", Vector2(W * T - 48, 240), -1.0)
	return r


# ================================================================ R10 НОЧНОЙ ЛЕС

func _forest_layers(r: Node, light_tint := Color.WHITE) -> void:
	var bg := r.get_node("ParallaxBackground")
	var far := bg.get_node("FarLayer") as Parallax2D
	far.repeat_size = Vector2(272, 0)
	_strip(far, "ForestBack", ENV + "backgrounds/forest_back.png", Vector2(0, 0), 272 * 6)
	_strip(far, "ForestLights", ENV + "backgrounds/forest_lights.png", Vector2(0, 0), 272 * 6, light_tint)
	var mid := bg.get_node("MidLayer") as Parallax2D
	mid.repeat_size = Vector2(272, 0)
	_strip(mid, "ForestMid", ENV + "backgrounds/forest_mid.png", Vector2(0, 16), 272 * 6)
	var near := bg.get_node("NearLayer") as Parallax2D
	near.repeat_size = Vector2(272, 0)
	_strip(near, "ForestFront", ENV + "backgrounds/forest_front.png", Vector2(0, 40), 272 * 6)


func _r10() -> Node:
	var W := 56
	var H := 16
	var r := _room("room_10_forest", "Ночной лес", Vector2i(W, H), Color(0.46, 0.52, 0.62))
	_set_room(r, "forest", "wind")
	var g := _grid(W, H)
	_fill(g, 0, 13, W - 1, 15)
	_fill(g, 0, 4, 1, 9)
	_fill(g, 18, 12, 23, 12)
	_fill(g, 34, 11, 38, 12)
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_SHORE)
	_forest_layers(r)

	var props := r.get_node("BackgroundProps")
	_sprite(props, "TreeA", ENV + "props/cemetery_tree_big.png", Vector2(150, 210))
	_sprite(props, "Bush", ENV + "props/cemetery_bush.png", Vector2(330, 194))
	_sprite(props, "TreeB", ENV + "props/cemetery_tree_a.png", Vector2(470, 212))
	_sprite(props, "Stone", ENV + "props/cemetery_stone_b.png", Vector2(580, 178))
	_sprite(props, "TreeC", ENV + "props/cemetery_tree_b.png", Vector2(720, 212), true)
	_sprite(props, "Sign", ENV + "props/town_sign.png", Vector2(840, 210))
	_sprite(props, "Grass", ENV + "props/cemetery_grass.png", Vector2(260, 210))

	var lighting := r.get_node("Lighting")
	_light(lighting, "Moon", Vector2(400, 20), MOON, 0.6, 3.0)
	_light(lighting, "Fireflies", Vector2(600, 150), Color(0.7, 1.0, 0.7), 0.35, 1.2)
	var fx := r.get_node("AtmosphericEffects")
	_fog(fx, "Mist", Rect2(-40, 160, W * T + 80, 60), 0.24)
	_particles(fx, "Fireflies", "fireflies", Rect2(0, 110, W * T, 90))
	_particles(fx, "Leaves", "leaves", Rect2(0, -10, W * T, 10))
	var fg := r.get_node("Foreground") as Parallax2D
	_foreground(fg, "TreeFg", ENV + "props/cemetery_tree_b.png", Vector2(300, 280), Color(0.12, 0.14, 0.18))
	_foreground(fg, "TreeFg2", ENV + "props/cemetery_tree_a.png", Vector2(780, 280), Color(0.12, 0.14, 0.18), true)

	# этап 04: двое заблудших у дороги — последний бой перед деревней
	_enemy(r.get_node("Objects"), "hollow_wanderer", "ForestWandererA", Vector2(520, 208), -1.0, {"mephirite": 1})
	_enemy(r.get_node("Objects"), "hollow_wanderer", "ForestWandererB", Vector2(700, 208), -1.0)
	_sprite(props, "StoneB", ENV + "props/cemetery_stone_a.png", Vector2(400, 210))
	_sprite(props, "Statue", ENV + "props/cemetery_hooded_statue.png", Vector2(640, 210), false, Color(0.8, 0.85, 0.95))
	_sprite(props, "Grass2", ENV + "props/cemetery_grass.png", Vector2(560, 210))
	_sprite(props, "Grass3", ENV + "props/cemetery_grass.png", Vector2(780, 210))
	_trigger(r.get_node("Objects"), "Air", Rect2(60, 140, 40, 70), [
		"Воздух. Настоящий, ночной, с запахом хвои.",
		"Дорога должна выйти к деревне. Брат с сестрой, наверное, уже с ума сходят.",
	])
	_exit(r, "ToBoss", Rect2(-20, 144, 24, 64), R09, "from_forest")
	_exit(r, "ToOutskirts", Rect2(W * T - 4, 112, 24, 96), R11, "from_forest")
	_entrance(r, "from_boss", Vector2(48, 208), 1.0, true)
	_entrance(r, "from_outskirts", Vector2(W * T - 40, 208), -1.0)
	return r


# ================================================================ R11 ОКРАИНА ДЕРЕВНИ

func _r11() -> Node:
	var W := 48
	var H := 16
	var r := _room("room_11_outskirts", "Окраина деревни", Vector2i(W, H), Color(0.50, 0.54, 0.66))
	_set_room(r, "forest", "wind")
	var g := _grid(W, H)
	_fill(g, 0, 13, W - 1, 15)
	_fill(g, W - 2, 4, W - 1, 12)
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_SHORE)

	var bg := r.get_node("ParallaxBackground")
	var far := bg.get_node("FarLayer") as Parallax2D
	far.repeat_size = Vector2(384, 0)
	_strip(far, "Sky", ENV + "backgrounds/moon_sky.png", Vector2(0, -4), 384 * 4)
	var mid := bg.get_node("MidLayer") as Parallax2D
	mid.repeat_size = Vector2(320, 0)
	_strip(mid, "FarBuildings", ENV + "backgrounds/night_far_buildings.png", Vector2(0, 110), 320 * 4, Color(0.8, 0.82, 0.9))
	var near := bg.get_node("NearLayer") as Parallax2D
	near.repeat_size = Vector2(512, 0)
	_strip(near, "Town", ENV + "backgrounds/night_town.png", Vector2(0, 112), 512 * 3)

	var props := r.get_node("BackgroundProps")
	_sprite(props, "Tree", ENV + "props/cemetery_tree_a.png", Vector2(80, 212))
	_sprite(props, "Well", ENV + "props/town_well.png", Vector2(420, 210))
	_sprite(props, "Cart", ENV + "props/town_cart.png", Vector2(300, 212), false, Color(0.85, 0.85, 0.9))
	_sprite(props, "Barrel", ENV + "props/town_barrel.png", Vector2(500, 210))
	_sprite(props, "Crates", ENV + "props/town_crates.png", Vector2(560, 210))
	_sprite(props, "Sign", ENV + "props/town_sign.png", Vector2(200, 210))
	var it := r.get_node("Objects/Interactables")
	_lantern(it, "LampA", Vector2(360, 208))
	_lantern(it, "LampB", Vector2(640, 208))

	var lighting := r.get_node("Lighting")
	_light(lighting, "Moon", Vector2(300, 30), MOON, 0.55, 3.0)
	_light(lighting, "Windows", Vector2(560, 150), WARM, 0.5, 2.0)
	_fog(r.get_node("AtmosphericEffects"), "Mist", Rect2(-40, 170, W * T + 80, 50), 0.2)
	_particles(r.get_node("AtmosphericEffects"), "Fireflies", "fireflies", Rect2(0, 120, W * T, 80))

	var end := Area2D.new()
	end.set_script(load("res://scripts/levels/level_end.gd"))
	end.position = Vector2(680, 176)
	_add(r.get_node("Objects"), end, "LevelEnd")
	end.set(&"lines", PackedStringArray([
		"Огни. Деревня совсем рядом.",
		"Нож, светящиеся камни, ключ с кольцами… и формулы, которые я теперь понимаю.",
		"Кто-то знал об этом месте гораздо больше меня. И, кажется, хотел, чтобы его нашли.",
		"Сначала — домой. Вопросы подождут до утра.",
	]))
	_rect_shape(end, Vector2(24, 64), Vector2.ZERO)

	_exit(r, "ToForest", Rect2(-20, 144, 24, 64), R10, "from_outskirts")
	_entrance(r, "from_forest", Vector2(48, 208), 1.0, true)
	return r


# ================================================================ ЭТАП 05: ОБЪЕКТЫ УРОВНЯ

const P5 := "res://assets/environment/stage05/"


## Треснувшая кладка (тайник): рушится от ударов, запоминается навсегда.
func _cracked_wall(r: Node, name: String, foot: Vector2, h := 64.0) -> StaticBody2D:
	var wall := StaticBody2D.new()
	wall.set_script(load("res://scripts/objects/breakable_wall.gd"))
	wall.collision_layer = WORLD
	wall.position = foot
	_add(r.get_node("Objects"), wall, name)
	var ws := _sprite(wall, "Sprite", ENV + "architecture/castle_wall_block.png", Vector2.ZERO, false, Color(0.95, 0.9, 0.85))
	ws.region_enabled = true
	ws.region_rect = Rect2(0, 19, 32, h)
	ws.offset = Vector2(0, -h * 0.5)
	_rect_shape(wall, Vector2(32, h), Vector2(0, -h * 0.5))
	var wh := Area2D.new()
	wh.set_script(load("res://scripts/combat/hurtbox.gd"))
	wh.collision_layer = ENEMY_HURT
	_add(wall, wh, "Hurtbox")
	_rect_shape(wh, Vector2(40, h), Vector2(0, -h * 0.5))
	var rub := CPUParticles2D.new()
	rub.emitting = false
	rub.one_shot = true
	rub.amount = 30
	rub.lifetime = 0.9
	rub.explosiveness = 0.9
	rub.position = Vector2(0, -h * 0.5)
	rub.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rub.emission_rect_extents = Vector2(14, h * 0.45)
	rub.spread = 60.0
	rub.initial_velocity_min = 40.0
	rub.initial_velocity_max = 110.0
	rub.gravity = Vector2(0, 400)
	rub.scale_amount_min = 1.5
	rub.scale_amount_max = 3.0
	rub.color = Color(0.55, 0.52, 0.5)
	_add(wall, rub, "Rubble")
	var crack := _light(wall, "Leak", Vector2(0, -h * 0.5), AETHER, 0.35, 0.5)
	crack.set_script(load("res://scripts/levels/mineral_glow.gd"))
	wall.set(&"sprite", ws)
	wall.set(&"hint_light", crack)
	return wall


## Механизм для магии: огненная чаша (fire) или кристалл резонанса (orb).
func _mechanism(parent: Node, name: String, foot: Vector2, element: String, group: String, targets: Array, hint := "") -> Area2D:
	var fire := element == "fire"
	var m := Area2D.new()
	m.set_script(load("res://scripts/objects/spell_mechanism.gd"))
	m.position = foot
	_add(parent, m, name)
	m.set(&"element", StringName(element))
	m.set(&"group_id", group)
	m.set(&"hint_text", hint)
	var s := _sprite(m, "Sprite", P5 + ("brazier.png" if fire else "resonance_crystal.png"), Vector2.ZERO)
	s.modulate = Color(0.85, 0.85, 0.9)
	_rect_shape(m, Vector2(20, 22) if fire else Vector2(14, 26), Vector2(0, -16))
	var col := Color(1.0, 0.55, 0.2) if fire else Color(0.62, 0.5, 1.0)
	_light(m, "Light", Vector2(0, -20), col, 0.12, 0.6)
	var f := CPUParticles2D.new()
	f.position = Vector2(0, -22) if fire else Vector2(0, -16)
	f.emitting = false
	f.amount = 26 if fire else 14
	f.lifetime = 0.7 if fire else 1.2
	f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	f.emission_rect_extents = Vector2(8, 1) if fire else Vector2(5, 10)
	f.direction = Vector2(0, -1)
	f.spread = 15.0
	f.gravity = Vector2(0, -60) if fire else Vector2(0, -8)
	f.initial_velocity_min = 8.0
	f.initial_velocity_max = 26.0 if fire else 8.0
	f.scale_amount_min = 1.0
	f.scale_amount_max = 3.0 if fire else 1.6
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.9, 0.5, 1.0) if fire else Color(0.9, 0.85, 1.0, 0.9))
	g.set_color(1, Color(0.8, 0.15, 0.05, 0.0) if fire else Color(0.4, 0.3, 1.0, 0.0))
	f.color_ramp = g
	_add(m, f, "Flame")
	var paths: Array[NodePath] = []
	for t in targets:
		paths.append(m.get_path_to(t))
	m.set(&"targets", paths)
	return m


## Дверь-сокращение (open_side: 1 — открывается, стоя справа) или запертая на ключ.
func _shortcut(parent: Node, name: String, foot: Vector2, open_side: float, key := "") -> Area2D:
	var d := _interactable(parent, name, "res://scripts/objects/shortcut_door.gd", foot, P5 + "iron_door.png")
	d.set(&"open_side", open_side)
	d.set(&"key_item", StringName(key))
	d.set(&"display_name", "Окованная дверь" if key != "" else "Тяжёлая дверь")
	var cs := d.get_node("CollisionShape2D") as CollisionShape2D
	cs.shape = cs.shape.duplicate()
	(cs.shape as RectangleShape2D).size = Vector2(56, 64)  # подойти можно с обеих сторон
	var body := StaticBody2D.new()
	body.collision_layer = WORLD
	_add(d, body, "Body")
	_rect_shape(body, Vector2(16, 64), Vector2(0, -32))
	return d


func _wave_enemy(en: Node, kind: String, name: String, foot: Vector2, wave: int, face := -1.0) -> Node:
	var e := _enemy(en, kind, name, foot, face)
	e.set_meta(&"wave", wave)
	return e


func _gold(parent: Node, name: String, foot: Vector2, amount: int) -> Node:
	var p := _inst(parent, OBJ + "pickup.tscn", name, foot)
	p.set(&"item_id", &"gold")
	p.set(&"amount", amount)
	return p


func _encounter(r: Node, name: String, trigger: Rect2) -> Node2D:
	var enc := Node2D.new()
	enc.set_script(load("res://scripts/levels/encounter.gd"))
	_add(r.get_node("Objects"), enc, name)
	_node2d(enc, "Enemies")
	var tr := Area2D.new()
	tr.position = trigger.get_center()
	_add(enc, tr, "Trigger")
	_rect_shape(tr, trigger.size, Vector2.ZERO)
	return enc


func _enc_gates(enc: Node, gates: Array) -> void:
	var gp: Array[NodePath] = []
	for g in gates:
		gp.append(enc.get_path_to(g))
	enc.set(&"gates", gp)


# ================================================================ R12 ЗАБРОШЕННАЯ КАЗАРМА

func _r12() -> Node:
	var W := 60
	var H := 22
	var r := _room("room_12_barracks", "Заброшенная казарма", Vector2i(W, H), Color(0.50, 0.50, 0.58))
	_set_room(r, "dungeon", "cave")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 19, W - 1, H - 1)        # пол: y = 304
	_fill(g, 0, 2, 1, 3)
	_fill(g, 0, 8, 1, 14)                # слева: проём к святилищу (ряды 4–7) и к залу эха (15–18)
	_fill(g, 2, 8, 9, 9)                 # левый уступ: y = 128
	_fill(g, 24, 10, W - 1, 11)          # антресоль: y = 160
	_fill(g, W - 2, 2, W - 1, 5)         # справа: проём к пропасти (ряды 6–9)
	_fill(g, W - 2, 12, W - 1, 14)       # справа внизу: оружейная (ряды 15–18)
	_fill(g, 16, 16, 19, 16, "=")
	_fill(g, 20, 13, 23, 13, "=")
	_fill(g, 12, 11, 15, 11, "=")        # к левому уступу
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_paint_back(r, Rect2i(2, 2, W - 4, 17))
	_castle_parallax(r)

	var props := r.get_node("BackgroundProps")
	for i in 4:
		_sprite(props, "Bunk%d" % i, ENV + "props/town_crates.png", Vector2(120 + i * 150, 304), i % 2 == 1, Color(0.7, 0.68, 0.72))
	_sprite(props, "Barrel", ENV + "props/town_barrel.png", Vector2(500, 160), false, Color(0.75, 0.72, 0.75))
	# этап 06: дорожный указатель в казарме убран — не к месту в помещении
	_sprite(props, "LampA", ENV + "backgrounds/castle_lamp_wall.png", Vector2(300, 304), false, STONE_TINT)
	_sprite(props, "LampB", ENV + "backgrounds/castle_lamp_wall.png", Vector2(700, 160), false, STONE_TINT)
	_sprite(props, "Window", ENV + "backgrounds/castle_window.png", Vector2(560, 160), false, Color(1.2, 1.2, 1.25))
	for i in 3:
		_sprite(props, "Chain%d" % i, ENV + "architecture/castle_chain.png", Vector2(420 + i * 160, 40))

	var it := r.get_node("Objects/Interactables")
	_chest(it, "WarriorChest", Vector2(640, 160), {"warrior_set": 1, "gold": 15}, "Сундук сотника", [
		"Кольчуга и наручи. Тяжёлые, но держат удар.",
	])
	_chest(it, "WatchChest", Vector2(920, 160), {"armory_key": 1, "bandage": 1}, "Сундук старшего дозора", [
		"Ключ с биркой «арсенал». Значит, оружейная — где-то рядом, внизу.",
	])
	_note(it, "BarracksNote", Vector2(200, 304), "Приказ по казарме", "barracks_note")
	_gold(it, "Purse", Vector2(80, 128), 12)
	_shortcut(it, "ArmoryDoor", Vector2(W * T - 56, 304), -1.0, "armory_key")
	# этап 06: Северин торгует на уступе у прохода к часовне; книги и записки дозора
	_sprite(props, "SackA", S6 + "sack.png", Vector2(146, 128))
	_sprite(props, "SackB", S6 + "sack.png", Vector2(40, 128), true)
	_npc(it, "severin", "Северин", Vector2(124, 128), -1.0, "goods")
	_hang(props, "BannerA", "banner", Vector2(240, 32), 0.03)
	_hang(props, "BannerB", "banner", Vector2(860, 32), 0.03)
	_sprite(props, "LetterTable", S6 + "table_notes.png", Vector2(290, 304), false, Color(0.9, 0.88, 0.85))
	_lore_book(it, "WatchCharter", Vector2(120, 304), "b3_watch_charter", "book_stack")
	_lore_book(it, "UnfinishedList", Vector2(250, 304), "n1_unfinished_list", "letter")
	_lore_book(it, "UnansweredLetter", Vector2(292, 294), "n2_unanswered_letter", "letter")
	_sprite(props, "LoftCandles", S6 + "candles.png", Vector2(456, 160))
	_lore_book(it, "PriceOfADay", Vector2(440, 160), "b6_price_of_a_day", "book_stack")
	_ambient(r, ["wood_creak", "chain_clink", "distant_rumble"], 6.0, 14.0, -16.0)
	_critter(r, "Rat", "rat", Vector2(480, 304), -100.0, 120.0)

	var o := r.get_node("Objects")
	_enemy(o, "hollow_wanderer", "BunkWanderer", Vector2(380, 304), -1.0)
	_enemy(o, "hollow_wanderer", "BunkWanderer2", Vector2(620, 304), -1.0)
	_enemy(o, "aether_husk", "LoftHusk", Vector2(820, 160), -1.0)
	_enemy(o, "cave_golem", "WatchGolem", Vector2(760, 160), -1.0, {"mephirite": 1})

	var lighting := r.get_node("Lighting")
	_light(lighting, "LampA", Vector2(300, 236), WARM, 0.9, 1.0, true)
	_light(lighting, "LampB", Vector2(700, 92), WARM, 0.9, 1.0, true)
	_light(lighting, "Window", Vector2(560, 90), MOON, 0.45, 1.6)
	_fog(r.get_node("AtmosphericEffects"), "Dust", Rect2(-40, 250, W * T + 80, 60), 0.14, Color(0.55, 0.58, 0.66))
	_particles(r.get_node("AtmosphericEffects"), "Dust", "dust", Rect2(0, 40, W * T, 260))

	_trigger(o, "Enter", Rect2(40, 240, 48, 64), [
		"Койки, щиты на стенах, остывший очаг. Здесь жили дозорные — и, похоже, никто не ушёл.",
	])
	_exit(r, "ToHall", Rect2(-20, 240, 24, 64), R07, "from_barracks")
	_exit(r, "ToSanctuary", Rect2(-20, 64, 24, 64), R08, "from_barracks")
	_exit(r, "ToChasm", Rect2(W * T - 4, 96, 24, 64), R14, "from_barracks")
	_exit(r, "ToArmory", Rect2(W * T - 4, 240, 24, 64), R13, "from_barracks")
	_entrance(r, "from_hall", Vector2(48, 304), 1.0, true)
	_entrance(r, "from_sanctuary", Vector2(56, 128), 1.0)
	_entrance(r, "from_chasm", Vector2(W * T - 48, 160), -1.0)
	_entrance(r, "from_armory", Vector2(W * T - 40, 304), -1.0)
	return r


# ================================================================ R13 РАЗРУШЕННАЯ ОРУЖЕЙНАЯ

func _r13() -> Node:
	var W := 40
	var H := 16
	var r := _room("room_13_armory", "Разрушенная оружейная", Vector2i(W, H), Color(0.48, 0.46, 0.52))
	_set_room(r, "dungeon", "cave")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 13, W - 1, H - 1)        # пол: y = 208
	_fill(g, 0, 2, 1, 12)
	_fill(g, 6, 2, W - 1, 4)             # низкий свод
	_fill(g, W - 2, 5, W - 1, 8)         # справа проём к казарме (ряды 9–12)
	_fill(g, 30, 9, 33, 9, "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_paint_back(r, Rect2i(2, 5, W - 4, 8))
	_castle_parallax(r)

	var props := r.get_node("BackgroundProps")
	_sprite(props, "Arch", ENV + "backgrounds/castle_arch.png", Vector2(200, 208), false, STONE_TINT)
	_sprite(props, "Crates", ENV + "props/town_crates.png", Vector2(300, 208), false, Color(0.7, 0.7, 0.75))
	_sprite(props, "Crate", ENV + "props/town_crate.png", Vector2(340, 208), false, Color(0.7, 0.7, 0.75))
	_sprite(props, "Statue", ENV + "backgrounds/castle_statue.png", Vector2(460, 208), false, Color(1.0, 1.0, 1.05))

	var it := r.get_node("Objects/Interactables")
	_chest(it, "SwordChest", Vector2(420, 208), {"knight_sword": 1}, "Оружейный ларь", [
		"Меч. Старый, но клинок ровный — его кто-то берёг.",
		"R — сменить оружие. В инвентаре (B) можно сравнить его с кинжалом.",
	])
	_gold(it, "Coins", Vector2(504, 144), 18)
	# тайник за треснувшей кладкой: копьё
	_cracked_wall(r, "CrackedWall", Vector2(120, 208))
	_chest(it, "SpearCache", Vector2(56, 208), {"long_spear": 1, "gold": 10}, "Свёрток в нише", [
		"Копьё, завёрнутое в промасленную ткань. Кто-то спрятал его от мародёров.",
	])
	_enemy(r.get_node("Objects"), "cave_golem", "ArmoryGolem", Vector2(360, 208), -1.0, {"mephirite": 1})

	var lighting := r.get_node("Lighting")
	_light(lighting, "Torch", Vector2(460, 140), WARM, 0.8, 1.0, true)
	_light(lighting, "Niche", Vector2(56, 170), AETHER, 0.25, 0.6)
	_fog(r.get_node("AtmosphericEffects"), "Dust", Rect2(-40, 160, W * T + 80, 50), 0.14, Color(0.55, 0.58, 0.66))
	_particles(r.get_node("AtmosphericEffects"), "Dust", "dust", Rect2(0, 80, W * T, 120))
	_exit(r, "ToBarracks", Rect2(W * T - 4, 144, 24, 64), R12, "from_armory")
	_entrance(r, "from_barracks", Vector2(W * T - 48, 208), -1.0, true)
	return r


# ================================================================ R14 ПРОПАСТЬ

func _r14() -> Node:
	var W := 34
	var H := 48
	var r := _room("room_14_chasm", "Пропасть", Vector2i(W, H), Color(0.42, 0.48, 0.58))
	_set_room(r, "cavern", "wind")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 45, W - 1, H - 1)        # дно: y = 720
	_fill(g, 0, 2, 1, 3)                 # слева: тайник (ряды 4–7) за кладкой
	_fill(g, 0, 8, 1, 17)                # проём к казарме (ряды 18–21)
	_fill(g, 0, 22, 1, 40)               # проём к катакомбам (ряды 41–44)
	_fill(g, 2, 8, 6, 9)                 # тайный уступ: y = 128
	_fill(g, 2, 22, 9, 23)               # уступ входа: y = 352
	_fill(g, W - 2, 2, W - 1, 3)
	_fill(g, W - 2, 8, W - 1, 28)        # справа: зал отражений (ряды 4–7), испытание (29–32)
	_fill(g, W - 2, 33, W - 1, 44)
	_fill(g, 24, 8, W - 1, 9)            # верхний правый уступ: y = 128
	_fill(g, 26, 33, W - 1, 34)          # средний правый уступ: y = 528
	for p in [[12, 19], [18, 16], [12, 13], [18, 10], [8, 42], [14, 39], [20, 36], [14, 33], [8, 30], [12, 27], [12, 25]]:
		_fill(g, p[0], p[1], p[0] + 3, p[1], "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CAVE)
	_cave_parallax(r)

	var deco := r.get_node("Objects/Decorations")
	_mineral(deco, "CrystalA", Vector2(60, 352), false)
	_mineral(deco, "CrystalB", Vector2(480, 528), false)
	_mineral(deco, "CrystalC", Vector2(300, 720), false)
	var props := r.get_node("BackgroundProps")
	for i in 4:
		_sprite(props, "Chain%d" % i, ENV + "architecture/castle_chain.png", Vector2(140 + i * 100, 40 + i * 30))
	_sprite(props, "Bridge", ENV + "architecture/castle_bridge.png", Vector2(440, 128), false, Color(0.8, 0.85, 0.9))

	var it := r.get_node("Objects/Interactables")
	_gold(it, "LedgeGold", Vector2(296, 160), 10)
	_gold(it, "DeepGold", Vector2(152, 480), 14)
	_chest(it, "HiddenCache", Vector2(64, 128), {"gold": 20, "mephirite": 1}, "Сумка сорвавшегося путника")
	_cracked_wall(r, "SkyWall", Vector2(24, 128))
	var o := r.get_node("Objects")
	_enemy(o, "aether_husk", "LedgeHusk", Vector2(470, 128), -1.0)
	_enemy(o, "hollow_wanderer", "DeepWanderer", Vector2(380, 720), -1.0)
	_enemy(o, "aether_husk", "MidHusk", Vector2(500, 528), -1.0)

	var lighting := r.get_node("Lighting")
	_light(lighting, "Glow", Vector2(270, 300), AETHER, 0.5, 3.0)
	_light(lighting, "Deep", Vector2(270, 680), AETHER, 0.6, 2.4)
	_light(lighting, "Top", Vector2(440, 60), MOON, 0.5, 2.0)
	_fog(r.get_node("AtmosphericEffects"), "Mist", Rect2(-40, 640, W * T + 80, 90), 0.25, Color(0.45, 0.7, 0.75))
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(0, 100, W * T, 600))
	_trigger(o, "SeeDepth", Rect2(48, 288, 48, 64), [
		"Внизу светится, наверху тянет ветром. Без двойного прыжка тут не обойтись.",
	], "{jump} в воздухе — ещё прыжок, {dodge} — рывок.")

	_exit(r, "ToBarracks", Rect2(-20, 288, 24, 64), R12, "from_chasm")
	_exit(r, "ToSkyVault", Rect2(-20, 64, 24, 64), R18, "from_chasm")
	_exit(r, "ToCatacombs", Rect2(-20, 656, 24, 64), R16, "from_chasm")
	_exit(r, "ToMirror", Rect2(W * T - 4, 64, 24, 64), R15, "from_chasm")
	_exit(r, "ToTrial", Rect2(W * T - 4, 464, 24, 64), R17, "from_chasm")
	_entrance(r, "from_barracks", Vector2(48, 352), 1.0, true)
	_entrance(r, "from_skyvault", Vector2(48, 128), 1.0)
	_entrance(r, "from_catacombs", Vector2(48, 720), 1.0)
	_entrance(r, "from_mirror", Vector2(W * T - 48, 128), -1.0)
	_entrance(r, "from_trial", Vector2(W * T - 48, 528), -1.0)
	return r


# ================================================================ R15 ЗАЛ ОТРАЖЕНИЙ

func _r15() -> Node:
	var W := 48
	var H := 20
	var r := _room("room_15_mirror_hall", "Зал отражений", Vector2i(W, H), Color(0.46, 0.44, 0.60))
	_set_room(r, "alchemy", "cave")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)             # свод: y = 32
	_fill(g, 0, 17, W - 1, H - 1)        # пол: y = 272
	_fill(g, 0, 2, 1, 2)
	_fill(g, 0, 7, 1, 12)                # слева: выход к святилищу (ряды 3–6) и вход из пропасти (13–16)
	_fill(g, 2, 7, 11, 8)                # верхний левый уступ: y = 112
	_fill(g, 38, 11, 38, 16)             # стенка отражений: верх y = 176
	_fill(g, 46, 2, W - 1, 16)
	_fill(g, 18, 14, 21, 14, "=")
	_fill(g, 24, 11, 27, 11, "=")
	_fill(g, 14, 9, 16, 9, "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_paint_back(r, Rect2i(2, 2, 44, 15))
	_castle_parallax(r)

	var props := r.get_node("BackgroundProps")
	_sprite(props, "WindowA", ENV + "architecture/church_arch_window.png", Vector2(300, 140), false, Color(1.1, 1.0, 1.3))
	_sprite(props, "WindowB", ENV + "architecture/church_arch_window.png", Vector2(520, 140), false, Color(1.1, 1.0, 1.3))
	_sprite(props, "Statue", ENV + "backgrounds/castle_statue.png", Vector2(420, 272), false, Color(1.0, 0.95, 1.15))
	_sprite(props, "Pillar", ENV + "backgrounds/castle_pillar_a.png", Vector2(180, 272), false, STONE_TINT)

	var it := r.get_node("Objects/Interactables")
	_note(it, "MirrorNote", Vector2(110, 272), "Заметка о зеркальном алфавите", "mirror_note")
	_note(it, "SevenNote", Vector2(560, 272), "Надпись в зале отражений", "seven_note")
	_note(it, "ResilioPage", Vector2(240, 272), "Страница с отражённым кругом", "", "page_resilio")
	_gold(it, "LedgeGold", Vector2(80, 112), 10)
	var gate := _gate(r.get_node("Objects"), "MirrorGate", Vector2(176, 112))
	_mechanism(it, "Crystal", Vector2(632, 272), "orb", "mirror", [gate], "Огонь разбивается о кристалл. Нужна сфера, что умеет отражаться.")

	var lighting := r.get_node("Lighting")
	_light(lighting, "Crystal", Vector2(632, 240), Color(0.6, 0.5, 1.0), 0.6, 1.0)
	_light(lighting, "WindowA", Vector2(300, 100), MOON, 0.5, 1.4)
	_light(lighting, "WindowB", Vector2(520, 100), MOON, 0.5, 1.4)
	_fog(r.get_node("AtmosphericEffects"), "Haze", Rect2(0, 220, W * T, 60), 0.12, Color(0.6, 0.55, 0.8))
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(500, 120, 220, 140))
	var o := r.get_node("Objects")
	_trigger(o, "SeeCrystal", Rect2(520, 208, 48, 64), [
		"Кристалл за стенкой. Прямо его не достать… но свет отражается от камня.",
	], "")
	_enemy(o, "aether_husk", "HallHusk", Vector2(420, 272), -1.0)

	_exit(r, "ToChasm", Rect2(-20, 208, 24, 64), R14, "from_mirror")
	_exit(r, "ToSanctuary", Rect2(-20, 48, 24, 64), R08, "from_mirror")
	_entrance(r, "from_chasm", Vector2(48, 272), 1.0, true)
	_entrance(r, "from_sanctuary", Vector2(48, 112), 1.0)
	return r


# ================================================================ R16 КАТАКОМБЫ

func _r16() -> Node:
	var W := 56
	var H := 16
	var r := _room("room_16_catacombs", "Катакомбы", Vector2i(W, H), Color(0.40, 0.42, 0.50))
	_set_room(r, "cavern", "cave")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 13, W - 1, H - 1)        # пол: y = 208
	_fill(g, 0, 2, 1, 2)
	_fill(g, 0, 7, 1, 8)                 # слева: святилище мага (ряды 3–6), сокращение ко входу (9–12)
	_fill(g, 2, 7, 9, 8)                 # уступ к тайнику: y = 112
	_fill(g, W - 2, 2, W - 1, 8)
	_fill(g, 12, 10, 15, 10, "=")
	_fill(g, 28, 10, 34, 12)             # гробница посередине: верх y = 160
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CAVE)
	_paint_back(r, Rect2i(2, 2, W - 4, 11))
	_cave_parallax(r)

	var props := r.get_node("BackgroundProps")
	for i in 5:
		_sprite(props, "Grave%d" % i, ENV + "props/cemetery_stone_%s.png" % ["a", "b"][i % 2], Vector2(260 + i * 120, 208), i % 2 == 0, Color(0.7, 0.75, 0.8))
	_sprite(props, "SkullColumn", ENV + "backgrounds/church_skull_column.png", Vector2(720, 208), false, Color(0.75, 0.75, 0.82))
	_sprite(props, "Hooded", ENV + "props/cemetery_hooded_statue.png", Vector2(470, 160), false, Color(0.8, 0.8, 0.9))

	var it := r.get_node("Objects/Interactables")
	_chest(it, "TombChest", Vector2(512, 160), {"gold": 30, "bandage": 1}, "Погребальный ларец")
	_gold(it, "Offering", Vector2(840, 208), 8)
	_cracked_wall(r, "SanctumWall", Vector2(40, 112))
	_shortcut(it, "ShortcutDoor", Vector2(56, 208), 1.0)
	var o := r.get_node("Objects")
	_enemy(o, "hollow_wanderer", "CryptWanderer", Vector2(380, 208), -1.0)
	_enemy(o, "hollow_wanderer", "CryptWanderer2", Vector2(640, 208), -1.0)
	_enemy(o, "aether_husk", "CryptHusk", Vector2(120, 112), 1.0)

	var lighting := r.get_node("Lighting")
	_light(lighting, "Candles", Vector2(500, 120), CANDLE, 0.7, 1.0, true)
	_light(lighting, "Cold", Vector2(200, 80), MOON, 0.3, 1.6)
	_light(lighting, "Deep", Vector2(780, 160), AETHER, 0.4, 1.4)
	_fog(r.get_node("AtmosphericEffects"), "Mist", Rect2(-40, 160, W * T + 80, 56), 0.22, Color(0.45, 0.6, 0.7))
	_particles(r.get_node("AtmosphericEffects"), "Drips", "drips", Rect2(40, 34, W * T - 80, 4))

	_exit(r, "ToChasm", Rect2(W * T - 4, 144, 24, 64), R14, "from_catacombs")
	_exit(r, "ToEntrance", Rect2(-20, 144, 24, 64), R02, "from_catacombs")
	_exit(r, "ToSanctum", Rect2(-20, 48, 24, 64), R19, "from_catacombs")
	_entrance(r, "from_chasm", Vector2(W * T - 48, 208), -1.0, true)
	_entrance(r, "from_entrance", Vector2(24, 208), 1.0)
	_entrance(r, "from_sanctum", Vector2(24, 112), 1.0)
	return r


# ================================================================ R17 АРЕНА ИСПЫТАНИЙ

func _r17() -> Node:
	var W := 36
	var H := 17
	var r := _room("room_17_trial", "Арена испытаний", Vector2i(W, H), Color(0.52, 0.46, 0.48))
	_set_room(r, "dungeon", "cave")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 2)
	_fill(g, 0, 14, W - 1, H - 1)        # пол: y = 224
	_fill(g, 0, 3, 1, 9)
	_fill(g, W - 2, 3, W - 1, 9)         # этап 07: ниже — треснувшая кладка, за ней Забытый алтарь
	_fill(g, 8, 11, 11, 11, "=")
	_fill(g, 24, 11, 27, 11, "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_paint_back(r, Rect2i(2, 3, W - 4, 11))
	_castle_parallax(r)

	var props := r.get_node("BackgroundProps")
	_sprite(props, "ColumnL", ENV + "backgrounds/church_skull_column.png", Vector2(140, 224), false, Color(0.85, 0.8, 0.85))
	_sprite(props, "ColumnR", ENV + "backgrounds/church_skull_column.png", Vector2(440, 224), false, Color(0.85, 0.8, 0.85))
	_sprite(props, "Altar", ENV + "backgrounds/church_altar.png", Vector2(290, 226), false, Color(1.0, 0.9, 0.85))

	var it := r.get_node("Objects/Interactables")
	_note(it, "TrialNote", Vector2(64, 224), "Знак у арены испытаний", "trial_note")
	var gate := _gate(r.get_node("Objects"), "TrialGate", Vector2(104, 224))
	gate.set(&"start_open", true)
	var enc := _encounter(r, "Trial", Rect2(160, 160, 24, 64))
	var en := enc.get_node("Enemies")
	_wave_enemy(en, "hollow_wanderer", "W0a", Vector2(360, 224), 0)
	_wave_enemy(en, "hollow_wanderer", "W0b", Vector2(480, 224), 0)
	_wave_enemy(en, "aether_husk", "W1a", Vector2(416, 176), 1)
	_wave_enemy(en, "hollow_wanderer", "W1b", Vector2(300, 224), 1)
	_wave_enemy(en, "cave_golem", "W2a", Vector2(440, 224), 2)
	_wave_enemy(en, "aether_husk", "W2b", Vector2(160, 176), 2, 1.0)
	_enc_gates(enc, [gate])
	enc.set(&"permanent", true)
	enc.set(&"reward", {"breath_amulet": 1, "gold": 40})
	enc.set(&"clear_lines", PackedStringArray([
		"Тихо. На алтаре — амулет. Камень в нём тёплый, как дыхание.",
	]))

	var lighting := r.get_node("Lighting")
	_light(lighting, "TorchL", Vector2(140, 120), WARM, 0.9, 1.1, true)
	_light(lighting, "TorchR", Vector2(440, 120), WARM, 0.9, 1.1, true)
	_light(lighting, "Altar", Vector2(290, 190), Color(1.0, 0.8, 0.5), 0.5, 1.0)
	_fog(r.get_node("AtmosphericEffects"), "Dust", Rect2(-40, 180, W * T + 80, 50), 0.16, Color(0.6, 0.55, 0.55))
	_particles(r.get_node("AtmosphericEffects"), "Embers", "embers", Rect2(240, 200, 100, 20))

	_exit(r, "ToChasm", Rect2(-20, 160, 24, 64), R14, "from_trial")
	_entrance(r, "from_chasm", Vector2(48, 224), 1.0, true)
	_cracked_wall(r, "HiddenAltarWall", Vector2(W * T - 16, 224))
	_exit(r, "ToHiddenAltar", Rect2(W * T - 4, 160, 24, 64), R20, "from_trial")
	_entrance(r, "from_altar", Vector2(W * T - 56, 224), -1.0)
	return r


# ================================================================ R18 НЕБЕСНЫЙ СВОД (тайная вертикальная локация)

func _r18() -> Node:
	var W := 24
	var H := 44
	var r := _room("room_18_sky_vault", "Небесный свод", Vector2i(W, H), Color(0.46, 0.52, 0.66))
	_set_room(r, "cavern", "wind")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 41, W - 1, H - 1)        # дно: y = 656
	_fill(g, 0, 2, 1, 40)
	_fill(g, W - 2, 2, W - 1, 36)        # справа внизу проём к пропасти (ряды 37–40)
	_fill(g, 12, 6, 21, 7)               # вершина: y = 96
	for p in [[14, 36], [6, 31], [14, 26], [4, 21], [13, 16], [4, 11]]:
		_fill(g, p[0], p[1], p[0] + 3, p[1], "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CAVE)
	_paint_back(r, Rect2i(2, 2, W - 4, 39))
	var bg := r.get_node("ParallaxBackground")
	_strip(bg.get_node("FarLayer"), "Sky", ENV + "backgrounds/night_sky.png", Vector2(0, -40), 384 * 2)

	var it := r.get_node("Objects/Interactables")
	_chest(it, "RingChest", Vector2(272, 96), {"third_sky_ring": 1, "gold": 25}, "Ларец под открытым небом", [
		"Кольцо холодное, как ночной воздух. Кажется, оно тянет вверх.",
		"Пробел в воздухе — ещё раз. И ещё.",
	])
	_gold(it, "Wind1", Vector2(120, 496), 6)
	_gold(it, "Wind2", Vector2(232, 256), 6)
	var lighting := r.get_node("Lighting")
	_light(lighting, "Sky", Vector2(200, 40), MOON, 0.8, 2.6)
	_light(lighting, "Ring", Vector2(272, 70), Color(0.7, 0.85, 1.0), 0.8, 0.8)
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(0, 60, W * T, 560))
	_fog(r.get_node("AtmosphericEffects"), "Cloud", Rect2(-40, 80, W * T + 80, 60), 0.15, Color(0.7, 0.75, 0.9))
	_trigger(r.get_node("Objects"), "Look", Rect2(300, 592, 48, 64), [
		"Шахта уходит вверх, к самому небу. Туда долго не поднимался никто.",
	])
	_exit(r, "ToChasm", Rect2(W * T - 4, 592, 24, 64), R14, "from_skyvault")
	_entrance(r, "from_chasm", Vector2(W * T - 48, 656), -1.0, true)
	return r


# ================================================================ R19 СВЯТИЛИЩЕ СТРАНСТВУЮЩЕГО МАГА (тайная магическая комната)

func _r19() -> Node:
	var W := 30
	var H := 15
	var r := _room("room_19_mage_sanctum", "Келья странствующего мага", Vector2i(W, H), Color(0.44, 0.40, 0.58))
	_set_room(r, "alchemy", "cave")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 12, W - 1, H - 1)        # пол: y = 192
	_fill(g, 0, 2, 1, 11)
	_fill(g, W - 2, 2, W - 1, 7)         # справа проём (ряды 8–11)
	_fill(g, 13, 6, 16, 6)               # высокая полка: y = 96
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_paint_back(r, Rect2i(2, 2, W - 4, 10))

	var props := r.get_node("BackgroundProps")
	_sprite(props, "Niche", ENV + "backgrounds/church_niche.png", Vector2(72, 192), false, Color(0.9, 0.85, 1.1))
	_sprite(props, "Window", ENV + "architecture/church_window_dark.png", Vector2(240, 150))
	_sprite(props, "Balustrade", ENV + "props/church_balustrade.png", Vector2(360, 194), false, Color(0.8, 0.75, 0.95))

	var it := r.get_node("Objects/Interactables")
	var gate := _gate(r.get_node("Objects"), "SanctumGate", Vector2(144, 192))
	_mechanism(it, "BrazierHigh", Vector2(232, 96), "fire", "sanctum", [gate])
	_mechanism(it, "BrazierLow", Vector2(400, 192), "fire", "sanctum", [gate])
	_chest(it, "MageChest", Vector2(72, 192), {"mage_set": 1, "gold": 25}, "Сундук странствующего мага", [
		"Мантия с рунами по подолу. Ткань тёплая — руны едва светятся.",
	])
	_lore_book(it, "VesselLimits", Vector2(300, 192), "b5_vessel_limits", "lectern")
	_lore_book(it, "ResearcherEntry", Vector2(108, 192), "n3_researcher_entry", "letter")
	_sprite(props, "Candles", S6 + "candles.png", Vector2(320, 192))
	var lighting := r.get_node("Lighting")
	_light(lighting, "Runes", Vector2(80, 150), Color(0.6, 0.5, 1.0), 0.6, 1.0)
	_light(lighting, "Cold", Vector2(240, 100), MOON, 0.35, 1.2)
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(40, 110, W * T - 80, 70))
	_trigger(r.get_node("Objects"), "Enter", Rect2(400, 128, 32, 64), [
		"Две чаши и решётка. Кто-то запер это место заклинанием, а не замком.",
	], "")
	_exit(r, "ToCatacombs", Rect2(W * T - 4, 128, 24, 64), R16, "from_sanctum")
	_entrance(r, "from_catacombs", Vector2(W * T - 48, 192), -1.0, true)
	return r


# ================================================================ ЭТАП 07: СКРЫТЫЙ БОСС — АПОСТОЛ ЛЮЦИЙ

func _anim_sprite(parent: Node, name: String, path_no_ext: String, anim: StringName) -> AnimatedSprite2D:
	var fo := _char_frames(path_no_ext)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = fo[0]
	s.offset = fo[1]
	s.animation = anim
	return _add(parent, s, name)


func _build_lucius() -> Node:
	var b := Node2D.new()
	b.name = "Lucius"
	b.set_script(load("res://scripts/bosses/lucius/lucius.gd"))
	b.set(&"data", load("res://resources/bosses/lucius.tres"))
	_anim_sprite(b, "Human", CHAR + "bosses/lucius_human", &"idle")
	var v := _anim_sprite(b, "Vessel", CHAR + "bosses/lucius_vessel", &"idle")
	v.visible = false
	var hc := Node.new()
	hc.set_script(load("res://scripts/combat/health_component.gd"))
	_add(b, hc, "HealthComponent")
	var hurt := Area2D.new()
	hurt.set_script(load("res://scripts/combat/hurtbox.gd"))
	hurt.collision_layer = ENEMY_HURT
	hurt.collision_mask = 0
	_add(b, hurt, "Hurtbox")
	_rect_shape(hurt, Vector2(36, 82), Vector2(0, -42))
	var st := Area2D.new()
	st.set_script(load("res://scripts/combat/hitbox.gd"))
	st.collision_layer = 0
	st.collision_mask = PLAYER_HURT
	st.position = Vector2(40, -30)
	_add(b, st, "StrikeBox")
	_rect_shape(st, Vector2(70, 40), Vector2.ZERO)
	_light(b, "Glow", Vector2(0, -60), Color(1.0, 0.84, 0.55), 0.55, 1.4)
	return b


## Забытый алтарь: прихожая с контрольной точкой, за решёткой — арена Люция.
## Сюжетные диалоги второго акта отключены (story_dialogue = false): только титул, бой, превращение.
func _r20() -> Node:
	var W := 54
	var H := 20
	var r := _room("room_20_hidden_altar", "Забытый алтарь", Vector2i(W, H), Color(0.62, 0.56, 0.52))
	_set_room(r, "", "cave", "checkpoint")
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 17, W - 1, H - 1)        # пол: y = 272
	_fill(g, 0, 2, 1, 12)                # слева проём к Арене испытаний (ряды 13–16)
	_fill(g, W - 2, 2, W - 1, 16)
	_fill(g, 20, 13, 23, 13, "=")        # безопасные промежутки над ареной
	_fill(g, 40, 13, 43, 13, "=")
	_fill(g, 30, 9, 33, 9, "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_paint_back(r, Rect2i(2, 2, W - 4, 15))
	_castle_parallax(r)

	var props := r.get_node("BackgroundProps")
	var win := _sprite(props, "Window", ENV + "backgrounds/church_window.png", Vector2(560, 272), false, Color(1.2, 1.1, 0.95))
	win.scale = Vector2(1.3, 1.3)
	var cracks := _node2d(props, "Cracks")
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	for i in 9:
		var ln := Line2D.new()
		ln.width = 1.5
		ln.default_color = Color(0.55, 0.75, 1.0, 0.85)
		var p := Vector2(rng.randf_range(300, 820), rng.randf_range(50, 230))
		for k in 6:
			ln.add_point(p)
			p += Vector2(rng.randf_range(-22, 22), rng.randf_range(8, 26))
		_add(cracks, ln, "Crack%d" % i)
	for i in 4:
		_sprite(props, "Pillar%d" % i, ENV + "backgrounds/" + ("castle_pillar_a.png" if i % 2 == 0 else "castle_pillar_b.png"), Vector2(290 + i * 150, 272), false, STONE_TINT)
	_sprite(props, "Altar", ENV + "backgrounds/church_altar.png", Vector2(780, 272), false, Color(1.1, 1.0, 0.9))
	_sprite(props, "Gargoyle", ENV + "backgrounds/church_gargoyle.png", Vector2(120, 272), false, Color(0.75, 0.75, 0.85))
	var candle_nodes: Array = []
	for i in 7:
		for k in 2:
			candle_nodes.append(_sprite(props, "Candle%d_%d" % [i, k], S6 + "candles.png", Vector2(270 + i * 80 + k * 10, 272)))

	var it := r.get_node("Objects/Interactables")
	var o := r.get_node("Objects")
	_checkpoint(it, "AltarShrine", Vector2(90, 272))
	_entrance(r, "checkpoint", Vector2(120, 272), 1.0)
	var arena := Node2D.new()
	arena.set_script(load("res://scripts/bosses/lucius/lucius_arena.gd"))
	_add(o, arena, "LuciusArena")
	var boss := _inst(arena, "res://scenes/bosses/lucius.tscn", "Lucius", Vector2(700, 272))
	# одна решётка: закрывается за героем на время боя, открывается после победы
	var eg := _gate(o, "ArenaGate", Vector2(200, 272))
	eg.set(&"start_open", true)
	arena.set(&"boss_path", arena.get_path_to(boss))
	arena.set(&"entrance_gate", arena.get_path_to(eg))
	arena.set(&"exit_gate", arena.get_path_to(eg))
	arena.set(&"lighting_path", arena.get_path_to(r.get_node("Lighting")))
	arena.set(&"floor_y", 272.0)
	arena.set(&"arena_rect", Rect2(216, 48, W * T - 32 - 216, 224))
	var cp: Array[NodePath] = []
	for n in candle_nodes:
		cp.append(arena.get_path_to(n))
	arena.set(&"candles", cp)
	arena.set(&"window_path", arena.get_path_to(win))
	arena.set(&"cracks_path", arena.get_path_to(cracks))
	arena.set(&"story_dialogue", false)
	arena.set(&"after_music", &"dungeon")
	var tr := Area2D.new()
	tr.position = Vector2(280, 240)
	_add(arena, tr, "Trigger")
	_rect_shape(tr, Vector2(24, 64), Vector2.ZERO)

	var lighting := r.get_node("Lighting")
	_light(lighting, "Window", Vector2(560, 140), Color(1.0, 0.93, 0.7), 0.8, 3.0)
	_light(lighting, "Altar", Vector2(780, 200), Color(1.0, 0.84, 0.55), 0.8, 1.6, true)
	_light(lighting, "Left", Vector2(300, 190), CANDLE, 0.6, 1.4, true)
	_light(lighting, "Mid", Vector2(520, 200), CANDLE, 0.6, 1.4, true)
	_light(lighting, "Ante", Vector2(90, 200), CANDLE, 0.6, 1.0, true)
	_fog(r.get_node("AtmosphericEffects"), "Dust", Rect2(-40, 230, W * T + 80, 50), 0.14, Color(0.6, 0.58, 0.6))
	_particles(r.get_node("AtmosphericEffects"), "Motes", "motes", Rect2(230, 80, 600, 180))

	_trigger(o, "Enter", Rect2(40, 208, 48, 64), [], "За стеной — зал, которого нет ни на одной карте.")
	_exit(r, "ToTrial", Rect2(-20, 208, 24, 64), R17, "from_altar")
	_entrance(r, "from_trial", Vector2(48, 272), 1.0, true)
	return r
