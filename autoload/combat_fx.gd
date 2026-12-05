extends Node
## Отклик боя (autoload "CombatFX"): hit-stop, тряска камеры, искры попаданий.
## Короткие и дозированные эффекты: читаемость важнее «сочности».

const SPARK_TEX := "res://assets/adapted/effects/magic_spark.png"

var _stop_until := 0
var _spark_frames: SpriteFrames


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Короткая заморозка времени (сек реального времени).
func hit_stop(duration := 0.06, scale := 0.05) -> void:
	var until := Time.get_ticks_msec() + int(duration * 1000.0)
	if until <= _stop_until:
		return
	_stop_until = until
	Engine.time_scale = scale


## Возврат времени — по реальным часам, а не по таймеру (таймер мог бы не успеть).
func _process(_delta: float) -> void:
	if _stop_until > 0 and Time.get_ticks_msec() >= _stop_until:
		_stop_until = 0
		Engine.time_scale = 1.0


func shake(amount := 0.25) -> void:
	var cam := get_viewport().get_camera_2d() if get_viewport() else null
	var main := get_tree().get_first_node_in_group(&"main")
	if main:
		cam = main.world_viewport.get_camera_2d()
	amount *= float(Settings.get_value(&"shake", 1.0))   # настройка «Дрожание камеры»
	if amount > 0.0 and cam and cam.has_method(&"add_trauma"):
		cam.add_trauma(amount)


## Искра попадания в точке мира (кадры 3–7 магической искры, бирюзовые).
func spark(pos: Vector2, tint := Color(1, 1, 1), scale := 0.8) -> void:
	var main := get_tree().get_first_node_in_group(&"main")
	if main == null or main.current_level == null:
		return
	if _spark_frames == null:
		_spark_frames = SpriteFrames.new()
		var tex: Texture2D = load(SPARK_TEX)
		_spark_frames.set_animation_loop(&"default", false)
		_spark_frames.set_animation_speed(&"default", 24)
		for i in range(3, 8):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * 32, 0, 32, 32)
			_spark_frames.add_frame(&"default", at)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = _spark_frames
	s.global_position = pos
	s.modulate = tint
	s.scale = Vector2.ONE * scale
	s.z_index = 20
	main.current_level.add_child(s)
	s.play()
	s.animation_finished.connect(s.queue_free)


## Удар с отдачей: искра + звук + hit-stop + немного тряски.
func impact(pos: Vector2, strength := 1.0, tint := Color(1, 1, 1)) -> void:
	spark(pos, tint, 0.6 + 0.3 * strength)
	AudioManager.play_sfx(&"hit", 0.1)
	hit_stop(0.04 + 0.03 * strength)
	shake(0.12 + 0.12 * strength)


# ---------------------------------------------------------------- этап 04: зрелищность

func _level() -> Node:
	var main := get_tree().get_first_node_in_group(&"main")
	return main.current_level if main else null


## След клинка у героя/врага. pos — центр дуги в мире.
func slash(pos: Vector2, dir: float, radius := 26.0, tint := Color(0.85, 1.0, 0.97), arc_from := -1.9, arc_to := 0.9, thickness := 9.0) -> void:
	var lvl := _level()
	if lvl == null:
		return
	var s := Node2D.new()
	s.set_script(load("res://scripts/fx/slash_fx.gd"))
	s.set(&"dir", dir)
	s.set(&"radius", radius)
	s.set(&"tint", tint)
	s.set(&"arc_from", arc_from)
	s.set(&"arc_to", arc_to)
	s.set(&"thickness", thickness)
	s.global_position = pos
	lvl.add_child(s)


## Облачко пыли и каменной крошки (удар о землю, жила, приземление голема).
func dust(pos: Vector2, strength := 1.0, tint := Color(0.55, 0.6, 0.62)) -> void:
	var lvl := _level()
	if lvl == null:
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = int(10 + 10 * strength)
	p.lifetime = 0.55
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 20.0 * strength
	p.initial_velocity_max = 60.0 * strength
	p.gravity = Vector2(0, 140)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.5
	p.color = tint
	var g := Gradient.new()
	g.set_color(0, Color(tint, 0.9))
	g.set_color(1, Color(tint, 0.0))
	p.color_ramp = g
	p.global_position = pos
	p.z_index = 18
	lvl.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


## Всплывающая цифра урона.
func damage_number(pos: Vector2, amount: float, tint := Color(1.0, 0.92, 0.8)) -> void:
	var lvl := _level()
	if lvl == null or amount <= 0.0:
		return
	var l := Label.new()
	l.text = str(int(round(amount)))
	l.add_theme_font_size_override(&"font_size", 9)
	l.add_theme_color_override(&"font_color", tint)
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.04, 0.04))
	l.add_theme_constant_override(&"outline_size", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(30, 12)
	l.z_index = 30
	l.global_position = pos + Vector2(-15 + randf_range(-4, 4), -6)
	lvl.add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 16.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.25).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)


## След колющего выпада (копьё, кинжал): клин, вытянутый вперёд.
func thrust(pos: Vector2, dir: float, length := 30.0, tint := Color(0.9, 1.0, 0.97)) -> void:
	var lvl := _level()
	if lvl == null:
		return
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(0, -3), Vector2(length, 0), Vector2(0, 3), Vector2(-4, 0)])
	p.color = Color(tint, 0.85)
	p.scale.x = dir
	p.global_position = pos
	p.z_index = 18
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = m
	lvl.add_child(p)
	var tw := p.create_tween()
	tw.set_parallel(true)
	tw.tween_property(p, "scale:y", 0.2, 0.14)
	tw.tween_property(p, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(p.queue_free)


## Вспышка частиц заданного цвета (парирование, подъём уровня, монеты, руны).
func burst(pos: Vector2, tint: Color, amount := 18, speed := 70.0, gravity := 60.0, life := 0.6) -> void:
	var lvl := _level()
	if lvl == null:
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = life
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, gravity)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var g := Gradient.new()
	g.set_color(0, Color(tint.r * 1.5, tint.g * 1.5, tint.b * 1.5, 1.0))
	g.set_color(1, Color(tint, 0.0))
	p.color_ramp = g
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = m
	p.global_position = pos
	p.z_index = 19
	lvl.add_child(p)
	p.emitting = true
	get_tree().create_timer(life + 0.4).timeout.connect(p.queue_free)


## Кольцо под ногами при прыжке в воздухе (двойной — голубое, тройной — золотое кольцо неба).
func air_ring(pos: Vector2, tint: Color, big := false) -> void:
	var lvl := _level()
	if lvl == null:
		return
	var s := AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	var tex: Texture2D = load("res://assets/adapted/effects/air_ring.png")
	sf.set_animation_speed(&"default", 16)
	sf.set_animation_loop(&"default", false)
	for i in 4:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * 32, 0, 32, 10)
		sf.add_frame(&"default", at)
	s.sprite_frames = sf
	s.modulate = tint
	s.scale = Vector2(1.5, 1.5) if big else Vector2.ONE
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	s.global_position = pos
	s.z_index = 17
	lvl.add_child(s)
	s.play()
	s.animation_finished.connect(s.queue_free)
