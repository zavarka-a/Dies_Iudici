extends SceneTree
## Генерирует scenes/main.tscn, scenes/sandbox/gothic_sandbox.tscn (этап 01) и PNG палитры.
## Герой и комнаты этапа 02 строит tools/build_side.gd — запускайте его ПЕРВЫМ:
##   godot --headless --path . --script res://tools/build_side.gd
##   godot --headless --path . --script res://tools/build_scenes.gd
## ВНИМАНИЕ: перезаписывает эти две сцены. После ручной правки сцен в редакторе
## не запускайте скрипт повторно (или сначала перенесите правки сюда).

const P := preload("res://scripts/core/gothic_palette.gd")
const WORLD := Vector2i(426, 240)  # этап 02: вид сбоку, см. main.gd


func _initialize() -> void:
	var ok := true
	ok = _save_palette_png() and ok
	ok = _save(_build_sandbox(), "res://scenes/sandbox/gothic_sandbox.tscn") and ok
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
	main.set("start_level", load("res://scenes/levels/level_01/room_01_moonlit_shore.tscn"))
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

	# вид сбоку: порядок отрисовки задают z_index слоёв комнаты, Y-сортировка не нужна
	var world := _add(vp, Node2D.new(), "World")
	for n in ["LevelContainer", "PlayerContainer", "Environment", "Lighting"]:
		_add(world, Node2D.new(), n)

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

	var rm := Node.new()
	rm.set_script(load("res://scripts/core/room_manager.gd"))
	_add(main, rm, "RoomManager")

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


# ================================================================ PALETTE

func _save_palette_png() -> bool:
	var img := Image.create(P.ALL.size() * 16, 16, false, Image.FORMAT_RGB8)
	for i in P.ALL.size():
		img.fill_rect(Rect2i(i * 16, 0, 16, 16), P.ALL[i])
	var err := img.save_png("res://assets/palettes/dies_iudici_palette.png")
	print("saved palette png -> ", err)
	return err == OK
