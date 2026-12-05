class_name ImagoDecoy
extends Node2D
## IMAGO — Ложный образ (этап 07). Эфирная копия героя в текущей экипировке стоит на месте 6 с:
##   • отвлекает противников, которые на неё реагируют (EnemyBase.distractible), и проекции Люция;
##   • нажимает магические плиты (MagicPlate) — как будто на них стоит герой.
## Копия не бьёт, не получает урона, не подбирает предметы и не открывает двери.

var lifetime := 6.0
var facing := 1.0
var _t := 0.0
var _layers: Array[AnimatedSprite2D] = []


func _ready() -> void:
	add_to_group(&"decoy")
	z_index = -1
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player:
		var vr := player.get_node_or_null(^"VisualRoot") as Node2D
		if vr:
			facing = signf(vr.scale.x) if vr.scale.x != 0.0 else 1.0
			for n in [^"AnimatedSprite2D", ^"Cloak"]:
				var src := vr.get_node_or_null(n) as AnimatedSprite2D
				if src == null or src.sprite_frames == null:
					continue
				var s := AnimatedSprite2D.new()
				s.sprite_frames = src.sprite_frames
				s.offset = src.offset
				s.position = src.position
				s.centered = src.centered
				s.scale = Vector2(facing, 1.0)
				s.play(&"idle")
				add_child(s)
				_layers.append(s)
			var w := vr.get_node_or_null(^"WeaponPivot/WeaponSprite") as Sprite2D
			var pivot := vr.get_node_or_null(^"WeaponPivot") as Node2D
			if w and w.texture and pivot:
				var ws := Sprite2D.new()
				ws.texture = w.texture
				ws.centered = false
				ws.offset = w.offset
				ws.position = Vector2(pivot.position.x * facing, pivot.position.y)
				ws.rotation = pivot.rotation if facing > 0.0 else PI - pivot.rotation
				ws.flip_v = facing < 0.0
				add_child(ws)
	modulate = Color(0.55, 0.85, 1.3, 0.0)
	create_tween().tween_property(self, "modulate:a", 0.62, 0.25)
	CombatFX.burst(global_position + Vector2(0, -20), Color(0.55, 0.85, 1.0), 18, 40.0, -20.0, 0.7)
	AudioManager.play_sfx(&"imago", 0.05, -2.0)


func _process(delta: float) -> void:
	_t += delta
	# мерцание и лёгкое «дыхание» образа
	var flick := 0.55 + 0.08 * sin(_t * 9.0) + (0.12 if fmod(_t, 1.7) < 0.05 else 0.0)
	if _t > 0.25 and _t < lifetime - 0.6:
		modulate.a = flick
	for s in _layers:
		s.position.x = sin(_t * 3.0) * 0.6 if randf() > 0.02 else randf_range(-2.0, 2.0)
	if _t >= lifetime - 0.6 and _t - delta < lifetime - 0.6:
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.6)
		tw.tween_callback(queue_free)
		CombatFX.burst(global_position + Vector2(0, -20), Color(0.55, 0.85, 1.0), 12, 30.0, -30.0, 0.5)


## Где стоит образ (для плит и противников).
func foot() -> Vector2:
	return global_position
