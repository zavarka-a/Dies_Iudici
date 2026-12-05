class_name FalseImage
extends Area2D
## IMAGO FALSA (§35): ложная проекция сосуда. Удары проходят сквозь неё; LUMEN рассеивает её
## мгновенно. Через reveal_at секунд выпускает один осколок в героя, затем гаснет.
## Отличие от настоящего Люция: в центре нимба нет золотого пламени, силуэт чуть холоднее.

var frames: SpriteFrames
var flip := false
var life := 3.0
var reveal_at := 1.5
var damage := 12.0
var scale_k := 1.0
var _t := 0.0
var _shot := false
var _gone := false
var _spr: AnimatedSprite2D


func _ready() -> void:
	add_to_group(&"spell_target")
	add_to_group(&"illusion")
	collision_layer = 1 << 7
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(46, 110)
	cs.shape = r
	cs.position = Vector2(0, -60)
	add_child(cs)
	_spr = AnimatedSprite2D.new()
	_spr.sprite_frames = frames
	_spr.flip_h = flip
	_spr.scale = Vector2(scale_k, scale_k)
	_spr.offset = Vector2(0, -float(frames.get_frame_texture(&"idle", 0).get_height()) * 0.5) if frames else Vector2.ZERO
	_spr.modulate = Color(0.85, 0.95, 1.2, 0.0)
	add_child(_spr)
	if frames:
		_spr.play(&"idle")
	create_tween().tween_property(_spr, "modulate:a", 1.0, 0.4)


func _process(delta: float) -> void:
	if _gone:
		return
	_t += delta
	queue_redraw()
	if not _shot and _t >= reveal_at:
		_shot = true
		var p := get_tree().get_first_node_in_group(&"player") as Node2D
		var s := AetherBolt.make(&"shard", Color(0.6, 0.8, 1.0), false)
		s.damage = damage
		s.speed = 170.0
		var dir := -1.0 if flip == false else 1.0
		s.global_position = global_position + Vector2(dir * 16, -90)
		s.direction = ((p.global_position + Vector2(0, -16)) - s.global_position).normalized() if p else Vector2(dir, 0)
		s.add_to_group(&"lucius_fx")
		get_parent().add_child(s)
	if _t >= life:
		_fade()


func _draw() -> void:
	# сломанный нимб без живого пламени
	var c := Vector2(0, -150.0)
	for i in 3:
		var a1 := -PI * 0.5 + i * 2.2 + sin(_t * 1.3 + i) * 0.15
		draw_arc(c, 26.0 + i * 2.0, a1, a1 + 1.4, 12, Color(0.7, 0.85, 1.0, 0.6 * _spr.modulate.a), 2.0)


func on_spell(kind: StringName, _by: Node = null) -> void:
	if kind == &"light":
		CombatFX.burst(global_position + Vector2(0, -70), Color(1, 0.95, 0.75), 24, 70.0, -10.0, 0.7)
		AudioManager.play_sfx(&"illusion_break", 0.05)
		_fade()


func _fade() -> void:
	if _gone:
		return
	_gone = true
	var tw := create_tween()
	tw.tween_property(_spr, "modulate:a", 0.0, 0.3)
	tw.tween_callback(queue_free)
