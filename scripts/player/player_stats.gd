class_name PlayerStats
extends Node
## Характеристики героя: Vita (здоровье), Aether (эфир), Stamina (выносливость).
## Боевые столкновения подключаются на этапе 03; здесь только данные и сигналы.

signal health_changed(current: float, maximum: float, delta: float)
signal aether_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal defeated

@export_group("Vita")
@export var max_health := 100.0:
	set(v):
		max_health = maxf(v, 1.0)
		current_health = minf(current_health, max_health)
@export var current_health := 100.0
@export_group("Aether")
@export var max_aether := 100.0:
	set(v):
		max_aether = maxf(v, 0.0)
		current_aether = minf(current_aether, max_aether)
@export var current_aether := 100.0
## На первом уровне эфир принадлежит внешнему алхимическому инструменту.
## Пока инструмента нет, заклинания недоступны.
@export var has_alchemy_tool := false
@export_group("Stamina")
@export var max_stamina := 100.0
@export var current_stamina := 100.0
## Восстановление в секунду. Расход в бою настраивается на этапе 03.
@export var stamina_regen := 25.0

var is_defeated := false


func _physics_process(delta: float) -> void:
	if current_stamina < max_stamina and not is_defeated:
		current_stamina = minf(max_stamina, current_stamina + stamina_regen * delta)
		stamina_changed.emit(current_stamina, max_stamina)


# ---------------------------------------------------------------- Vita

func take_damage(amount: float) -> void:
	if is_defeated or amount <= 0.0:
		return
	var before := current_health
	current_health = maxf(0.0, current_health - amount)
	health_changed.emit(current_health, max_health, current_health - before)
	if current_health <= 0.0:
		is_defeated = true
		defeated.emit()


func heal(amount: float) -> void:
	if is_defeated or amount <= 0.0:
		return
	var before := current_health
	current_health = minf(max_health, current_health + amount)
	health_changed.emit(current_health, max_health, current_health - before)


## Полное восстановление (будущие контрольные точки).
func revive() -> void:
	is_defeated = false
	current_health = max_health
	current_stamina = max_stamina
	health_changed.emit(current_health, max_health, 0.0)
	stamina_changed.emit(current_stamina, max_stamina)


# ---------------------------------------------------------------- Aether

func has_enough_aether(amount: float) -> bool:
	return has_alchemy_tool and current_aether >= amount


func consume_aether(amount: float) -> bool:
	if not has_enough_aether(amount):
		return false
	current_aether -= amount
	aether_changed.emit(current_aether, max_aether)
	return true


func restore_aether(amount: float) -> void:
	current_aether = minf(max_aether, current_aether + amount)
	aether_changed.emit(current_aether, max_aether)


# ---------------------------------------------------------------- Stamina

func has_stamina(amount: float) -> bool:
	return current_stamina >= amount


func consume_stamina(amount: float) -> bool:
	if current_stamina < amount:
		return false
	current_stamina -= amount
	stamina_changed.emit(current_stamina, max_stamina)
	return true


## Полный сброс к стартовым значениям (новая попытка, загрузка уровня).
## Инструмент не отбирается: это прогресс, а не характеристика.
func reset_stats() -> void:
	is_defeated = false
	current_health = max_health
	current_aether = max_aether
	current_stamina = max_stamina
	health_changed.emit(current_health, max_health, 0.0)
	aether_changed.emit(current_aether, max_aether)
	stamina_changed.emit(current_stamina, max_stamina)
