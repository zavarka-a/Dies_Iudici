class_name BossPhaseController
extends Node
## Фазы босса (этап 05). Хранит пороги здоровья и параметры каждой фазы; босс спрашивает
## текущие параметры, а смену фазы объявляет сигналом. Всё правится в инспекторе.
##   phase_params().time_mult — множитель длительности замахов (меньше — быстрее)

signal phase_changed(phase: int)

## Порог (доля здоровья), ниже которого начинается фаза 2.
@export_range(0.1, 0.9) var phase2_threshold := 0.5
@export var phase1 := {
	"time_mult": 1.0, "fireballs": 3, "fireball_speed": 165.0, "pillars_min": 1, "pillars_max": 2,
	"pillar_warn": 1.1, "pillar_active": 1.2, "combo": false, "blue": false, "pause": 1.0,
}
@export var phase2 := {
	"time_mult": 0.72, "fireballs": 5, "fireball_speed": 205.0, "pillars_min": 2, "pillars_max": 3,
	"pillar_warn": 0.85, "pillar_active": 1.4, "combo": true, "blue": true, "pause": 0.55,
}

var phase := 1


func phase_params() -> Dictionary:
	return phase1 if phase == 1 else phase2


## Проверить здоровье; true — фаза только что сменилась.
func check(health_ratio: float) -> bool:
	if phase == 1 and health_ratio <= phase2_threshold:
		phase = 2
		phase_changed.emit(2)
		return true
	return false


func reset() -> void:
	phase = 1
