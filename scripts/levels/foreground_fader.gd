extends Sprite2D
## Элемент переднего плана: становится полупрозрачным, когда герой проходит за ним,
## чтобы колонна или корень не прятали персонажа.

@export var faded_alpha := 0.35
@export var fade_speed := 6.0

var _player: Node2D


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player")
		return
	var r := get_rect()
	r = Rect2(global_position + r.position * global_scale, r.size * global_scale.abs())
	var hit := r.grow_individual(4, 0, 4, 0).has_point(_player.global_position + Vector2(0, -20))
	modulate.a = move_toward(modulate.a, faded_alpha if hit else 1.0, fade_speed * delta)
