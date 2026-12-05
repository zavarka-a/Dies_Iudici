class_name LuciusData
extends Resource
## Параметры Апостола Люция (этап 07, §31/§36). Все тайминги — стартовые значения
## балансировки, правятся в инспекторе (resources/bosses/lucius.tres).
## prep — подготовка (видимое предупреждение), active — активная фаза, recovery — восстановление,
## cooldown — минимальный интервал повторного применения, weight — частота (сложные — реже).

@export var max_health := 700.0      # 1,7 × CUSTOS (410)
@export var phase2_threshold := 0.5
@export var ultima_threshold := 0.15
@export var ultima_max_uses := 2
@export var lance_damage := 14.0
@export var seal_damage := 16.0
@export var staff_damage := 20.0
@export var corona_damage := 13.0
@export var chorus_damage := 12.0
@export var ruina_damage := 24.0
@export var flame_damage := 18.0
@export var shard_damage := 12.0
@export var furor_damage := 26.0
@export var vesper_damage := 16.0
@export var ultima_damage := 22.0
@export var stagger_baculus := 1.2
@export var stagger_furor := 1.5
## Защита от бесконечного оглушения: после оглушения — столько секунд без нового.
@export var stagger_immunity := 4.0
@export var idle_pause_p1 := 0.9
@export var idle_pause_p2 := 0.6
@export var move_speed := 70.0

@export var attacks := {
	&"lancea":    {"phase": 1, "prep": 0.85, "active": 1.2, "recovery": 0.9, "cooldown": 6.0, "weight": 3.0},
	&"sigillum":  {"phase": 1, "prep": 1.0, "active": 0.5, "recovery": 0.8, "cooldown": 7.0, "weight": 3.0},
	&"baculus":   {"phase": 1, "prep": 0.7, "active": 0.2, "recovery": 1.1, "cooldown": 5.0, "weight": 3.0},
	&"corona":    {"phase": 1, "prep": 1.1, "active": 1.8, "recovery": 1.0, "cooldown": 9.0, "weight": 2.0},
	&"processio": {"phase": 0, "prep": 0.45, "active": 0.35, "recovery": 0.45, "cooldown": 4.0, "weight": 1.0},
	&"chorus":    {"phase": 1, "prep": 1.2, "active": 3.0, "recovery": 0.9, "cooldown": 12.0, "weight": 1.0},
	&"ruina":     {"phase": 2, "prep": 0.85, "active": 0.4, "recovery": 1.2, "cooldown": 6.0, "weight": 3.0},
	&"flamma":    {"phase": 2, "prep": 1.0, "active": 1.1, "recovery": 0.75, "cooldown": 8.0, "weight": 2.5},
	&"fracta":    {"phase": 2, "prep": 1.0, "active": 2.0, "recovery": 0.9, "cooldown": 10.0, "weight": 2.0},
	&"furor":     {"phase": 2, "prep": 0.8, "active": 0.25, "recovery": 1.3, "cooldown": 7.0, "weight": 3.0},
	&"vesper":    {"phase": 2, "prep": 0.95, "active": 1.3, "recovery": 0.8, "cooldown": 7.0, "weight": 2.5},
	&"imago":     {"phase": 2, "prep": 0.8, "active": 3.0, "recovery": 1.0, "cooldown": 14.0, "weight": 1.0},
	&"ultima":    {"phase": 2, "prep": 1.5, "active": 3.0, "recovery": 2.0, "cooldown": 20.0, "weight": 4.0},
}


func a(id: StringName) -> Dictionary:
	return attacks.get(id, {"prep": 1.0, "active": 0.5, "recovery": 1.0, "cooldown": 5.0, "weight": 1.0, "phase": 1})
