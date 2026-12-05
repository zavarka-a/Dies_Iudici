class_name CharacterAppearanceController
extends Node
## Модульный внешний вид героя (этап 05): слои Body / Cloak / Runes и оружие в руке.
## Слои — листы того же размера и раскладки, что и основной лист героя, поэтому все анимации
## совпадают кадр в кадр: Body (PlayerAnimation) проигрывает анимацию и шлёт события, остальные
## слои просто повторяют её кадр. Броня меняет комплект листов (traveler / warrior / mage),
## оружие — текстуру WeaponSprite, которая держится в опорной точке кисти (hands в hero_layers.json).
##
## Честное ограничение: комплекты брони — перекраска и подрезка исходных кадров по классам цвета
## (сталь, бордовый плащ, синяя мантия), а не перерисованная вручную анимация.

const META_PATH := "res://assets/adapted/characters/player/hero_layers.json"
const FRAMES_DIR := "res://resources/characters/"
## Дополнительные анимации поверх листа: те же ячейки, другой темп / удержание.
const EXTRA_ANIMS := {
	&"attack2": {"from": "attack", "fps": 20, "loop": false},
	&"block": {"frames": [31], "fps": 1, "loop": true},
	&"parry": {"frames": [31, 22, 22, 31], "fps": 14, "loop": false},
	&"double_jump": {"frames": [16, 17, 18, 18], "fps": 14, "loop": false},
	&"air_dash": {"frames": [19, 19, 19], "fps": 12, "loop": false},
	# этап 06: уступ — вис (первый кадр подъёма) и подтягивание (кадры подъёма листа героя)
	&"ledge_hang": {"frames": [33], "fps": 1, "loop": true},
	&"ledge_climb": {"frames": [33, 34, 35, 36, 37, 38], "fps": 16, "loop": false},
}
## Стойки вне атаки — отдельно для каждого вида оружия (этап 06). Угол в радианах:
## 0 — остриё вперёд, -PI/2 — вверх, + — вниз. sway — амплитуда покачивания в покое и при ходьбе.
##   кинжал — держат низко и вперёд, обратным хватом в рывке;
##   меч — клинок вверх и чуть вперёд, рукоять в ладони;
##   копьё — стоймя, остриём вверх; в беге и рывке опущено вперёд, как для укола.
const STANCES := {
	&"dagger": {"sway": 0.09, "idle": 0.55, "walk": 0.6, "run": 0.95, "jump": -0.6, "double_jump": -0.95, "fall": 0.15,
		"land": 0.9, "dodge": 2.3, "air_dash": 2.6, "hurt": 2.0, "cast": 1.2, "block": -1.0, "parry": -1.35,
		"ledge_hang": 1.45, "ledge_climb": 0.9},
	&"sword": {"sway": 0.05, "idle": -1.15, "walk": -1.05, "run": -0.55, "jump": -1.35, "double_jump": -1.65, "fall": -0.85,
		"land": -0.7, "dodge": 2.4, "air_dash": 2.75, "hurt": 2.0, "cast": -1.3, "block": -1.25, "parry": -1.35,
		"ledge_hang": 1.5, "ledge_climb": -0.6},
	&"spear": {"sway": 0.03, "idle": -1.35, "walk": -1.28, "run": -0.3, "jump": -0.9, "double_jump": -1.2, "fall": -0.6,
		"land": -1.2, "dodge": 2.9, "air_dash": 0.05, "hurt": 2.2, "cast": -1.4, "block": -1.3, "parry": -1.4,
		"ledge_hang": 1.55, "ledge_climb": -1.2},
}
const HIDE_WEAPON := [&"interact", &"climb", &"defeat"]

@export var visual_root_path: NodePath = ^"../../VisualRoot"

var appearance: StringName = &"traveler"
var _table: Dictionary = {}   # anim -> Array[int] ячеек листа
var _hands: Array = []
var _sets: Dictionary = {}    # appearance -> {"body": SpriteFrames, "cloak": SpriteFrames}
var _runes_glow := 0.0
var _rune_color := Color(0.5, 0.7, 1.0)
var _book_left := 0.0
var _stance: StringName = &"dagger"

@onready var player: PlayerController = owner
@onready var visual_root: Node2D = get_node(visual_root_path)
@onready var body: PlayerAnimation = visual_root.get_node(^"AnimatedSprite2D")
@onready var cloak: AnimatedSprite2D = visual_root.get_node_or_null(^"Cloak")
@onready var runes: AnimatedSprite2D = visual_root.get_node_or_null(^"Runes")
@onready var weapon_pivot: Node2D = visual_root.get_node_or_null(^"WeaponPivot")
@onready var weapon_sprite: Sprite2D = visual_root.get_node_or_null(^"WeaponPivot/WeaponSprite")
@onready var book: Sprite2D = visual_root.get_node_or_null(^"MagicEffects/Grimoire")


func _ready() -> void:
	_load_meta()
	for s in ["traveler", "warrior", "mage", "pilgrim", "guard", "choir"]:
		var b := FRAMES_DIR + "hero_body_%s.tres" % s
		var c := FRAMES_DIR + "hero_cloak_%s.tres" % s
		if ResourceLoader.exists(b) and ResourceLoader.exists(c):
			_sets[StringName(s)] = {"body": load(b), "cloak": load(c)}
	Progress.equipment_changed.connect(func(_s: StringName) -> void: refresh())
	body.frame_changed.connect(_sync_layers)
	body.animation_changed.connect(_sync_layers)
	refresh()


func _load_meta() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
	_hands = meta.get("hands", [])
	for a in meta.anims:
		_table[StringName(a)] = meta.anims[a].frames
	for a in EXTRA_ANIMS:
		var d: Dictionary = EXTRA_ANIMS[a]
		_table[a] = _table[StringName(d.from)] if d.has("from") else d.frames


## Таблица анимаций для сборщика сцен (те же правила, что и в игре).
static func anim_table(meta: Dictionary) -> Dictionary:
	var out := {}
	for a in meta.anims:
		out[StringName(a)] = {"frames": meta.anims[a].frames, "fps": meta.anims[a].fps, "loop": meta.anims[a].loop}
	for a in EXTRA_ANIMS:
		var d: Dictionary = EXTRA_ANIMS[a]
		var frames: Array = out[StringName(d.from)].frames if d.has("from") else d.frames
		out[a] = {"frames": frames, "fps": d.fps, "loop": d.loop}
	return out


## Пересобрать внешний вид по экипировке.
func refresh() -> void:
	var armor := Progress.equipped_item(&"armor") as ArmorData
	var want: StringName = armor.appearance if armor else &"traveler"
	if want != appearance or body.sprite_frames != _frames_for(want, "body"):
		_apply_set(want)
	if runes:
		runes.visible = armor != null and armor.rune_layer
	var w := Progress.equipped_item(&"weapon") as WeaponData
	_stance = stance_of(w)
	if weapon_sprite:
		if w and w.sprite_path != "" and ResourceLoader.exists(w.sprite_path):
			var tex: Texture2D = load(w.sprite_path)
			weapon_sprite.texture = tex
			weapon_sprite.centered = false
			weapon_sprite.offset = Vector2(-w.grip.x, -tex.get_height() * 0.5 + w.grip.y)
			weapon_sprite.visible = true
		else:
			weapon_sprite.texture = null
			weapon_sprite.visible = false


## Вид стойки по оружию: кинжал, меч (прямой и прочие клинки) или копьё.
static func stance_of(w: WeaponData) -> StringName:
	if w == null:
		return &"dagger"
	match w.kind:
		WeaponData.Kind.DAGGER:
			return &"dagger"
		WeaponData.Kind.SPEAR, WeaponData.Kind.HALBERD:
			return &"spear"
		WeaponData.Kind.WAND:
			return &"dagger"   # этап 07: короткий жезл держат как кинжал
	return &"sword"


func _frames_for(set_id: StringName, layer: String) -> SpriteFrames:
	return _sets[set_id][layer] if _sets.has(set_id) else null


func _apply_set(set_id: StringName) -> void:
	var bf := _frames_for(set_id, "body")
	if bf == null:
		return
	appearance = set_id
	var anim := body.animation
	var f := body.frame
	var prog := body.frame_progress
	var playing := body.is_playing()
	body.sprite_frames = bf
	if bf.has_animation(anim):
		body.animation = anim
		body.set_frame_and_progress(f, prog)
		if playing:
			body.play()
	if cloak:
		cloak.sprite_frames = _frames_for(set_id, "cloak")
	_sync_layers()


func _sync_layers() -> void:
	for layer in [cloak, runes]:
		if layer == null or layer.sprite_frames == null:
			continue
		if layer.animation != body.animation and layer.sprite_frames.has_animation(body.animation):
			layer.animation = body.animation
		layer.frame = body.frame


## Свечение рун мантии и гримуар в руке при произнесении.
func cast_glow(color: Color) -> void:
	_runes_glow = 1.0
	_rune_color = color
	_book_left = 0.55


func _process(delta: float) -> void:
	_runes_glow = maxf(_runes_glow - delta * 1.6, 0.0)
	if runes and runes.visible:
		var pulse := 0.35 + 0.15 * sin(Time.get_ticks_msec() * 0.004)
		var k := maxf(pulse, _runes_glow)
		runes.modulate = Color(lerpf(0.55, _rune_color.r * 2.2, _runes_glow), lerpf(0.75, _rune_color.g * 2.2, _runes_glow), lerpf(1.6, _rune_color.b * 2.2, _runes_glow), k)
	_book_left = maxf(_book_left - delta, 0.0)
	if book:
		book.visible = _book_left > 0.0 and player.stats.has_grimoire
		if book.visible:
			book.position = _hand_pos() + Vector2(4, -6 - 2.0 * sin(Time.get_ticks_msec() * 0.01))
	_update_weapon()


## Опорная точка кисти текущего кадра в координатах VisualRoot.
func _hand_pos() -> Vector2:
	var cells: Array = _table.get(body.animation, [])
	if cells.is_empty() or _hands.is_empty():
		return Vector2(8, -22)
	var cell := int(cells[clampi(body.frame, 0, cells.size() - 1)])
	var h: Array = _hands[clampi(cell, 0, _hands.size() - 1)]
	return Vector2(float(h[0]) - 56.0, float(h[1]) - 92.0) + body.position


func _update_weapon() -> void:
	if weapon_pivot == null or weapon_sprite == null or weapon_sprite.texture == null:
		return
	var a := body.animation
	weapon_pivot.visible = a not in HIDE_WEAPON
	if not weapon_pivot.visible:
		return
	var pos := _hand_pos()
	var st_tab: Dictionary = STANCES[_stance]
	var angle: float = st_tab.get(String(a), st_tab["idle"])
	if a in [&"attack", &"attack2", &"attack3", &"air_attack"]:
		var st: Dictionary = player.combat.current_step
		var count := maxi(body.sprite_frames.get_frame_count(a), 1)
		var t := (body.frame + body.frame_progress) / float(count)
		var arc: Vector2 = st.get("arc", Vector2(-1.6, 0.8))
		var thrust := float(st.get("thrust", 0.0))
		if thrust > 0.0:
			angle = arc.x
			pos.x += thrust * sin(clampf((t - 0.25) / 0.45, 0.0, 1.0) * PI)
		else:
			angle = lerpf(arc.x, arc.y, smoothstep(0.2, 0.55, t))
	elif a in [&"walk", &"run", &"idle"]:
		var spd := 0.0025 if a == &"idle" else 0.008
		angle += float(st_tab["sway"]) * sin(Time.get_ticks_msec() * spd)
		if a == &"idle":
			pos.y += roundf(0.6 * sin(Time.get_ticks_msec() * 0.0025 + 0.8))  # дыхание: кисть чуть поднимается
	weapon_pivot.position = pos
	weapon_pivot.rotation = angle
	weapon_pivot.z_index = 1 if a in [&"attack", &"attack2", &"attack3", &"air_attack", &"parry", &"block"] else 0
