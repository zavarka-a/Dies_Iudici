class_name RicochetOrb
extends Fireball
## Сфера рикошета (Resilio): отражается от стен под тем же углом (угол падения = углу отражения).
## Ограничено число отскоков и время жизни. Задевает кристаллы и механизмы за выступами.
## Стены проверяются лучом, а не телом области: так отскок точный даже на высокой скорости.

@export var bounces := 3
@export var radius := 5.0

const WORLD_MASK := 1 | (1 << 6)   # стены и деревянные настилы: от настила сфера отскакивает с обеих сторон


func _ready() -> void:
	element = &"orb"
	super._ready()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var space := get_world_2d().direct_space_state
	var step := direction * speed * delta
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + step + direction * radius, WORLD_MASK)
	q.collide_with_areas = false
	var r := space.intersect_ray(q)
	if r.is_empty():
		global_position += step
	else:
		if bounces <= 0:
			_pop(false)
			return
		bounces -= 1
		var n: Vector2 = r.normal
		direction = direction.bounce(n).normalized()
		global_position = r.position + n * (radius + 0.5)
		rotation = direction.angle()
		CombatFX.burst(r.position, Color(0.6, 0.55, 1.0), 8, 40.0, 0.0, 0.3)
		AudioManager.play_sfx(&"ricochet", 0.12, -6.0)
	lifetime -= delta
	if lifetime <= 0.0:
		_pop(false)


func _on_body(_b: Node) -> void:
	pass  # стены обрабатывает луч
