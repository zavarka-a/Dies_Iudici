extends Sprite2D
## Пиксельная анимация воды: смена 4 кадров тайла (без размытых отражений).

@export var frames: Array[Texture2D] = []
@export var fps := 3.0

var _t := 0.0
var _i := 0


func _process(delta: float) -> void:
	if frames.is_empty():
		return
	_t += delta
	if _t >= 1.0 / fps:
		_t = 0.0
		_i = (_i + 1) % frames.size()
		texture = frames[_i]
