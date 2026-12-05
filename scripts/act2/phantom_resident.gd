class_name PhantomResident
extends Interactable
## Житель-образ «Ложной благодати» (этап 07). Выглядит как обычный горожанин, но ходит по одному
## и тому же отрезку с точностью до шага, а на вопросы отвечает одной из нескольких фраз.
##   A — обычный вид; B — заметнее: изредка «спотыкается» (замирает на кадр, становится
##       полупрозрачным), часть образов исчезает (vanish_in_b); C — образов нет вовсе.
## Это не NPC с диалогом: короткая реплика субтитром, игра не останавливается.

@export var sheet_walk := ""
@export var walk_frames := 6
@export var sheet_idle := ""
@export var idle_frames := 4
@export var x_from := -40.0
@export var x_to := 40.0
@export var speed := 22.0
## Пауза на концах отрезка, с — одинаковая каждый раз.
@export var pause := 1.4
@export var vanish_in_b := false
@export var barks: PackedStringArray = []
@export var tint := Color(1.0, 0.97, 0.9)

var _spr: AnimatedSprite2D
var _dir := 1.0
var _wait := 0.0
var _home := 0.0
var _bark_i := 0
var _glitch := 0.0
var _state := "A"


func _init() -> void:
	super()
	action_verb = "Заговорить"


func _ready() -> void:
	_state = VillageState.current()
	if _state == "C" or (_state == "B" and vanish_in_b):
		queue_free()
		return
	_home = position.x
	_spr = AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	_add_anim(sf, &"walk", sheet_walk, walk_frames, 8.0)
	_add_anim(sf, &"idle", sheet_idle if sheet_idle != "" else sheet_walk, idle_frames if sheet_idle != "" else 1, 5.0)
	_spr.sprite_frames = sf
	_spr.modulate = tint
	add_child(_spr)
	_spr.play(&"walk")
	GameEvents.world_changed.connect(_on_world)


func _add_anim(sf: SpriteFrames, anim: StringName, path: String, n: int, fps: float) -> void:
	if path == "" or not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	if not sf.has_animation(anim):
		sf.add_animation(anim)
	sf.set_animation_speed(anim, fps)
	var fw := tex.get_width() / n
	for i in n:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fw, 0, fw, tex.get_height())
		sf.add_frame(anim, at)
	_spr.offset = Vector2(0, -tex.get_height() * 0.5)


func _on_world() -> void:
	if VillageState.current() == "C":
		# иллюзия гаснет на глазах: образ рассыпается светом
		CombatFX.burst(global_position + Vector2(0, -20), Color(1.0, 0.92, 0.7), 14, 30.0, -30.0, 0.8)
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.6)
		tw.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	if _spr == null:
		return
	if _state == "B":
		_glitch -= delta
		if _glitch <= 0.0:
			_glitch = randf_range(2.5, 5.0)
			_stutter()
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_dir = -_dir
			_spr.play(&"walk")
		return
	position.x += _dir * speed * delta
	_spr.flip_h = _dir < 0.0
	var lo := _home + x_from
	var hi := _home + x_to
	if (_dir > 0.0 and position.x >= hi) or (_dir < 0.0 and position.x <= lo):
		position.x = clampf(position.x, lo, hi)
		_wait = pause
		if _spr.sprite_frames.has_animation(&"idle"):
			_spr.play(&"idle")


## Трещина в иллюзии: образ на миг замирает и просвечивает.
func _stutter() -> void:
	var tw := create_tween()
	tw.tween_property(_spr, "modulate:a", 0.35, 0.05)
	tw.tween_interval(0.12)
	tw.tween_property(_spr, "modulate:a", 1.0, 0.08)
	_spr.pause()
	await get_tree().create_timer(0.2).timeout
	if is_instance_valid(_spr):
		_spr.play()


func interact(by: Node) -> void:
	super.interact(by)
	if barks.is_empty():
		return
	# одна и та же фраза по кругу — без запинки и без интереса к собеседнику
	var line := barks[_bark_i % barks.size()]
	_bark_i += 1
	Dialogue.say([[display_name, line]])
