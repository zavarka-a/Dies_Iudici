@tool
extends Node2D
## Тестовый пол Sandbox: шахматка из плит 32×32 и тонкая сетка — видно,
## держится ли пиксельная сетка при движении камеры и масштабировании.

@export var size_tiles := Vector2i(40, 22):
	set(v):
		size_tiles = v
		queue_redraw()
@export var tile_size := 32
@export var color_a := GothicPalette.COLD_STONE
@export var color_b := GothicPalette.HALF_SHADOW
@export var grid_color := GothicPalette.DEEP_DARK


func _draw() -> void:
	for y in size_tiles.y:
		for x in size_tiles.x:
			var c := color_a if (x + y) % 2 == 0 else color_b
			draw_rect(Rect2(x * tile_size, y * tile_size, tile_size, tile_size), c)
			# «трещина» по краю плиты — читаемость сетки
			draw_rect(Rect2(x * tile_size, y * tile_size, tile_size, 1), grid_color)
			draw_rect(Rect2(x * tile_size, y * tile_size, 1, tile_size), grid_color)
