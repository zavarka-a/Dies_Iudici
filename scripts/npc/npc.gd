class_name NPC
extends Interactable
## Житель подземелья (этап 06): спрайт с анимацией покоя, имя над головой, когда герой рядом,
## разговор по E (Dialogue.converse), у торговца — лавка. Реплики — data/dialogue/<npc_id>.json.
## idle_behavior — небольшая собственная «жизнь» персонажа:
##   look  — время от времени оборачивается в сторону look_dir (Эдгар смотрит на вход в подземелье);
##   study — разглядывает светящийся образец в руке (Мира);
##   pages — перелистывает книгу, иногда слетает листок (Теофил);
##   goods — наклоняется к мешкам и перекладывает товар (Северин).

@export var npc_id := ""
@export var sheet_path := ""
@export var frame_count := 4
@export var fps := 6.0
@export var facing := 1.0
@export var idle_behavior: StringName = &""
@export var look_dir := 1.0
## Этап 07: житель есть в комнате только при условии WorldState (после события, в состоянии деревни).
@export var visible_if: Dictionary = {}
## Масштаб спрайта (ребёнок — меньше).
@export var sprite_scale := 1.0

var _spr: AnimatedSprite2D
var _name_label: Label
var _prop: Node2D
var _t := 0.0
var _next := 4.0
var _busy := false


func _init() -> void:
	super()
	action_verb = "Поговорить"


func _ready() -> void:
	add_to_group(&"npc")
	if not visible_if.is_empty() and not WorldState.check(visible_if):
		visible = false
		enabled = false
		set_deferred(&"monitorable", false)
		GameEvents.world_changed.connect(_recheck)
		return
	_spr = AnimatedSprite2D.new()
	_spr.name = "Sprite"
	var tex: Texture2D = load(sheet_path) if sheet_path != "" and ResourceLoader.exists(sheet_path) else null
	if tex:
		var sf := SpriteFrames.new()
		sf.set_animation_speed(&"default", fps)
		var fw := tex.get_width() / frame_count
		for i in frame_count:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * fw, 0, fw, tex.get_height())
			sf.add_frame(&"default", at)
		_spr.sprite_frames = sf
		_spr.centered = true
		_spr.offset = Vector2(0, -tex.get_height() * 0.5)
		_spr.play(&"default")
		_spr.frame = randi() % frame_count
	_spr.flip_h = facing < 0.0
	_spr.scale = Vector2.ONE * sprite_scale
	_spr.position.y = 0.0
	add_child(_spr)
	_name_label = Label.new()
	_name_label.text = display_name
	_name_label.add_theme_font_size_override(&"font_size", 8)
	_name_label.add_theme_color_override(&"font_color", Color(0.9, 0.76, 0.5))
	_name_label.add_theme_color_override(&"font_outline_color", Color(0.02, 0.02, 0.03))
	_name_label.add_theme_constant_override(&"outline_size", 2)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.size = Vector2(80, 10)
	_name_label.position = Vector2(-40, -(tex.get_height() if tex else 48) - 12)
	_name_label.modulate.a = 0.0
	_name_label.z_index = 5
	add_child(_name_label)
	_build_prop()
	_next = randf_range(3.0, 6.0)


## Условие выполнилось прямо в этой комнате — житель появляется.
func _recheck() -> void:
	if visible or not WorldState.check(visible_if):
		return
	GameEvents.world_changed.disconnect(_recheck)
	visible_if = {}
	visible = true
	enabled = true
	monitorable = true
	_ready()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.6)


## Мелкие предметы, с которыми возится персонаж.
func _build_prop() -> void:
	match idle_behavior:
		&"study":
			var glow := PointLight2D.new()
			glow.texture = _dot_tex()
			glow.color = Color(0.4, 0.95, 0.9)
			glow.energy = 0.6
			glow.texture_scale = 0.6
			glow.position = Vector2(8 * facing, -24)
			add_child(glow)
			_prop = glow
		&"pages":
			_prop = Node2D.new()
			_prop.position = Vector2(6 * facing, -22)
			add_child(_prop)


static var _dot: Texture2D
static func _dot_tex() -> Texture2D:
	if _dot == null:
		var g := GradientTexture2D.new()
		g.width = 64
		g.height = 64
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		var gr := Gradient.new()
		gr.set_color(0, Color.WHITE)
		gr.set_color(1, Color(1, 1, 1, 0))
		g.gradient = gr
		_dot = g
	return _dot


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	var near := player != null and player.global_position.distance_to(global_position) < 56.0
	_name_label.modulate.a = move_toward(_name_label.modulate.a, 1.0 if near else 0.0, delta * 3.0)
	if _busy:
		return
	_t += delta
	if _prop is PointLight2D:
		(_prop as PointLight2D).energy = 0.45 + 0.2 * sin(_t * 2.2)
	if _t < _next:
		return
	_t = 0.0
	_next = randf_range(4.0, 8.0)
	_idle_action(player)


func _idle_action(player: Node2D) -> void:
	match idle_behavior:
		&"look":
			# оглядывается на вход в подземелье и возвращается
			_busy = true
			_spr.flip_h = look_dir < 0.0
			await get_tree().create_timer(randf_range(1.6, 2.6)).timeout
			_spr.flip_h = facing < 0.0
			_busy = false
		&"study":
			_busy = true
			var tw := create_tween()
			tw.tween_property(_spr, "position:y", 1.0, 0.4)
			tw.tween_interval(1.2)
			tw.tween_property(_spr, "position:y", 0.0, 0.4)
			CombatFX.spark(global_position + Vector2(8 * facing, -24), Color(0.5, 1.0, 0.95), 0.25)
			await tw.finished
			_busy = false
		&"pages":
			_busy = true
			var leaf := ColorRect.new()
			leaf.color = Color(0.85, 0.8, 0.66)
			leaf.size = Vector2(3, 2)
			leaf.position = _prop.position
			add_child(leaf)
			var tw2 := create_tween().set_parallel()
			tw2.tween_property(leaf, "position", _prop.position + Vector2(10 * facing, 18), 1.4).set_trans(Tween.TRANS_SINE)
			tw2.tween_property(leaf, "rotation", 2.5, 1.4)
			tw2.tween_property(leaf, "modulate:a", 0.0, 1.4).set_delay(0.6)
			AudioManager.play_sfx(&"ui_page", 0.15, -22.0)
			await tw2.finished
			leaf.queue_free()
			_busy = false
		&"goods":
			_busy = true
			var tw3 := create_tween()
			tw3.tween_property(_spr, "position:y", 2.0, 0.3)
			tw3.tween_property(_spr, "position:y", 0.0, 0.3).set_delay(0.6)
			_spr.flip_h = not _spr.flip_h
			await tw3.finished
			await get_tree().create_timer(1.2).timeout
			_spr.flip_h = facing < 0.0
			_busy = false


func interact(by: Node) -> void:
	super.interact(by)
	# повернуться к герою
	var dx := (by as Node2D).global_position.x - global_position.x
	_spr.flip_h = dx < 0.0
	_busy = true
	var shop := await Dialogue.converse(npc_id, self)
	_busy = false
	_spr.flip_h = facing < 0.0
	if shop != "":
		var ui := get_tree().get_first_node_in_group(&"shop_ui")
		if ui:
			ui.open(shop)
