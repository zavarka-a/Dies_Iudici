extends StaticBody2D
## Треснувшая кладка: после нескольких ударов рушится и открывает тайный проход.
## Подсказка — другая кладка, щели со слабым свечением эфира изнутри.

@export var hits_to_break := 3
@export var sprite: Sprite2D
@export var hint_light: PointLight2D

var _hits := 0


func _ready() -> void:
	var hb: Hurtbox = $Hurtbox
	hb.receiver = self
	if Progress.is_done(_key()):
		_break(false)


func _key() -> String:
	var rid: String = String(owner.get(&"room_id")) if owner and &"room_id" in owner else "?"
	return "%s/%s" % [rid, name]


func receive_hit(hit: Dictionary) -> bool:
	_hits += 1
	CombatFX.spark(hit.get("position", global_position), Color(0.9, 0.85, 0.75), 0.8)
	AudioManager.play_sfx(&"stone_hit", 0.1)
	CombatFX.shake(0.15)
	if sprite:
		sprite.position.x = 2.0
		create_tween().tween_property(sprite, "position:x", 0.0, 0.15)
	if _hits >= hits_to_break:
		Progress.mark_done(_key())
		_break(true)
	return true


func _break(animate: bool) -> void:
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred(&"disabled", true)
	$Hurtbox.set_deferred(&"monitorable", false)
	if animate:
		AudioManager.play_sfx(&"wall_break", 0.0)
		CombatFX.shake(0.4)
		var p: CPUParticles2D = $Rubble
		p.emitting = true
		var tw := create_tween()
		tw.tween_property(sprite, "modulate:a", 0.0, 0.3)
		GameEvents.message("Кладка осыпалась. За ней — тайный ход.")
	elif sprite:
		sprite.modulate.a = 0.0
	if hint_light:
		hint_light.energy = 0.6
