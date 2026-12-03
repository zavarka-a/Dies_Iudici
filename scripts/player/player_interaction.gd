class_name PlayerInteraction
extends Area2D
## Находит ближайший доступный Interactable (с учётом направления взгляда)
## и сообщает о смене цели для подсказки.

signal target_changed(target: Interactable)

## Насколько сильно предпочитать объекты перед героем (0 — только расстояние).
@export var facing_bias := 10.0

var target: Interactable
var _candidates: Array[Interactable] = []


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 2   # 3: Interactable
	monitorable = false
	area_entered.connect(func(a: Area2D) -> void:
		if a is Interactable and a not in _candidates:
			_candidates.append(a))
	area_exited.connect(func(a: Area2D) -> void:
		_candidates.erase(a))


## facing — единичный вектор направления взгляда героя.
func update_target(facing: Vector2) -> void:
	var best: Interactable = null
	var best_score := INF
	for c in _candidates:
		if not is_instance_valid(c) or not c.can_interact(owner):
			continue
		var to := c.global_position - global_position
		var score := to.length() - facing.dot(to.normalized()) * facing_bias
		if score < best_score:
			best_score = score
			best = c
	if best != target:
		target = best
		target_changed.emit(target)


func clear() -> void:
	if target:
		target = null
		target_changed.emit(null)
