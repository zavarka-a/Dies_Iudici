class_name Interactable
extends Area2D
## Базовый интерактивный объект. Слой коллизии 3 (Interactable).
## Наследники переопределяют can_interact(), interact(), get_interaction_text().

signal interacted(by: Node)

## Название объекта (показывается в подсказке).
@export var display_name := "Предмет"
## Глагол подсказки: «Прочитать», «Открыть», «Осмотреть»…
@export var action_verb := "Осмотреть"
@export var enabled := true


func _init() -> void:
	collision_layer = 1 << 2   # 3: Interactable
	collision_mask = 0
	monitoring = false
	monitorable = true


func can_interact(_by: Node = null) -> bool:
	return enabled


func get_interaction_text() -> String:
	return "%s: %s" % [action_verb, display_name]


## Вызывается героем. Наследники вызывают super.interact(by) или шлют interacted сами.
func interact(by: Node) -> void:
	interacted.emit(by)
	GameEvents.emit_interaction(self, by)
