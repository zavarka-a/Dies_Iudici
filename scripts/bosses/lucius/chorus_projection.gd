class_name ChorusProjection
extends Area2D
## CHORUS (§32): медленная эфирная проекция Люция. Не враг: нет здоровья и наград.
## Плывёт к герою (или к образу IMAGO — §38), касание ранит не чаще раза в 0,8 с.
## LUMEN рассеивает её, VINCULA замедляет. Живёт не дольше life секунд.

var frames: SpriteFrames
var damage := 12.0
var life := 3.0
var speed := 26.0
var _t := 0.0
var _slow := 0.0
var _hit_cd := 0.0
var _spr: AnimatedSprite2D
var _gone := false


func _ready() -> void:
	add_to_group(&"spell_target")
	add_to_group(&"vincula_target")
	collision_layer = 1 << 7
	collision_mask = 1 << 4
	monitoring = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(18, 56)
	cs.shape = r
	cs.position = Vector2(0, -30)
	add_child(cs)
	_spr = AnimatedSprite2D.new()
	_spr.sprite_frames = frames
	_spr.centered = true
	_spr.offset = Vector2(0, -36)
	_spr.modulate = Color(0.75, 0.85, 1.6, 0.0)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_spr.material = m
	add_child(_spr)
	if frames and frames.has_animation(&"cast"):
		_spr.play(&"cast")
	create_tween().tween_property(_spr, "modulate:a", 0.55, 0.3)
	AudioManager.play_sfx(&"choir_hum", 0.1, -10.0)


func _physics_process(delta: float) -> void:
	if _gone:
		return
	_t += delta
	_hit_cd = maxf(0.0, _hit_cd - delta)
	_slow = maxf(0.0, _slow - delta)
	var target := _target()
	if target:
		var dx := target.global_position.x - global_position.x
		_spr.flip_h = dx < 0.0
		global_position.x += signf(dx) * speed * (0.3 if _slow > 0.0 else 1.0) * delta
	_spr.position.y = sin(_t * 3.0) * 2.0
	if _hit_cd <= 0.0:
		for a in get_overlapping_areas():
			if a is Hurtbox:
				var hit := {"damage": damage, "kind": &"spell", "source": self, "position": global_position,
					"knockback": Vector2(120 * signf(a.global_position.x - global_position.x), -80)}
				if (a as Hurtbox).receive(hit):
					_hit_cd = 0.8
	if _t >= life:
		vanish()


func _target() -> Node2D:
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	var best := p
	for d in get_tree().get_nodes_in_group(&"decoy"):
		if best == null or (d as Node2D).global_position.distance_to(global_position) < best.global_position.distance_to(global_position):
			best = d
	return best


func on_spell(kind: StringName, _by: Node = null) -> void:
	if kind == &"light":
		CombatFX.burst(global_position + Vector2(0, -30), Color(1, 0.95, 0.75), 14, 50.0, -10.0, 0.6)
		vanish()
	elif kind == &"chain":
		_slow = 1.5


func accepts_chain() -> bool:
	return not _gone


func vanish() -> void:
	if _gone:
		return
	_gone = true
	set_deferred(&"monitoring", false)
	var tw := create_tween()
	tw.tween_property(_spr, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)
