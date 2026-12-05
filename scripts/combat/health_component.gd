class_name HealthComponent
extends Node
## Здоровье противника или объекта. Герой использует PlayerStats (тот же контракт сигналов).

signal damaged(amount: float, hit: Dictionary)
signal health_changed(current: float, maximum: float)
signal died

@export var max_health := 45.0
var current := 0.0
var dead := false


func _ready() -> void:
	current = max_health


func take(amount: float, hit := {}) -> void:
	if dead or amount <= 0.0:
		return
	current = maxf(0.0, current - amount)
	damaged.emit(amount, hit)
	health_changed.emit(current, max_health)
	if current <= 0.0:
		dead = true
		died.emit()


func ratio() -> float:
	return current / max_health


func reset() -> void:
	dead = false
	current = max_health
	health_changed.emit(current, max_health)
