extends PointLight2D
## Живое пламя свечи или фонаря: лёгкое неровное мерцание яркости.

@export var amount := 0.12
@export var speed := 9.0

var _base := 1.0
var _t := 0.0


func _ready() -> void:
	_base = energy
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	energy = _base * (1.0 + amount * (sin(_t * speed) * 0.6 + sin(_t * speed * 2.3 + 1.7) * 0.4))
