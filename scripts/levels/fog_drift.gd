extends Sprite2D
## Полоса тумана: медленно плывёт вбок и «дышит» прозрачностью.

@export var drift_px := 18.0
@export var period := 16.0
@export var breathe := 0.25

var _x0 := 0.0
var _a0 := 1.0
var _t := 0.0


func _ready() -> void:
	_x0 = position.x
	_a0 = modulate.a
	_t = randf() * period


func _process(delta: float) -> void:
	_t += delta
	var k := _t / period * TAU
	position.x = _x0 + sin(k) * drift_px
	modulate.a = _a0 * (1.0 - breathe * 0.5 + sin(k * 1.7) * breathe * 0.5)
