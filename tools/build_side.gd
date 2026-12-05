extends SceneTree
## Этап 02 (вид сбоку): строит тайлсет подземелья, героя и комнаты из адаптированных ассетов.
##   godot --headless --path . --import
##   godot --headless --path . --script res://tools/build_side.gd
## Пишет:
##   res://resources/tilesets/dungeon_tileset.tres
##   res://resources/characters/hero_side_frames.tres
##   res://scenes/player/player.tscn
##   res://scenes/levels/room_base.tscn
##   res://scenes/levels/level_01/room_0X_*.tscn  (4 связанные тестовые комнаты)
## ВНИМАНИЕ: перезаписывает эти файлы. Правки, сделанные в редакторе, переносите сюда.

const T := 16
const ADAPTED := "res://assets/adapted/"
const ENV := ADAPTED + "environment/"
const TEMP := "res://assets/environment/sandbox/"  # временная графика этапа 01 (нарисована кодом)
const TILESET_PATH := "res://resources/tilesets/dungeon_tileset.tres"
const FRAMES_PATH := "res://resources/characters/hero_side_frames.tres"
const LEVEL_DIR := "res://scenes/levels/level_01/"

const SRC_CASTLE := 0
const SRC_CAVE := 1
const SRC_SHORE := 2
const TERRAIN_FILES := ["terrain/castle_terrain.png", "terrain/cave_terrain.png", "terrain/shore_ground.png"]
const PLANK := Vector2i(4, 6)   # деревянный настил: односторонняя платформа

const WARM := Color(1.0, 0.66, 0.36)
const CANDLE := Color(1.0, 0.74, 0.45)
const MOON := Color(0.62, 0.74, 0.92)
const AETHER := Color(0.36, 0.92, 0.86)

const ROOM_01 := LEVEL_DIR + "room_01_moonlit_shore.tscn"
const ROOM_02 := LEVEL_DIR + "room_02_forgotten_passage.tscn"
const ROOM_03 := LEVEL_DIR + "room_03_mephirite_cavern.tscn"
const ROOM_04 := LEVEL_DIR + "room_04_alchemical_chamber.tscn"

var tileset: TileSet
var ok := true


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://resources/tilesets")
	DirAccess.make_dir_recursive_absolute("res://resources/characters")
	DirAccess.make_dir_recursive_absolute(LEVEL_DIR)
	tileset = _build_tileset()
	_save_res(tileset, TILESET_PATH)
	var frames := _build_frames()
	_save_res(frames, FRAMES_PATH)
	_save(_build_player(frames), "res://scenes/player/player.tscn")
	_save(_build_room_base(), "res://scenes/levels/room_base.tscn")
	_save(_build_room_01(), ROOM_01)
	_save(_build_room_02(), ROOM_02)
	_save(_build_room_03(), ROOM_03)
	_save(_build_room_04(), ROOM_04)
	print("BUILD_SIDE ", "OK" if ok else "FAILED")
	quit(0 if ok else 1)


# ================================================================ сохранение

func _save_res(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	res.take_over_path(path)  # дальше сцены ссылаются на файл, а не встраивают копию
	print("saved ", path, " -> ", err)
	ok = ok and err == OK


func _save(root: Node, path: String) -> void:
	_own(root, root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err == OK:
		err = ResourceSaver.save(ps, path)
	print("saved ", path, " -> ", err)
	ok = ok and err == OK
	root.free()


func _own(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_own(c, owner_node)


func _add(parent: Node, node: Node, name: String) -> Node:
	node.name = name
	parent.add_child(node)
	return node


func _node2d(parent: Node, name: String, pos := Vector2.ZERO) -> Node2D:
	var n := Node2D.new()
	n.position = pos
	return _add(parent, n, name)


func _rect_shape(parent: Node, size: Vector2, pos: Vector2) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	return _add(parent, cs, "CollisionShape2D")


# ================================================================ TILESET

func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_physics_layer()  # 0: стены и пол — слой 1 World
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)
	ts.add_physics_layer()  # 1: односторонние платформы — слой 7 OneWayPlatform
	ts.set_physics_layer_collision_layer(1, 1 << 6)
	ts.set_physics_layer_collision_mask(1, 0)
	var full := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	var plank := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 0), Vector2(-8, 0)])  # верхняя половина тайла — как видимая доска
	for i in TERRAIN_FILES.size():
		var path: String = ENV + TERRAIN_FILES[i]
		var src := TileSetAtlasSource.new()
		src.texture = load(path)
		src.texture_region_size = Vector2i(T, T)
		ts.add_source(src, i)
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		for y in img.get_height() / T:
			for x in img.get_width() / T:
				if img.get_region(Rect2i(x * T, y * T, T, T)).is_invisible():
					continue
				var c := Vector2i(x, y)
				src.create_tile(c)
				var td := src.get_tile_data(c, 0)
				if i == SRC_CASTLE and c == PLANK:
					td.add_collision_polygon(1)
					td.set_collision_polygon_points(1, 0, plank)
					td.set_collision_polygon_one_way(1, 0, true)
					td.set_collision_polygon_one_way_margin(1, 0, 8.0)
				else:
					td.add_collision_polygon(0)
					td.set_collision_polygon_points(0, 0, full)
	return ts


# ---------------------------------------------------------------- сетка комнаты
# Комната рисуется как сетка символов: '#' — камень стиля комнаты, '=' — настил
# (односторонняя платформа), '.' — пусто. Тайлы подбираются по соседям (код-автотайл).

func _grid(w: int, h: int) -> Array:
	var g := []
	for y in h:
		var row := []
		row.resize(w)
		row.fill(".")
		g.append(row)
	return g


func _fill(g: Array, x0: int, y0: int, x1: int, y1: int, ch := "#") -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if y >= 0 and y < g.size() and x >= 0 and x < g[0].size():
				g[y][x] = ch


func _solid(g: Array, x: int, y: int) -> bool:
	if y < 0 or y >= g.size() or x < 0 or x >= g[0].size():
		return true  # за краем комнаты — сплошной камень, без лишних граней
	return g[y][x] == "#"


func _hash(x: int, y: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663)) % 9973


func _paint(terrain: TileMapLayer, planks: TileMapLayer, g: Array, style: int) -> void:
	for y in g.size():
		for x in g[0].size():
			var ch: String = g[y][x]
			if ch == "=":
				planks.set_cell(Vector2i(x, y), SRC_CASTLE, PLANK)
			elif ch == "#":
				terrain.set_cell(Vector2i(x, y), style, _pick(g, x, y, style))


func _depth(g: Array, x: int, y: int) -> int:
	var d := 0
	while d < 6 and _solid(g, x, y - d - 1):
		d += 1
	return d


func _pick(g: Array, x: int, y: int, style: int) -> Vector2i:
	var up := not _solid(g, x, y - 1)
	var down := not _solid(g, x, y + 1)
	var left := not _solid(g, x - 1, y)
	var right := not _solid(g, x + 1, y)
	var d := _depth(g, x, y)
	match style:
		SRC_CAVE:
			if up:
				return Vector2i(7, 9) if left else (Vector2i(23, 9) if right else Vector2i(8 + x % 14, 9))
			if down:
				return Vector2i(7, 5) if left else (Vector2i(23, 5) if right else Vector2i(8 + x % 14, 5))
			if left:
				return Vector2i(7, 10 + y % 4)
			if right:
				return Vector2i(23, 10 + y % 4)
			var h := _hash(x, y)
			return Vector2i(10 + h % 11, 11 + (h / 11) % 3)
		SRC_SHORE:
			var row := mini(d, 3)
			if left:
				return Vector2i(0, row)
			if right:
				return Vector2i(20, row)
			# поверхность: участки по 5 тайлов, изредка — россыпь черепов
			var seg: int = [2, 14, 2, 8, 14, 2, 14][(x / 5) % 7]
			return Vector2i(seg + x % 5, row if row < 2 else 2 + _hash(x, y) % 2)
		_:  # замок
			if d == 0:
				return Vector2i(x % 8, 0)
			if d == 1:
				return Vector2i(x % 8, 1)
			return Vector2i(x % 8, 2 + (d % 2))


# ================================================================ ГЕРОЙ

func _build_frames() -> SpriteFrames:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ADAPTED + "characters/player/hero_side.json"))
	var tex: Texture2D = load(ADAPTED + "characters/player/hero_side.png")
	var cw: int = meta.cell[0]
	var chh: int = meta.cell[1]
	var cols: int = meta.cols
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	for anim_name in meta.anims:
		var a: Dictionary = meta.anims[anim_name]
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, a.fps)
		sf.set_animation_loop(anim_name, a.loop)
		for f in a.frames:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2((int(f) % cols) * cw, (int(f) / cols) * chh, cw, chh)
			sf.add_frame(anim_name, at)
	return sf


func _build_player(frames: SpriteFrames) -> Node:
	var p := CharacterBody2D.new()
	p.name = "Player"
	p.set_script(load("res://scripts/player/player_controller.gd"))
	p.collision_layer = 1 << 1          # 2: Player
	p.collision_mask = 1 | (1 << 6)     # World + OneWayPlatform
	p.floor_snap_length = 4.0
	p.floor_constant_speed = true

	var vr := _node2d(p, "VisualRoot")
	var spr := AnimatedSprite2D.new()
	spr.set_script(load("res://scripts/player/player_animation.gd"))
	spr.sprite_frames = frames
	spr.animation = &"idle"
	spr.offset = Vector2(0, -44)  # ступни (56, 92) ячейки 112×96 — в начале координат героя
	_add(vr, spr, "AnimatedSprite2D")

	_rect_shape(p, Vector2(10, 38), Vector2(0, -19))

	var ia := Area2D.new()
	ia.set_script(load("res://scripts/player/player_interaction.gd"))
	_add(p, ia, "InteractionArea")
	_rect_shape(ia, Vector2(52, 40), Vector2(0, -20))

	var gc := RayCast2D.new()
	gc.position = Vector2(0, -2)
	gc.target_position = Vector2(0, 8)
	gc.collision_mask = 1 << 6
	_add(p, gc, "GroundCheck")

	var comps := _add(p, Node.new(), "Components")
	for n in ["PlayerStats", "PlayerStateMachine", "PlayerMovement"]:
		var c := Node.new()
		c.set_script(load("res://scripts/player/%s.gd" % n.to_snake_case()))
		_add(comps, c, n)

	var markers := _node2d(p, "Markers")
	_node_marker(markers, "SpellOrigin", Vector2(14, -26))
	_node_marker(markers, "InteractionOrigin", Vector2(10, -18))

	# слабый тёплый ореол, чтобы силуэт читался в тёмных комнатах
	_light(p, "HeroGlow", Vector2(0, -22), Color(1.0, 0.8, 0.6), 0.35, 0.45)

	var ap := AnimationPlayer.new()
	_add(p, ap, "AnimationPlayer")
	var anim := Animation.new()
	anim.length = 0.3
	var t := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(t, "VisualRoot/AnimatedSprite2D:modulate")
	var red := Color(1.0, 0.35, 0.35)
	for k in [[0.0, red], [0.1, Color.WHITE], [0.15, red], [0.3, Color.WHITE]]:
		anim.track_insert_key(t, k[0], k[1])
	var lib := AnimationLibrary.new()
	lib.add_animation(&"hurt_flash", anim)
	ap.add_animation_library(&"", lib)
	return p


func _node_marker(parent: Node, name: String, pos: Vector2) -> Marker2D:
	var m := Marker2D.new()
	m.position = pos
	return _add(parent, m, name)


# ================================================================ ОБЩЕЕ ДЛЯ КОМНАТ

func _light_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.35))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t


func _light(parent: Node, name: String, pos: Vector2, color: Color, energy: float, scale: float, flicker := false) -> PointLight2D:
	var l := PointLight2D.new()
	l.position = pos
	l.color = color
	l.energy = energy
	l.texture = _light_texture()
	l.texture_scale = scale
	if flicker:
		l.set_script(load("res://scripts/levels/light_flicker.gd"))
	return _add(parent, l, name)


## Спрайт, привязанный к точке опоры (низ по центру).
func _sprite(parent: Node, name: String, tex_path: String, foot: Vector2, flip := false, tint := Color.WHITE) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(tex_path)
	s.offset = Vector2(0, -s.texture.get_height() * 0.5)
	s.position = foot
	s.flip_h = flip
	s.modulate = tint
	return _add(parent, s, name)


## Слой параллакса. tiles — [[путь, x, y, оттенок]…], period — шаг повтора по X (0 — без повтора).
func _parallax(parent: Node, name: String, scroll: float, period: float, z := 0) -> Parallax2D:
	var px := Parallax2D.new()
	px.scroll_scale = Vector2(scroll, scroll)
	px.repeat_times = 2
	if period > 0.0:
		px.repeat_size = Vector2(period, 0)
	px.z_index = z
	return _add(parent, px, name)


## Повторяющаяся по X текстура шириной width (через region + repeat).
func _strip(parent: Node, name: String, tex_path: String, pos: Vector2, width: float, tint := Color.WHITE) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(tex_path)
	s.centered = false
	s.position = pos
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, width, s.texture.get_height())
	s.modulate = tint
	return _add(parent, s, name)


func _water(parent: Node, name: String, rect: Rect2) -> Sprite2D:
	var s := _strip(parent, name, ENV + "water/water_strip.png", rect.position, rect.size.x, Color(1, 1, 1, 0.86))
	s.region_rect.size.y = rect.size.y
	s.z_index = 5  # перед героем: ноги уходят в воду
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/environment/pixel_water.gdshader")
	s.material = m
	return s


func _fog(parent: Node, name: String, rect: Rect2, alpha: float, color := Color(0.62, 0.70, 0.80)) -> Sprite2D:
	var g := Gradient.new()
	g.set_color(0, Color(color, 0.0))
	g.set_color(1, Color(color, 0.0))
	g.add_point(0.55, Color(color, 1.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	t.width = 8
	t.height = 64
	var s := Sprite2D.new()
	s.texture = t
	s.centered = false
	s.position = rect.position
	s.scale = Vector2(rect.size.x / 8.0, rect.size.y / 64.0)
	s.modulate = Color(1, 1, 1, alpha)
	s.set_script(load("res://scripts/levels/fog_drift.gd"))
	return _add(parent, s, name)


func _foreground(parent: Node, name: String, tex_path: String, foot: Vector2, tint: Color, flip := false) -> Sprite2D:
	var s := _sprite(parent, name, tex_path, foot, flip, tint)
	s.set_script(load("res://scripts/levels/foreground_fader.gd"))
	return s


## Интерактивный объект: Area2D со скриптом, спрайтом и формой. foot — точка опоры.
func _interactable(parent: Node, name: String, script: String, foot: Vector2, tex_path: String, label := "") -> Area2D:
	var a := Area2D.new()
	a.set_script(load(script))
	a.position = foot
	_add(parent, a, name)
	if label != "":
		a.set(&"display_name", label)
	var spr := _sprite(a, "Sprite", tex_path, Vector2.ZERO)
	var sz := spr.texture.get_size()
	_rect_shape(a, Vector2(maxf(sz.x, 16), maxf(sz.y, 16)), Vector2(0, -maxf(sz.y, 16) * 0.5))
	if &"sprite" in a:
		a.set(&"sprite", spr)
	return a


func _lantern(parent: Node, name: String, foot: Vector2) -> Area2D:
	var a := _interactable(parent, name, "res://scripts/objects/lantern.gd", foot, ENV + "props/town_lamp_post.png")
	(a.get_node("CollisionShape2D") as CollisionShape2D).shape.size = Vector2(24, 48)
	a.get_node("CollisionShape2D").position = Vector2(0, -24)
	var l := _light(a, "Light", Vector2(-1, -92), WARM, 1.15, 0.9, true)
	a.set(&"light", l)
	return a


func _mineral(parent: Node, name: String, foot: Vector2, interactive: bool) -> Node2D:
	var n: Node2D
	if interactive:
		n = _interactable(parent, name, "res://scripts/objects/mineral_deposit.gd", foot, TEMP + "mephirite.png")
	else:
		n = _node2d(parent, name, foot)
		_sprite(n, "Sprite", TEMP + "mephirite.png", Vector2.ZERO)
	var l := _light(n, "Glow", Vector2(0, -14), AETHER, 1.0, 0.75)
	l.set_script(load("res://scripts/levels/mineral_glow.gd"))
	return n


func _exit(room: Node, name: String, rect: Rect2, target: String, entrance: String) -> Area2D:
	var e := Area2D.new()
	e.set_script(load("res://scripts/levels/room_exit.gd"))
	e.position = rect.get_center()
	_add(room.get_node("RoomExits"), e, name)
	e.set(&"target_room", target)
	e.set(&"target_entrance", StringName(entrance))
	_rect_shape(e, rect.size, Vector2.ZERO)
	return e


func _entrance(room: Node, name: String, pos: Vector2, face: float, default := false) -> void:
	var m := _node_marker(room.get_node("RoomEntrances"), name, pos)
	m.set_meta(&"face", face)
	if default:
		var d := _node_marker(room.get_node("SpawnPoints"), "Default", pos)
		d.set_meta(&"face", face)


## Каркас комнаты — та же структура, что и в room_base.tscn.
func _room(id: String, title: String, size_tiles: Vector2i, ambient: Color) -> Node2D:
	var r := Node2D.new()
	r.name = id.to_pascal_case()
	r.set_script(load("res://scripts/levels/room.gd"))
	r.set(&"room_id", StringName(id))
	r.set(&"display_name", title)
	r.set(&"ambient_color", ambient)

	var bg := _node2d(r, "ParallaxBackground")
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.027, 0.031, 0.043)  # почти чёрный: там, где нет ни фона, ни камня
	backdrop.position = Vector2(-T * 4, -T * 4)
	backdrop.size = Vector2(size_tiles * T) + Vector2(T * 8, T * 8)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(bg, backdrop, "Backdrop")
	for n in ["FarLayer", "MidLayer", "NearLayer"]:
		var sc: float = {"FarLayer": 0.15, "MidLayer": 0.35, "NearLayer": 0.6}[n]
		_parallax(bg, n, sc, 0.0)
	var btm := TileMapLayer.new()
	btm.tile_set = tileset
	btm.collision_enabled = false
	btm.modulate = Color(0.55, 0.55, 0.6)
	_add(r, btm, "BackgroundTileMap")
	_node2d(r, "BackgroundProps")
	var ttm := TileMapLayer.new()
	ttm.tile_set = tileset
	_add(r, ttm, "TerrainTileMap")
	var ow := TileMapLayer.new()
	ow.tile_set = tileset
	_add(r, ow, "OneWayPlatforms")
	var objs := _node2d(r, "Objects")
	for n in ["Interactables", "ResourceLocations", "Decorations"]:
		_node2d(objs, n)
	_node2d(r, "SpawnPoints")
	_node2d(r, "RoomEntrances")
	_node2d(r, "RoomExits")
	var cb := ReferenceRect.new()
	cb.size = Vector2(size_tiles * T)
	cb.border_color = Color(0.36, 0.92, 0.86)
	cb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(r, cb, "CameraBounds")
	var lighting := _node2d(r, "Lighting")
	var cm := CanvasModulate.new()
	cm.color = ambient
	_add(lighting, cm, "Ambient")
	_node2d(r, "AtmosphericEffects")
	_parallax(r, "Foreground", 1.15, 0.0, 10)
	var cam := Camera2D.new()
	cam.set_script(load("res://scripts/core/game_camera.gd"))
	cam.process_mode = Node.PROCESS_MODE_PAUSABLE
	_add(r, cam, "GameCamera")
	return r


func _build_room_base() -> Node:
	var r := _room("room_base", "Шаблон комнаты", Vector2i(27, 15), Color(0.55, 0.62, 0.70))
	var g := _grid(27, 15)
	_fill(g, 0, 12, 26, 14)
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	_entrance(r, "Start", Vector2(64, 192), 1.0, true)
	return r


# ================================================================ КОМНАТА 01: ЛУННЫЙ БЕРЕГ

func _build_room_01() -> Node:
	var W := 64
	var r := _room("room_01_moonlit_shore", "Лунный берег", Vector2i(W, 16), Color(0.50, 0.56, 0.70))
	var g := _grid(W, 16)
	_fill(g, 0, 13, W - 1, 15)
	_fill(g, 0, 7, 2, 12)          # обрыв слева
	_fill(g, 10, 13, 25, 14, ".")  # береговой спуск и мелководье
	_fill(g, 10, 14, 11, 14)
	_fill(g, 24, 14, 25, 14)
	_fill(g, 42, 11, 47, 12)       # корневой холм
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
	_sprite(props, "StoneA", ENV + "props/cemetery_stone_a.png", Vector2(540, 210))
	_sprite(props, "BigTree", ENV + "props/cemetery_tree_big.png", Vector2(640, 212))
	_sprite(props, "Grass1", ENV + "props/cemetery_grass.png", Vector2(420, 210))
	_sprite(props, "Grass2", ENV + "props/cemetery_grass.png", Vector2(720, 178), true)
	_sprite(props, "HoodedStatue", ENV + "props/cemetery_hooded_statue.png", Vector2(810, 210))
	_sprite(props, "StoneB", ENV + "props/cemetery_stone_b.png", Vector2(880, 210))
	_sprite(props, "PassageGate", ENV + "backgrounds/castle_gate.png", Vector2(1000, 210), false, Color(1.6, 1.6, 1.7))

	var deco := r.get_node("Objects/Decorations")
	_water(deco, "ShoreWater", Rect2(160, 226, 256, 32))

	var it := r.get_node("Objects/Interactables")
	_interactable(it, "Manuscript", "res://scripts/objects/manuscript.gd", Vector2(500, 208), TEMP + "manuscript.png", "Обрывок дорожного журнала")
	_lantern(it, "Lantern", Vector2(950, 208))

	var lighting := r.get_node("Lighting")
	_light(lighting, "Moonlight", Vector2(300, 40), MOON, 0.55, 3.0)
	_light(lighting, "MoonOnWater", Vector2(290, 230), MOON, 0.35, 1.2)

	var fx := r.get_node("AtmosphericEffects")
	_fog(fx, "FogLow", Rect2(-40, 168, W * T + 80, 56), 0.30)
	_fog(fx, "FogHigh", Rect2(-40, 120, W * T + 80, 40), 0.12)

	var fg := r.get_node("Foreground") as Parallax2D
	_foreground(fg, "TreeFg", ENV + "props/cemetery_tree_b.png", Vector2(860, 270), Color(0.14, 0.15, 0.2), true)
	_foreground(fg, "TreeFgB", ENV + "props/cemetery_tree_a.png", Vector2(240, 280), Color(0.14, 0.15, 0.2))

	_entrance(r, "Start", Vector2(72, 208), 1.0, true)
	_entrance(r, "from_passage", Vector2(990, 208), -1.0)
	_exit(r, "ToPassage", Rect2(1020, 96, 24, 128), ROOM_02, "from_shore")
	return r


# ================================================================ КОМНАТА 02: ЗАБЫТЫЙ ПРОХОД

func _build_room_02() -> Node:
	var W := 72
	var H := 22
	var r := _room("room_02_forgotten_passage", "Забытый проход", Vector2i(W, H), Color(0.56, 0.58, 0.68))
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)        # свод
	_fill(g, 0, 19, W - 1, H - 1)   # пол
	_fill(g, 0, 2, 1, 14)           # левая стена, проём к берегу — ряды 15–18
	_fill(g, 46, 9, W - 1, 10)      # верхняя галерея
	_fill(g, 68, 2, W - 1, 4)       # над дверью в лабораторию (проём — ряды 5–8)
	_fill(g, 70, 11, W - 1, 14)     # проём к пещере — ряды 15–18
	_fill(g, 12, 17, 13, 18)        # обвалившийся блок
	_fill(g, 22, 17, 25, 17, "=")   # деревянные мостки к галерее
	_fill(g, 28, 15, 31, 15, "=")
	_fill(g, 34, 13, 37, 13, "=")
	_fill(g, 40, 11, 43, 11, "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)

	var back := _grid(W, H)
	_fill(back, 46, 11, 69, 18, "#")
	_fill(back, 50, 2, 67, 8, "#")
	var btm := r.get_node("BackgroundTileMap") as TileMapLayer
	for y in H:
		for x in W:
			if back[y][x] == "#":
				btm.set_cell(Vector2i(x, y), SRC_CASTLE, Vector2i(x % 8, 4 + y % 2))

	var bg := r.get_node("ParallaxBackground")
	var far := bg.get_node("FarLayer") as Parallax2D
	far.repeat_size = Vector2(960, 0)
	_strip(far, "Hall", ENV + "backgrounds/castle_interior_bg.png", Vector2(0, 0), 960 * 2, Color(0.8, 0.8, 0.85))
	var mid := bg.get_node("MidLayer") as Parallax2D
	mid.repeat_size = Vector2(420, 0)
	_sprite(mid, "Window", ENV + "backgrounds/castle_window.png", Vector2(90, 250), false, Color(1.3, 1.3, 1.35))
	_sprite(mid, "Statue", ENV + "backgrounds/castle_statue.png", Vector2(300, 260), false, Color(1.2, 1.2, 1.25))
	var near := bg.get_node("NearLayer") as Parallax2D
	near.repeat_size = Vector2(150, 0)
	_sprite(near, "PillarA", ENV + "backgrounds/castle_pillar_a.png", Vector2(20, 304), false, Color(1.1, 1.1, 1.15))
	_sprite(near, "PillarB", ENV + "backgrounds/castle_pillar_b.png", Vector2(95, 304), false, Color(1.1, 1.1, 1.15))

	var props := r.get_node("BackgroundProps")
	_sprite(props, "LampWallA", ENV + "backgrounds/castle_lamp_wall.png", Vector2(200, 304), false, Color(1.5, 1.5, 1.55))
	_sprite(props, "Arch", ENV + "backgrounds/castle_arch.png", Vector2(470, 304), false, Color(1.5, 1.5, 1.55))
	_sprite(props, "Gargoyle", ENV + "backgrounds/castle_gargoyle.png", Vector2(620, 304), false, Color(1.5, 1.5, 1.55))
	_sprite(props, "LampWallB", ENV + "backgrounds/castle_lamp_wall.png", Vector2(900, 304), false, Color(1.5, 1.5, 1.55))
	_sprite(props, "GalleryWindow", ENV + "architecture/church_window_candle.png", Vector2(880, 120))
	_sprite(props, "Stairs", ENV + "backgrounds/castle_hall_stairs.png", Vector2(780, 304), false, Color(1.4, 1.4, 1.45))
	for i in 3:
		_sprite(props, "Chain%d" % i, ENV + "architecture/castle_chain.png", Vector2(330 + i * 170, 96))

	var it := r.get_node("Objects/Interactables")
	_interactable(it, "Chest", "res://scripts/objects/chest.gd", Vector2(300, 304), TEMP + "chest_closed.png")
	it.get_node("Chest").set(&"open_texture", load(TEMP + "chest_open.png"))
	_lantern(it, "Lantern", Vector2(560, 304))
	_interactable(it, "Manuscript", "res://scripts/objects/manuscript.gd", Vector2(820, 144), TEMP + "manuscript.png", "Записка привратника")
	# дверь в лабораторию: в закрытом состоянии держит проход, открытая включает выход
	var door := _interactable(it, "WoodenDoor", "res://scripts/objects/door.gd", Vector2(1096, 144), ENV + "architecture/castle_door.png")
	door.set(&"display_name", "Деревянная дверь")
	door.set(&"closed_texture", load(ENV + "architecture/castle_door.png"))
	(door.get_node("CollisionShape2D") as CollisionShape2D).shape.size = Vector2(56, 64)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	_add(door, body, "Body")
	_rect_shape(body, Vector2(12, 64), Vector2(4, -32))
	door.set(&"body", body)

	var lighting := r.get_node("Lighting")
	_light(lighting, "LampA", Vector2(200, 230), WARM, 1.0, 1.0, true)
	_light(lighting, "LampB", Vector2(900, 230), WARM, 1.0, 1.0, true)
	_light(lighting, "GalleryCandle", Vector2(880, 92), CANDLE, 0.9, 0.7, true)
	_light(lighting, "ColdShaft", Vector2(420, 60), MOON, 0.45, 2.2)

	var fx := r.get_node("AtmosphericEffects")
	_fog(fx, "Dust", Rect2(-40, 250, W * T + 80, 60), 0.16, Color(0.55, 0.58, 0.66))

	var fg := r.get_node("Foreground") as Parallax2D
	for i in 3:
		_foreground(fg, "Column%d" % i, ENV + "foregrounds/church_column.png", Vector2(260 + i * 460, 370), Color(0.22, 0.22, 0.28))

	var door_exit := _exit(r, "ToChamber", Rect2(1120, 80, 48, 64), ROOM_04, "from_passage")
	door.set(&"linked_exit", door_exit)
	_exit(r, "ToShore", Rect2(-20, 240, 24, 64), ROOM_01, "from_passage")
	_exit(r, "ToCavern", Rect2(W * T - 4, 240, 24, 64), ROOM_03, "from_passage")
	_entrance(r, "from_shore", Vector2(48, 304), 1.0, true)
	_entrance(r, "from_cavern", Vector2(W * T - 48, 304), -1.0)
	_entrance(r, "from_chamber", Vector2(1056, 144), -1.0)
	return r


# ================================================================ КОМНАТА 03: МЕФИРИТОВАЯ ПЕЩЕРА

func _build_room_03() -> Node:
	var W := 52
	var H := 20
	var r := _room("room_03_mephirite_cavern", "Мефиритовая пещера", Vector2i(W, H), Color(0.42, 0.52, 0.58))
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 2)
	_fill(g, 8, 3, 12, 3)
	_fill(g, 26, 3, 33, 4)
	_fill(g, 40, 3, 43, 3)
	_fill(g, 0, 3, 1, 12)           # левая стена, проход — ряды 13–16
	_fill(g, 0, 17, W - 1, H - 1)
	_fill(g, 20, 17, 28, 18, ".")   # подземное озерцо
	_fill(g, 14, 15, 16, 16)
	_fill(g, 36, 13, W - 1, 16)     # верхний уступ с жилой
	_fill(g, 49, 3, W - 1, 12)
	_fill(g, 31, 15, 34, 15, "=")
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CAVE)

	var bg := r.get_node("ParallaxBackground")
	var far := bg.get_node("FarLayer") as Parallax2D
	far.repeat_size = Vector2(192, 0)
	_strip(far, "Depths", ENV + "backgrounds/cave_far.png", Vector2(0, 0), 192 * 5)
	var mid := bg.get_node("MidLayer") as Parallax2D
	mid.repeat_size = Vector2(512, 0)
	_strip(mid, "BackWalls", ENV + "backgrounds/cave_back_walls.png", Vector2(0, 16), 512 * 3, Color(0.8, 0.85, 0.85))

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
	_mineral(res, "MephiriteDepositA", Vector2(294, 272), true)
	_mineral(res, "MephiriteDepositB", Vector2(700, 208), true)

	var lighting := r.get_node("Lighting")
	_light(lighting, "PoolGlow", Vector2(390, 290), AETHER, 0.6, 1.4)
	_light(lighting, "LedgeGlow", Vector2(700, 190), AETHER, 0.7, 1.6)
	_light(lighting, "Torch", Vector2(120, 220), WARM, 0.8, 0.9, true)

	var fx := r.get_node("AtmosphericEffects")
	_fog(fx, "Mist", Rect2(-40, 240, W * T + 80, 64), 0.22, Color(0.45, 0.75, 0.75))

	_exit(r, "ToPassage", Rect2(-20, 208, 24, 64), ROOM_02, "from_cavern")
	_entrance(r, "from_passage", Vector2(48, 272), 1.0, true)
	return r


# ================================================================ КОМНАТА 04: АЛХИМИЧЕСКАЯ КОМНАТА

func _build_room_04() -> Node:
	var W := 28
	var H := 15
	var r := _room("room_04_alchemical_chamber", "Алхимическая комната", Vector2i(W, H), Color(0.46, 0.43, 0.50))
	r.set(&"fixed_camera", true)
	var g := _grid(W, H)
	_fill(g, 0, 0, W - 1, 1)
	_fill(g, 0, 12, W - 1, H - 1)
	_fill(g, 0, 2, 1, 7)            # проём к галерее — ряды 8–11
	_fill(g, 26, 2, W - 1, 11)
	_paint(r.get_node("TerrainTileMap"), r.get_node("OneWayPlatforms"), g, SRC_CASTLE)
	var btm := r.get_node("BackgroundTileMap") as TileMapLayer
	for y in range(2, 12):
		for x in range(2, 26):
			btm.set_cell(Vector2i(x, y), SRC_CASTLE, Vector2i(x % 8, 4 + y % 2))

	var props := r.get_node("BackgroundProps")
	_sprite(props, "Niche", ENV + "backgrounds/church_niche.png", Vector2(86, 192))
	_sprite(props, "Window", ENV + "backgrounds/church_window.png", Vector2(224, 192))
	_sprite(props, "SkullColumn", ENV + "backgrounds/church_skull_column.png", Vector2(370, 192), false, Color(0.85, 0.85, 0.9))
	_sprite(props, "Altar", ENV + "backgrounds/church_altar.png", Vector2(224, 194))
	_sprite(props, "CandleL", ENV + "architecture/church_window_candle.png", Vector2(140, 150))
	_sprite(props, "CandleR", ENV + "architecture/church_window_candle.png", Vector2(310, 150))
	_sprite(props, "Balustrade", ENV + "props/church_balustrade.png", Vector2(398, 194))

	var it := r.get_node("Objects/Interactables")
	_interactable(it, "Manuscript", "res://scripts/objects/manuscript.gd", Vector2(176, 192), TEMP + "manuscript.png", "Лабораторный журнал")
	var holder := _node2d(it, "AlchemyArtifact", Vector2(262, 192))  # прячется целиком после подбора
	_interactable(holder, "Pickup", "res://scripts/objects/alchemy_tool_pickup.gd", Vector2.ZERO, TEMP + "alchemy_tool.png")
	_light(holder, "Glow", Vector2(0, -8), AETHER, 0.6, 0.35).set_script(load("res://scripts/levels/mineral_glow.gd"))
	_interactable(it, "Chest", "res://scripts/objects/chest.gd", Vector2(330, 192), TEMP + "chest_closed.png")
	it.get_node("Chest").set(&"open_texture", load(TEMP + "chest_open.png"))

	var lighting := r.get_node("Lighting")
	_light(lighting, "CandleLeft", Vector2(140, 118), CANDLE, 1.0, 0.8, true)
	_light(lighting, "CandleRight", Vector2(310, 118), CANDLE, 1.0, 0.8, true)
	_light(lighting, "WindowCold", Vector2(224, 70), MOON, 0.5, 1.3)

	var fx := r.get_node("AtmosphericEffects")
	_fog(fx, "Haze", Rect2(0, 140, W * T, 60), 0.12, Color(0.7, 0.62, 0.55))

	_exit(r, "ToPassage", Rect2(-20, 128, 24, 64), ROOM_02, "from_chamber")
	_entrance(r, "from_passage", Vector2(56, 192), 1.0, true)
	return r
