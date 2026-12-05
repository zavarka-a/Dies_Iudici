class_name BossFireball
extends Projectile
## Огненный шар из пасти Хранителя: уходит к своей высоте (низ — перепрыгнуть, верх — пройти
## под ним), затем летит горизонтально. Парированием не отбивается (без золотой каймы).

var level_y := 0.0
var forward := 1.0
var _levelled := false


func _physics_process(delta: float) -> void:
	if _dead:
		return
	if not _levelled and absf(global_position.y - level_y) <= speed * delta * 1.2:
		_levelled = true
		global_position.y = level_y
		direction = Vector2(forward, 0.0)
		rotation = direction.angle()
	super._physics_process(delta)
