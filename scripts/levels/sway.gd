extends Sprite2D
## Лёгкое покачивание подвешенного декора (знамёна, цепи) — этап 06. Точка подвеса — верх спрайта.

@export var amplitude := 0.04
@export var speed := 1.1

var _t := 0.0


func _ready() -> void:
	_t = randf() * TAU
	# подвес сверху: сдвигаем спрайт так, чтобы вращение шло вокруг верхнего края
	if texture:
		offset = Vector2(0, texture.get_height() * 0.5)
		position.y -= texture.get_height()


func _process(delta: float) -> void:
	if int(Settings.get_value(&"atmosphere", 2)) <= 0:
		rotation = 0.0
		return
	_t += delta * speed
	rotation = sin(_t) * amplitude + sin(_t * 2.3) * amplitude * 0.3
