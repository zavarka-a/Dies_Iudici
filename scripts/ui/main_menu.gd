extends Control
## Главное меню (этап 04). Фон — настоящая локация R01 «Лунный берег»: из сцены комнаты берутся
## только слои фона, тайлы, декорации, свет и туман (без героя, скриптов комнаты и триггеров).
## Камера медленно проплывает вдоль берега, поверх — эфирные искры и затемнение слева.
## Кнопки, рамка и курсор — Kenney (CC0), см. UISkin и docs/ASSET_CREDITS.md.

const P := preload("res://scripts/core/gothic_palette.gd")
const ROOM := "res://scenes/levels/level_01/room_01_shore.tscn"
const GAME := "res://scenes/main.tscn"
const WORLD := Vector2i(426, 240)
## Узлы комнаты, которые нужны для картинки.
const KEEP := ["ParallaxBackground", "BackgroundTileMap", "BackgroundProps", "TerrainTileMap",
	"OneWayPlatforms", "Objects/Decorations", "Lighting", "AtmosphericEffects", "Foreground"]
const CONTROLS_TEXT := """A / D — идти и бежать     Ctrl — шаг     Пробел — прыжок, в воздухе — двойной
ЛКМ — атака оружием (связка), в прыжке — удар в воздухе     R — сменить оружие
ПКМ в момент удара — парирование / отбить снаряд; удерживать — блок
Shift — уклонение, в воздухе — рывок     Q — повязка     E — взаимодействие
F — заклинание (прицел мышью)     1 / 2 — слот     G — гримуар     B — инвентарь
Enter — пропустить мысль героя     Esc — пауза, архив, сохранение     F11 — экран"""

var _cam: Camera2D
var _buttons: VBoxContainer
var _controls: PanelContainer
var _fade: ColorRect
var _busy := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	GameState.change_state(GameState.State.MAIN_MENU)
	UISkin.apply_cursor()
	_build_world()
	_build_ui()
	AudioManager.play_music(&"shore", 2.0)
	AudioManager.play_ambience(&"water")
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, "color:a", 0.0, 1.4)
	(_buttons.get_child(0) as Button).grab_focus()


func _build_world() -> void:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.stretch_shrink = 3
	box.size = Vector2(WORLD * 3)
	box.position = Vector2(1, 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var vp := SubViewport.new()
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.snap_2d_transforms_to_pixel = true
	box.add_child(vp)
	var world := Node2D.new()
	world.name = "ShoreBackdrop"
	vp.add_child(world)
	var room: Node = load(ROOM).instantiate()
	for path in KEEP:
		var n := room.get_node_or_null(path)
		if n:
			n.get_parent().remove_child(n)
			n.owner = null
			world.add_child(n)
	room.free()
	# эфирные искры над водой
	var motes := CPUParticles2D.new()
	motes.position = Vector2(520, 230)
	motes.amount = 40
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(520, 20)
	motes.direction = Vector2(0.2, -1)
	motes.spread = 25.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 4.0
	motes.initial_velocity_max = 11.0
	motes.scale_amount_min = 1.0
	motes.scale_amount_max = 2.0
	var g := Gradient.new()
	g.set_color(0, Color(P.AETHER, 0.0))
	g.set_color(1, Color(P.AETHER, 0.0))
	g.add_point(0.3, Color(0.75, 1.0, 0.95, 0.9))
	motes.color_ramp = g
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	motes.material = mat
	world.add_child(motes)
	_cam = Camera2D.new()
	_cam.position = Vector2(WORLD.x * 0.5, 256 - WORLD.y * 0.5)
	world.add_child(_cam)
	_cam.make_current()
	var tw := create_tween().set_loops()
	tw.tween_property(_cam, "position:x", 1024 - WORLD.x * 0.5, 55.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_cam, "position:x", WORLD.x * 0.5, 55.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _build_ui() -> void:
	# затемнение слева под текстом
	var shade := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gg := Gradient.new()
	gg.set_color(0, Color(0.02, 0.02, 0.03, 0.88))
	gg.set_color(1, Color(0.02, 0.02, 0.03, 0.0))
	gt.gradient = gg
	gt.fill_to = Vector2(1, 0)
	gt.width = 256
	gt.height = 4
	shade.texture = gt
	shade.size = Vector2(760, 720)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var col := VBoxContainer.new()
	col.position = Vector2(96, 110)
	col.size = Vector2(520, 520)
	col.add_theme_constant_override(&"separation", 10)
	add_child(col)
	var title := _label("DIES IUDICI", 84, Color(0.84, 1.0, 0.95))
	title.add_theme_constant_override(&"outline_size", 14)
	title.add_theme_color_override(&"font_outline_color", Color(0.02, 0.06, 0.07))
	col.add_child(title)
	var sub := _label("Уровень I · Dies Mortis — Забытая дорога", 24, P.CANDLELIGHT)
	col.add_child(sub)
	var d := UISkin.divider(420)
	d.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(d)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	col.add_child(gap)

	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override(&"separation", 14)
	_buttons.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(_buttons)
	if SaveSystem.has_save():
		_button("Продолжить", _on_continue)
	_button("Новая игра" if SaveSystem.has_save() else "Начать игру", _on_start)
	_button("Настройки", _on_settings)
	_button("Выход", func() -> void: get_tree().quit())

	var ver := _label("Прототип для джема · Godot 4.7 · ассеты: см. ASSET_CREDITS", 15, Color(P.PARCHMENT, 0.6))
	ver.position = Vector2(24, 720 - 34)
	add_child(ver)

	_controls = PanelContainer.new()
	_controls.add_theme_stylebox_override(&"panel", UISkin.frame("window", 3, 34))
	_controls.position = Vector2(560, 190)
	_controls.size = Vector2(680, 300)
	_controls.visible = false
	var cbox := VBoxContainer.new()
	cbox.add_theme_constant_override(&"separation", 10)
	_controls.add_child(cbox)
	cbox.add_child(_label("Управление", 30, P.CANDLELIGHT))
	cbox.add_child(UISkin.divider(560))
	var txt := _label(CONTROLS_TEXT, 19, P.PARCHMENT)
	txt.add_theme_constant_override(&"line_spacing", 6)
	cbox.add_child(txt)
	add_child(_controls)

	_settings = Control.new()
	_settings.set_script(load("res://scripts/ui/settings_ui.gd"))
	add_child(_settings)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.size = Vector2(1280, 720)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func _label(text: String, sz: int, c: Color) -> Label:
	var l := Label.new()
	l.text = text
	if ResourceLoader.exists("res://assets/fonts/DiesIudiciPixel-Regular.ttf"):
		l.add_theme_font_override(&"font", load("res://assets/fonts/DiesIudiciPixel-Regular.ttf"))
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", c)
	l.add_theme_color_override(&"font_outline_color", Color(0.03, 0.02, 0.02))
	l.add_theme_constant_override(&"outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 70)
	UISkin.style_button(b, 26)
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_page", 0.05)
		cb.call())
	b.mouse_entered.connect(func() -> void:
		b.grab_focus()
		AudioManager.play_sfx(&"ui_hint", 0.1, -12.0))
	_buttons.add_child(b)


var _settings: Control


func _on_settings() -> void:
	_settings.open()


func _on_controls() -> void:
	_controls.visible = not _controls.visible


func _on_start() -> void:
	if _busy:
		return
	_busy = true
	AudioManager.stop_music(1.0)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.9)
	await tw.finished
	Progress.reset()
	GameState.change_state(GameState.State.GAMEPLAY)
	get_tree().change_scene_to_file(GAME)


func _on_continue() -> void:
	if _busy:
		return
	_busy = true
	AudioManager.stop_music(1.0)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.8)
	await tw.finished
	GameState.change_state(GameState.State.GAMEPLAY)
	SaveSystem.load_game()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and _controls.visible:
		_controls.visible = false
		get_viewport().set_input_as_handled()
