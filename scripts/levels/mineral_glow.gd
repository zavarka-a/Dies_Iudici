extends PointLight2D
## Медленная пульсация свечения минерала (эфир).

@export var base_energy := 1.1
@export var pulse := 0.25
@export var period := 3.0

var _t := 0.0


func _process(delta: float) -> void:
	_t = fmod(_t + delta, period)
	energy = base_energy + sin(_t / period * TAU) * pulse
