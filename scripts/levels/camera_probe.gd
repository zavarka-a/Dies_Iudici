extends Node2D
## Временная «точка» для проверки камеры в Sandbox. НЕ главный герой:
## просто крестик, который двигается WASD в состоянии GAMEPLAY.

@export var speed := 110.0


func _process(delta: float) -> void:
	position += GameState.get_move_vector() * speed * delta


func _draw() -> void:
	draw_rect(Rect2(-1, -6, 2, 12), GothicPalette.PARCHMENT)
	draw_rect(Rect2(-6, -1, 12, 2), GothicPalette.PARCHMENT)
	draw_rect(Rect2(-1, -1, 2, 2), GothicPalette.CRIMSON)
