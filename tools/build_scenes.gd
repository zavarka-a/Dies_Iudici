extends SceneTree
## Генерирует базовые сцены этапа 01: scenes/main.tscn и scenes/sandbox/gothic_sandbox.tscn,
## а также PNG-образец палитры. Запуск:
##   godot --headless --path . --script res://tools/build_scenes.gd
## ВНИМАНИЕ: перезаписывает эти две сцены. После ручной правки сцен в редакторе
## не запускайте скрипт повторно (или сначала перенесите правки сюда).

const P := preload("res://scripts/core/gothic_palette.gd")
const WORLD := Vector2i(640, 360)


func _initialize() -> void:
	var ok := true
	ok = _save_palette_png() and ok
	ok = _save(_build_sandbox(), "res://scenes/sandbox/gothic_sandbox.tscn") and ok
	ok = _save(_build_player(), "res://scenes/player/player.tscn") and ok
	ok = _save(_build_player_sandbox(), "res://scenes/sandbox/player_sandbox.tscn") and ok
	ok = _save(_build_main(), "res://scenes/main.tscn") and ok
	print("BUILD ", "OK" if ok else "FAILED")
	quit(0 if ok else 1)


func _save(root: Node, path: String) -> bool:
	_own(root, root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err == OK:
		err = ResourceSaver.save(ps, path)
	print("saved ", path, " -> ", err)
	root.free()
	return err == OK


func _own(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_own(c, owner_node)


func _add(parent: Node, node: Node, name: String) -> Node:
	node.name = name
	parent.add_child(node)
	return node


func _full_rect(parent: Node, name: String) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return _add(parent, c, name)


# ================================================================ MAIN

func _build_main() -> Node:
	var main := Node.new()
	main.name = "Main"
	main.set_script(load("res://scripts/core/main.gd"))
	main.set("start_level", load("res://scenes/sandbox/player_sandbox.tscn"))
	main.set("player_scene", load("res://scenes/player/player.tscn"))

	var svc := SubViewportContainer.new()
	svc.stretch = false
	svc.size = Vector2(WORLD)
	svc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	svc.process_mode = Node.PROCESS_MODE_PAUSABLE
	_add(main, svc, "WorldViewportContainer")

	var vp := SubViewport.new()
	vp.size = WORLD
	vp.snap_2d_transforms_to_pixel = true
	vp.snap_2d_vertices_to_pixel = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_add(svc, vp, "WorldViewport")

	var world := _add(vp, Node2D.new(), "World")
	world.y_sort_enabled = true  # уровень и герой сортируются по Y вместе
	for n in ["LevelContainer", "PlayerContainer", "Environment", "Lighting"]:
		var c := Node2D.new()
		c.y_sort_enabled = true
		_add(world, c, n)

	var post := CanvasLayer.new()
	post.layer = 10
	_add(vp, post, "PostProcessing")
	var dither := ColorRect.new()
	dither.size = Vector2(WORLD)
	dither.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/dithering/ordered_dithering.gdshader")
	mat.set_shader_parameter("dither_enabled", true)
	mat.set_shader_parameter("dither_strength", 1.0)
	mat.set_shader_parameter("matrix_size", 4)
	mat.set_shader_parameter("color_levels", 12.0)  # этап 02: 8 давало шум по всему полу
	mat.set_shader_parameter("pixel_size", 1.0)
	dither.material = mat
	_add(post, dither, "DitherRect")

	var ui := CanvasLayer.new()
	ui.layer = 10
	_add(main, ui, "GameUILayer")
	for n in ["HUD", "Notifications", "MenuContainer"]:
		_full_rect(ui, n)
	ui.get_node("HUD").set_script(load("res://scripts/ui/game_hud.gd"))

	var dl := CanvasLayer.new()
	dl.layer = 20
	dl.visible = false
	_add(main, dl, "DialogueLayer")
	for n in ["BackgroundContainer", "PortraitContainer", "DialogueBoxContainer", "ChoicesContainer"]:
		_full_rect(dl, n)

	var tl := CanvasLayer.new()
	tl.layer = 30
	_add(main, tl, "TransitionLayer")
	var fade := ColorRect.new()
	fade.color = Color(P.DEEP_DARK, 0.0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(tl, fade, "Fade")
	return main


# ================================================================ SANDBOX

func _poly(parent: Node, name: String, pts: PackedVector2Array, color: Color, unshaded := false) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = pts
	p.color = color
	if unshaded:
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		p.material = m
	return _add(parent, p, name)


func _rect_pts(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


func _occluder(parent: Node, pts: PackedVector2Array) -> void:
	var o := LightOccluder2D.new()
	var op := OccluderPolygon2D.new()
	op.polygon = pts
	o.occluder = op
	_add(parent, o, "Occluder")


func _wall(parent: Node, name: String, r: Rect2) -> void:
	var w := _add(parent, Node2D.new(), name)
	_poly(w, "Body", _rect_pts(r), P.COLD_STONE)
	_poly(w, "LitEdge", _rect_pts(Rect2(r.position, Vector2(r.size.x, 2))), P.LIT_STONE, true)
	_occluder(w, _rect_pts(r))


func _light_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t


func _light(parent: Node, name: String, pos: Vector2, color: Color, energy: float, scale: float, shadows: bool) -> PointLight2D:
	var l := PointLight2D.new()
	l.position = pos
	l.color = color
	l.energy = energy
	l.texture = _light_texture()
	l.texture_scale = scale
	l.shadow_enabled = shadows
	l.shadow_filter = Light2D.SHADOW_FILTER_NONE
	return _add(parent, l, name)


## Готическая стрельчатая арка: рамка вокруг заострённого проёма.
func _arch_pts(base: Vector2, width: float, post_h: float, thick: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := 8
	var half := width * 0.5
	var ih := half - thick
	# внешний контур: левая пята → вершина → правая пята
	pts.append(base + Vector2(-half, 0))
	for i in steps + 1:
		pts.append(base + _ogive(-1, float(i) / steps, half, post_h))
	for i in range(steps - 1, -1, -1):
		pts.append(base + _ogive(1, float(i) / steps, half, post_h))
	pts.append(base + Vector2(half, 0))
	# внутренний контур (проём) в обратную сторону
	pts.append(base + Vector2(ih, 0))
	for i in steps + 1:
		pts.append(base + _ogive(1, float(i) / steps, ih, post_h))
	for i in range(steps - 1, -1, -1):
		pts.append(base + _ogive(-1, float(i) / steps, ih, post_h))
	pts.append(base + Vector2(-ih, 0))
	return pts


## Точка на стрельчатой дуге: side = -1 левая половина, +1 правая; t от 0 (пята) до 1 (вершина).
func _ogive(side: int, t: float, half: float, post_h: float) -> Vector2:
	var x := side * half * (1.0 - t * t)
	var y := -post_h - half * 1.3 * sin(t * PI * 0.5)
	return Vector2(x, y).round()


func _build_sandbox() -> Node:
	var s := Node2D.new()
	s.name = "GothicSandbox"
	s.set_script(load("res://scripts/levels/gothic_sandbox.gd"))
	s.process_mode = Node.PROCESS_MODE_ALWAYS  # отладочные клавиши работают и на паузе

	var cm := CanvasModulate.new()
	cm.color = Color(0.30, 0.30, 0.36)
	_add(s, cm, "Darkness")

	var floor := Node2D.new()
	floor.set_script(load("res://scripts/levels/debug_floor.gd"))
	_add(s, floor, "Floor")

	var walls := _add(s, Node2D.new(), "Walls")
	_wall(walls, "Top", Rect2(0, 0, 1280, 64))
	_wall(walls, "Bottom", Rect2(0, 672, 1280, 32))
	_wall(walls, "Left", Rect2(0, 64, 32, 608))
	_wall(walls, "Right", Rect2(1248, 64, 32, 608))
	_wall(walls, "InnerA", Rect2(416, 240, 32, 128))
	_wall(walls, "InnerB", Rect2(736, 256, 128, 32))

	var arch := _add(s, Node2D.new(), "Architecture")
	for i in 3:
		var pos: Vector2 = [Vector2(480, 480), Vector2(800, 480), Vector2(1040, 320)][i]
		var pillar := _add(arch, Node2D.new(), "Pillar%d" % (i + 1))
		pillar.position = pos
		var r := Rect2(-12, -40, 24, 40)
		_poly(pillar, "Shaft", _rect_pts(r), P.COLD_STONE)
		_poly(pillar, "Capital", _rect_pts(Rect2(-16, -44, 32, 6)), P.LIT_STONE)
		_poly(pillar, "Base", _rect_pts(Rect2(-16, -4, 32, 6)), P.HALF_SHADOW)
		_occluder(pillar, _rect_pts(r))
	var ga := _add(arch, Node2D.new(), "GothicArch")
	ga.position = Vector2(640, 336)
	var arch_pts := _arch_pts(Vector2.ZERO, 96, 48, 12)
	_poly(ga, "Frame", arch_pts, P.LIT_STONE)
	_occluder(ga, arch_pts)

	var lighting := _add(s, Node2D.new(), "Lighting")
	_light(lighting, "WarmLight", Vector2(360, 300), Color(1.0, 0.72, 0.42), 1.4, 1.6, true)
	_light(lighting, "ColdLight", Vector2(920, 380), Color(0.55, 0.66, 0.95), 1.0, 1.3, true)

	var mineral := _add(s, Node2D.new(), "Mineral")
	mineral.position = Vector2(600, 450)
	_poly(mineral, "Crystal", PackedVector2Array([
		Vector2(0, -14), Vector2(6, -4), Vector2(4, 6), Vector2(-3, 7), Vector2(-7, -2),
	]), P.AETHER, true)
	_poly(mineral, "Facet", PackedVector2Array([Vector2(0, -14), Vector2(6, -4), Vector2(1, -2)]), P.PARCHMENT, true)
	var glow := _light(mineral, "Glow", Vector2.ZERO, P.AETHER, 1.1, 0.7, false)
	glow.set_script(load("res://scripts/levels/mineral_glow.gd"))
	glow.process_mode = Node.PROCESS_MODE_PAUSABLE

	_poly(s, "DeepShadow", _rect_pts(Rect2(336, 504, 144, 72)), Color(P.DEEP_DARK, 0.75))

	var sw := _add(s, Node2D.new(), "PaletteSwatches")
	sw.position = Vector2(712, 512)
	for i in P.ALL.size():
		_poly(sw, "Swatch%d" % (i + 1), _rect_pts(Rect2(i * 28, 0, 24, 24)), P.ALL[i], true)
	var grad := Gradient.new()
	grad.set_color(0, P.DEEP_DARK)
	grad.set_color(1, P.PARCHMENT)
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 224
	gt.height = 12
	var strip := Sprite2D.new()
	strip.texture = gt
	strip.centered = false
	strip.position = Vector2(0, 30)
	var um := CanvasItemMaterial.new()
	um.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	strip.material = um
	_add(sw, strip, "HalftoneStrip")
	var grad2 := Gradient.new()
	grad2.set_color(0, P.HALF_SHADOW)
	grad2.set_color(1, P.AETHER)
	var gt2 := GradientTexture2D.new()
	gt2.gradient = grad2
	gt2.width = 224
	gt2.height = 12
	var strip2 := strip.duplicate()
	strip2.texture = gt2
	strip2.position = Vector2(0, 46)
	_add(sw, strip2, "AetherStrip")

	var spawn := Marker2D.new()
	spawn.position = Vector2(640, 400)
	_add(s, spawn, "PlayerSpawn")

	var probe := Node2D.new()
	probe.position = spawn.position
	probe.set_script(load("res://scripts/levels/camera_probe.gd"))
	probe.process_mode = Node.PROCESS_MODE_PAUSABLE
	_add(s, probe, "CameraProbe")

	var cam := Camera2D.new()
	cam.set_script(load("res://scripts/core/game_camera.gd"))
	cam.position = spawn.position
	cam.process_mode = Node.PROCESS_MODE_PAUSABLE
	_add(s, cam, "GameCamera")
	cam.set("target", probe)
	return s


# ================================================================ PLAYER (этап 02)

const SHEET := "res://assets/characters/player/player_sheet_temp.png"
const SHEET_META := "res://assets/characters/player/player_sheet_temp.json"
const ENV := "res://assets/environment/sandbox/"


func _sprite_frames() -> SpriteFrames:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SHEET_META))
	var tex: Texture2D = load(SHEET)
	var fw: int = meta.frame[0]
	var fh: int = meta.frame[1]
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	for r in meta.rows:
		var name := "%s_%s" % [r.anim, r.dir]
		sf.add_animation(name)
		sf.set_animation_speed(name, r.fps)
		sf.set_animation_loop(name, r.loop)
		for i in int(r.frames):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * fw, int(r.row) * fh, fw, fh)
			sf.add_frame(name, at)
	return sf


func _radial(w: int, h: int, inner: Color, outer: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, inner)
	g.set_color(1, outer)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = w
	t.height = h
	return t


func _build_player() -> Node:
	var p := CharacterBody2D.new()
	p.name = "Player"
	p.set_script(load("res://scripts/player/player_controller.gd"))
	p.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING  # top-down: без «пола» и гравитации
	p.collision_layer = 1 << 1   # 2: Player
	p.collision_mask = 1         # 1: World

	var vr := _add(p, Node2D.new(), "VisualRoot")
	var shadow := Sprite2D.new()
	shadow.texture = _radial(22, 8, Color(P.ABYSS_BLACK, 0.55), Color(P.ABYSS_BLACK, 0.0))
	shadow.position = Vector2(0, -1)
	_add(vr, shadow, "Shadow")
	var spr := AnimatedSprite2D.new()
	spr.set_script(load("res://scripts/player/player_animation.gd"))
	spr.sprite_frames = _sprite_frames()
	spr.animation = &"idle_down"
	spr.offset = Vector2(0, -28)  # ноги кадра (32, 60) совпадают с началом координат героя
	_add(vr, spr, "AnimatedSprite2D")

	var col := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 4
	cap.height = 16
	col.shape = cap
	col.rotation = PI / 2  # горизонтальная капсула у ног: скругления не цепляются за углы
	col.position = Vector2(0, -3)
	_add(p, col, "CollisionShape2D")

	var ia := Area2D.new()
	ia.set_script(load("res://scripts/player/player_interaction.gd"))
	_add(p, ia, "InteractionArea")
	var ic := CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = 22
	ic.shape = circ
	ic.position = Vector2(0, -8)
	_add(ia, ic, "CollisionShape2D")

	var comps := _add(p, Node.new(), "Components")
	for pair in [["PlayerStats", "player_stats"], ["PlayerStateMachine", "player_state_machine"], ["PlayerMovement", "player_movement"]]:
		var n := Node.new()
		n.set_script(load("res://scripts/player/%s.gd" % pair[1]))
		_add(comps, n, pair[0])

	var markers := _add(p, Node2D.new(), "Markers")
	var so := Marker2D.new()
	so.position = Vector2(0, -26)
	_add(markers, so, "SpellOrigin")
	var io := Marker2D.new()
	io.position = Vector2(0, 6)
	_add(markers, io, "InteractionOrigin")

	var ap := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	var a := Animation.new()
	a.length = 0.3
	var tr := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(tr, "VisualRoot:modulate")
	a.track_insert_key(tr, 0.0, Color(1.6, 0.7, 0.7))
	a.track_insert_key(tr, 0.3, Color.WHITE)
	lib.add_animation(&"hurt_flash", a)
	ap.add_animation_library(&"", lib)
	_add(p, ap, "AnimationPlayer")
	return p


# ================================================================ PLAYER SANDBOX

func _tex(n: String) -> Texture2D:
	return load(ENV + n + ".png")


func _tiled(parent: Node, name: String, tex: Texture2D, rect: Rect2, z := -10) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = rect.position
	s.region_enabled = true
	s.region_rect = Rect2(Vector2.ZERO, rect.size)
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.z_index = z
	return _add(parent, s, name)


## Препятствие: узел в точке основания (для Y-sort), спрайт выше, коллизия у основания.
func _prop(parent: Node, name: String, tex: Texture2D, base: Vector2, foot: Vector2, solid := true, occlude := false) -> Node2D:
	var n: Node2D
	if solid:
		n = StaticBody2D.new()
		n.collision_layer = 1
		n.collision_mask = 0
	else:
		n = Node2D.new()
	n.position = base
	_add(parent, n, name)
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height()).round()
	_add(n, s, "Sprite2D")
	if solid:
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = foot
		cs.shape = rs
		cs.position = Vector2(0, -foot.y / 2)
		_add(n, cs, "CollisionShape2D")
	if occlude:
		_occluder(n, _rect_pts(Rect2(-foot.x / 2, -foot.y, foot.x, foot.y)))
	return n


func _wall_segment(parent: Node, name: String, x0: float, x1: float, base_y: float) -> void:
	var n := StaticBody2D.new()
	n.collision_layer = 1
	n.position = Vector2(x0, base_y)
	_add(parent, n, name)
	_tiled(n, "Face", _tex("wall_face"), Rect2(0, -48, x1 - x0, 48), 0)
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(x1 - x0, 20)
	cs.shape = rs
	cs.position = Vector2((x1 - x0) / 2, -10)
	_add(n, cs, "CollisionShape2D")
	_occluder(n, _rect_pts(Rect2(0, -20, x1 - x0, 20)))


func _interact_area(parent: Node, script: String, radius := 22.0, offset := Vector2(0, -10)) -> Area2D:
	var a := Area2D.new()
	a.set_script(load("res://scripts/objects/%s.gd" % script))
	_add(parent, a, "Interactable")
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	cs.shape = c
	cs.position = offset
	_add(a, cs, "CollisionShape2D")
	return a


func _build_player_sandbox() -> Node:
	var s := Node2D.new()
	s.name = "PlayerSandbox"
	s.set_script(load("res://scripts/levels/player_sandbox.gd"))
	s.y_sort_enabled = true
	s.process_mode = Node.PROCESS_MODE_ALWAYS

	var cm := CanvasModulate.new()
	cm.color = Color(0.40, 0.46, 0.52)  # холодный рассеянный свет
	_add(s, cm, "ColdAmbient")

	var ground := _add(s, Node2D.new(), "Ground")
	_tiled(ground, "StoneFloor", _tex("stone_floor"), Rect2(0, 0, 960, 640))
	_tiled(ground, "WetGround", _tex("wet_ground"), Rect2(96, 432, 192, 128), -9)
	var water := _tiled(ground, "Water", _tex("water_0"), Rect2(640, 480, 256, 96), -9)
	water.set_script(load("res://scripts/levels/water_anim.gd"))
	var wf: Array[Texture2D] = [_tex("water_0"), _tex("water_1"), _tex("water_2"), _tex("water_3")]
	water.set("frames", wf)
	var mist := Polygon2D.new()
	mist.polygon = _rect_pts(Rect2(632, 468, 272, 40))
	mist.color = Color(P.MIST_BLUE, 0.16)
	mist.z_index = -8
	_add(ground, mist, "Mist")
	_poly(ground, "DeepShadow", _rect_pts(Rect2(0, 560, 288, 80)), Color(P.ABYSS_BLACK, 0.55)).z_index = -8
	var wb := StaticBody2D.new()
	wb.collision_layer = 1
	_add(ground, wb, "WaterBody")
	var wcs := CollisionShape2D.new()
	var wrs := RectangleShape2D.new()
	wrs.size = Vector2(256, 88)
	wcs.shape = wrs
	wcs.position = Vector2(768, 528)
	_add(wb, wcs, "CollisionShape2D")

	var objs := _add(s, Node2D.new(), "Objects")
	objs.y_sort_enabled = true
	# стены: внешняя северная и внутренняя с аркой (x 288–320) и дверью (x 640–672)
	_wall_segment(objs, "WallNorth", 0, 960, 48)
	_wall_segment(objs, "WallInnerA", 0, 288, 256)
	_wall_segment(objs, "WallInnerB", 320, 640, 256)
	_wall_segment(objs, "WallInnerC", 672, 960, 256)
	for side in [["WallWest", -16], ["WallEast", 960]]:
		var b := StaticBody2D.new()
		b.collision_layer = 1
		_add(objs, b, side[0])
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = Vector2(16, 640)
		cs.shape = rs
		cs.position = Vector2(side[1] + 8, 320)
		_add(b, cs, "CollisionShape2D")
	var south := StaticBody2D.new()
	south.collision_layer = 1
	_add(objs, south, "WallSouth")
	var scs := CollisionShape2D.new()
	var srs := RectangleShape2D.new()
	srs.size = Vector2(960, 16)
	scs.shape = srs
	scs.position = Vector2(480, 648)
	_add(south, scs, "CollisionShape2D")

	_prop(objs, "GothicArch", _tex("gothic_arch"), Vector2(304, 257), Vector2.ZERO, false)
	var door := _prop(objs, "Door", _tex("door_closed"), Vector2(656, 256), Vector2(32, 12))
	var di := _interact_area(door, "door", 24, Vector2(0, -6))
	di.set("body", door)
	di.set("sprite", door.get_node("Sprite2D"))
	di.set("closed_texture", _tex("door_closed"))
	di.set("open_texture", _tex("door_open"))

	_prop(objs, "PillarA", _tex("pillar"), Vector2(160, 400), Vector2(18, 8), true, true)
	_prop(objs, "PillarB", _tex("pillar"), Vector2(480, 430), Vector2(18, 8), true, true)
	_prop(objs, "SupportA", _tex("wood_support"), Vector2(544, 170), Vector2(8, 6), true, true)
	_prop(objs, "SupportB", _tex("wood_support"), Vector2(800, 170), Vector2(8, 6), true, true)
	_prop(objs, "Crate", _tex("crate"), Vector2(232, 488), Vector2(26, 12), true, true)
	var chest := _prop(objs, "Chest", _tex("chest_closed"), Vector2(880, 140), Vector2(26, 10))
	var ci := _interact_area(chest, "chest")
	ci.set("sprite", chest.get_node("Sprite2D"))
	ci.set("open_texture", _tex("chest_open"))
	var ms := _prop(objs, "Manuscript", _tex("manuscript"), Vector2(112, 330), Vector2(12, 6))
	_interact_area(ms, "manuscript")
	var mineral := _prop(objs, "Mephirite", _tex("mephirite"), Vector2(600, 470), Vector2(18, 8))
	_interact_area(mineral, "mineral_deposit")
	var glow := _light(mineral, "Glow", Vector2(0, -14), P.AETHER, 0.9, 0.55, false)
	glow.set_script(load("res://scripts/levels/mineral_glow.gd"))
	glow.set("base_energy", 0.9)
	glow.set("pulse", 0.18)
	var tool := _prop(objs, "AlchemyTool", _tex("alchemy_tool"), Vector2(400, 200), Vector2.ZERO, false)
	_interact_area(tool, "alchemy_tool_pickup", 18, Vector2(0, -6))
	var lantern := _prop(objs, "Lantern", _tex("lantern"), Vector2(400, 360), Vector2(6, 4), true)
	var warm := _light(lantern, "WarmLight", Vector2(0, -34), Color(1.0, 0.70, 0.40), 1.3, 1.5, true)
	warm.set_script(load("res://scripts/levels/mineral_glow.gd"))
	warm.set("base_energy", 1.3)
	warm.set("pulse", 0.06)
	warm.set("period", 0.45)
	var moon := _light(s, "MoonFill", Vector2(820, 90), P.MOONLIGHT, 0.55, 5.0, false)
	moon.z_index = 0

	var spawn := Marker2D.new()
	spawn.position = Vector2(480, 330)
	_add(s, spawn, "PlayerSpawn")
	var cam := Camera2D.new()
	cam.set_script(load("res://scripts/core/game_camera.gd"))
	cam.position = spawn.position
	cam.process_mode = Node.PROCESS_MODE_PAUSABLE
	_add(s, cam, "GameCamera")
	return s


# ================================================================ PALETTE

func _save_palette_png() -> bool:
	var img := Image.create(P.ALL.size() * 16, 16, false, Image.FORMAT_RGB8)
	for i in P.ALL.size():
		img.fill_rect(Rect2i(i * 16, 0, 16, 16), P.ALL[i])
	var err := img.save_png("res://assets/palettes/dies_iudici_palette.png")
	print("saved palette png -> ", err)
	return err == OK
