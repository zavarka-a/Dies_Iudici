extends CanvasLayer
## Вступление уровня (CutsceneManager, этап 05): повествование картинками, как в иллюстрированной
## книге. Пять слайдов из настоящих локаций игры (фоны, свет, вода и туман комнат) плюс кодовые
## эффекты: параллакс-панорама, медленный зум, дым, пыль, мерцание огня, тени, плавные смены
## и текст. Первый слайд анимирован сильнее всех. Длительность ~50 с. Пропуск — Esc / Enter / Ctrl.
## Сюжетные тайны (незнакомец, судьба родителей) здесь не раскрываются.

signal finished

const P := preload("res://scripts/core/gothic_palette.gd")
const UI_FONT := "res://assets/fonts/DiesIudiciPixel-Regular.ttf"
const WORLD := Vector2i(426, 240)
const KEEP := ["ParallaxBackground", "BackgroundTileMap", "BackgroundProps", "TerrainTileMap",
	"OneWayPlatforms", "Objects/Decorations", "Lighting", "AtmosphericEffects", "Foreground", "Water"]
## [комната или особый слайд, текст, секунды]
const SLIDES := [
	["res://scenes/levels/level_01/room_01_shore.tscn",
		"Третье лето в долине стоит жар, которого не лечат ни травы, ни молитвы.\nЛюди шепчутся о море и о свете из старых шахт.", 11.0],
	["hero",
		"Он возвращался домой после долгой дороги.\nВ котомке — немного хлеба, старый кинжал и обещание вернуться до зимы.", 10.0],
	["res://scenes/levels/level_01/room_10_forest.tscn",
		"Перевал через гору перекрыл дозор. Путь в деревню остался один —\nстарый ход под скалой, который местные обходят стороной.", 10.0],
	["magic",
		"Говорят, древние читали мир, как книгу.\nЕго законы записаны шифром — и тот, кто прочтёт строку, сможет её произнести.", 10.0],
	["res://scenes/levels/level_01/room_02_entrance.tscn",
		"Своды старше любого дома в округе.\nЗа ними — Dies Mortis, забытая дорога.", 9.0],
]

var _vp: SubViewport
var _box: SubViewportContainer
var _world: Node2D
var _cam: Camera2D
var _text: Label
var _fade: ColorRect
var _vignette: TextureRect
var _skip_hint: Label
var _skipped := false
var _font: Font


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.change_state(GameState.State.CUTSCENE)
	if ResourceLoader.exists(UI_FONT):
		_font = load(UI_FONT)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.01, 0.015)
	bg.size = Vector2(1280, 720)
	add_child(bg)
	_box = SubViewportContainer.new()
	_box.stretch = true
	_box.stretch_shrink = 3
	_box.size = Vector2(WORLD * 3)
	_box.position = Vector2(1, 0)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_vp = SubViewport.new()
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_vp.snap_2d_transforms_to_pixel = true
	_box.add_child(_vp)
	# виньетка-тень по краям кадра
	_vignette = TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.0))
	g.set_color(1, Color(0, 0, 0, 0.85))
	g.add_point(0.55, Color(0, 0, 0, 0.0))
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 0.5)
	gt.width = 256
	gt.height = 144
	_vignette.texture = gt
	_vignette.size = Vector2(1280, 720)
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vignette)
	_text = Label.new()
	_text.position = Vector2(140, 560)
	_text.size = Vector2(1000, 120)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _font:
		_text.add_theme_font_override(&"font", _font)
	_text.add_theme_font_size_override(&"font_size", 27)
	_text.add_theme_color_override(&"font_color", Color(0.93, 0.88, 0.78))
	_text.add_theme_color_override(&"font_outline_color", Color(0.01, 0.01, 0.02))
	_text.add_theme_constant_override(&"outline_size", 9)
	_text.add_theme_constant_override(&"line_spacing", 6)
	_text.modulate.a = 0.0
	add_child(_text)
	_skip_hint = Label.new()
	_skip_hint.text = "Esc / Enter — пропустить"
	_skip_hint.position = Vector2(1060, 684)
	_skip_hint.add_theme_font_size_override(&"font_size", 14)
	_skip_hint.add_theme_color_override(&"font_color", Color(0.73, 0.65, 0.55, 0.5))
	add_child(_skip_hint)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.size = Vector2(1280, 720)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	AudioManager.play_music(&"shore", 2.0)
	_run()


func _input(event: InputEvent) -> void:
	if _skipped:
		return
	var key: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_CTRL]
	if key:
		_skipped = true
		get_viewport().set_input_as_handled()


func _run() -> void:
	for i in SLIDES.size():
		if _skipped:
			break
		var sl: Array = SLIDES[i]
		_build_slide(i, sl[0])
		var tw := create_tween()
		tw.tween_property(_fade, "color:a", 0.0, 1.2)
		_text.text = sl[1]
		var tt := create_tween()
		tt.tween_interval(0.9)
		tt.tween_property(_text, "modulate:a", 1.0, 1.0)
		var dur: float = sl[2]
		var t := 0.0
		while t < dur - 1.2 and not _skipped:
			await get_tree().process_frame
			t += get_process_delta_time()
		var out := create_tween()
		out.set_parallel(true)
		out.tween_property(_text, "modulate:a", 0.0, 0.8)
		out.tween_property(_fade, "color:a", 1.0, 1.1)
		await out.finished
	# переход в игру
	_fade.color.a = 1.0
	_text.modulate.a = 0.0
	if _world:
		_world.queue_free()
	GameState.change_state(GameState.State.GAMEPLAY)
	var main := get_tree().get_first_node_in_group(&"main")
	var room: Node = main.room_manager.current_room if main else null
	if room and room.get(&"music") != &"":
		AudioManager.play_music(room.music, 1.5)
	var tw2 := create_tween()
	tw2.tween_property(_fade, "color:a", 0.0, 1.4)
	_skip_hint.visible = false
	for c in get_children():
		if c != _fade:
			c.visible = false
	await tw2.finished
	finished.emit()
	queue_free()


# ================================================================ слайды

func _build_slide(index: int, what: String) -> void:
	if _world:
		_world.queue_free()
	_world = Node2D.new()
	_vp.add_child(_world)
	_cam = Camera2D.new()
	_world.add_child(_cam)
	match what:
		"hero":
			_slide_hero()
		"magic":
			_slide_magic()
		_:
			_slide_room(what, index == 0)
	_cam.make_current()


## Слайд из настоящей локации: фон, свет, вода и туман комнаты; панорама и медленный зум.
func _slide_room(path: String, rich: bool) -> void:
	var room: Node = load(path).instantiate()
	var bounds := Rect2(0, 0, 1024, 256)
	var cb := room.get_node_or_null(^"CameraBounds") as Control
	if cb:
		bounds = Rect2(cb.position, cb.size)
	for p in KEEP:
		var n := room.get_node_or_null(p)
		if n:
			n.get_parent().remove_child(n)
			n.owner = null
			_world.add_child(n)
	var amb := room.get_node_or_null(^"Lighting/Ambient")
	room.free()
	var y := bounds.end.y - WORLD.y * 0.5
	var x0 := bounds.position.x + WORLD.x * 0.5
	var x1 := minf(bounds.end.x - WORLD.x * 0.5, x0 + (360.0 if rich else 200.0))
	_cam.position = Vector2(x0, y)
	_cam.zoom = Vector2.ONE
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_cam, "position:x", x1, 11.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_cam, "zoom", Vector2(1.12, 1.12) if rich else Vector2(1.06, 1.06), 11.0)
	if amb == null:
		var cm := CanvasModulate.new()
		cm.color = Color(0.6, 0.66, 0.78)
		_world.add_child(cm)
	# дым, пыль, искры — первый слайд богаче остальных
	_world.add_child(_dust(Vector2(x0 + 180, y + 40), 30 if rich else 16, Color(0.75, 0.8, 0.85, 0.5)))
	_world.add_child(_smoke(Vector2(x0 + 260, y + 90), 26 if rich else 12))
	if rich:
		_world.add_child(_embers(Vector2(x0 + 120, y + 100)))
		var fire := PointLight2D.new()
		fire.texture = _light_tex()
		fire.color = Color(1.0, 0.6, 0.3)
		fire.energy = 1.1
		fire.texture_scale = 0.9
		fire.position = Vector2(x0 + 120, y + 96)
		_world.add_child(fire)
		var ft := fire.create_tween().set_loops()   # привязан к свету: гаснет вместе со слайдом
		ft.tween_property(fire, "energy", 0.7, 0.13)
		ft.tween_property(fire, "energy", 1.25, 0.09)
		ft.tween_property(fire, "energy", 0.95, 0.17)


## Герой: силуэт на фоне луны, плащ колышется (те же слои, что в игре), туман, медленный наезд.
func _slide_hero() -> void:
	var sky := ColorRect.new()
	sky.size = Vector2(WORLD.x + 200, WORLD.y + 200)
	sky.position = Vector2(-WORLD.x * 0.5 - 100, -WORLD.y * 0.5 - 100)
	sky.color = Color(0.07, 0.1, 0.14)
	_world.add_child(sky)
	var moon := Sprite2D.new()
	moon.texture = _light_tex()
	moon.scale = Vector2(0.5, 0.5)
	moon.position = Vector2(60, -40)
	moon.modulate = Color(0.75, 0.85, 1.0, 0.9)
	_world.add_child(moon)
	var ground := Polygon2D.new()
	ground.polygon = PackedVector2Array([Vector2(-320, 60), Vector2(-60, 44), Vector2(120, 52), Vector2(320, 40), Vector2(320, 200), Vector2(-320, 200)])
	ground.color = Color(0.03, 0.04, 0.05)
	_world.add_child(ground)
	for layer in ["cloak_traveler", "body_traveler"]:
		var s := AnimatedSprite2D.new()
		s.sprite_frames = load("res://resources/characters/hero_%s.tres" % layer)
		s.offset = Vector2(0, -44)
		s.position = Vector2(-30, 50)
		s.modulate = Color(0.35, 0.4, 0.5)
		s.play(&"idle")
		_world.add_child(s)
	_world.add_child(_dust(Vector2(0, 30), 24, Color(0.7, 0.78, 0.88, 0.45)))
	_world.add_child(_smoke(Vector2(0, 60), 18))
	_cam.position = Vector2(0, 0)
	_cam.zoom = Vector2(1.0, 1.0)
	create_tween().tween_property(_cam, "zoom", Vector2(1.25, 1.25), 10.0).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(_cam, "position", Vector2(-24, 12), 10.0)


## Древняя магия: в темноте всплывают и кружат буквы, складываясь в магический круг.
func _slide_magic() -> void:
	var bg := ColorRect.new()
	bg.size = Vector2(WORLD.x + 200, WORLD.y + 200)
	bg.position = Vector2(-WORLD.x * 0.5 - 100, -WORLD.y * 0.5 - 100)
	bg.color = Color(0.03, 0.03, 0.05)
	_world.add_child(bg)
	var circle := Sprite2D.new()
	circle.texture = load("res://assets/adapted/effects/cast_circle.png")
	circle.modulate = Color(1.0, 0.75, 0.35, 0.0)
	circle.scale = Vector2(2.4, 2.4)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	circle.material = m
	_world.add_child(circle)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(circle, "modulate:a", 0.7, 3.0).set_delay(1.5)
	tw.tween_property(circle, "rotation", TAU * 0.35, 10.0)
	var glyphs := Node2D.new()
	glyphs.set_script(load("res://scripts/ui/intro_glyphs.gd"))
	_world.add_child(glyphs)
	_world.add_child(_dust(Vector2.ZERO, 30, Color(1.0, 0.8, 0.45, 0.6)))
	_cam.position = Vector2.ZERO
	create_tween().tween_property(_cam, "zoom", Vector2(1.15, 1.15), 10.0)


# ================================================================ эффекты

func _light_tex() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


func _dust(pos: Vector2, amount: int, col: Color) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(240, 110)
	p.direction = Vector2(0.4, -1)
	p.spread = 40.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 7.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.6
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.0))
	g.set_color(1, Color(col, 0.0))
	g.add_point(0.4, col)
	p.color_ramp = g
	return p


func _smoke(pos: Vector2, amount: int) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(220, 10)
	p.direction = Vector2(0.3, -1)
	p.spread = 20.0
	p.gravity = Vector2(4, -3)
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 8.0
	p.scale_amount_min = 10.0
	p.scale_amount_max = 22.0
	var g := Gradient.new()
	g.set_color(0, Color(0.5, 0.55, 0.62, 0.0))
	g.set_color(1, Color(0.5, 0.55, 0.62, 0.0))
	g.add_point(0.3, Color(0.55, 0.6, 0.68, 0.16))
	p.color_ramp = g
	return p


func _embers(pos: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = 24
	p.lifetime = 2.6
	p.preprocess = 2.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(8, 2)
	p.direction = Vector2(0, -1)
	p.spread = 25.0
	p.gravity = Vector2(6, -10)
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 26.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.5
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.8, 0.4, 1.0))
	g.set_color(1, Color(0.9, 0.3, 0.1, 0.0))
	p.color_ramp = g
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = m
	return p
