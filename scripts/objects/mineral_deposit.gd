extends Interactable
## Минеральное месторождение. Этап 02: только тестовый сигнал, без добычи.

@export var mineral_id: StringName = &"mephirite"


func _init() -> void:
	super()
	display_name = "Месторождение мефирита"


func interact(by: Node) -> void:
	super.interact(by)
	GameEvents.message("Мефирит тихо гудит. Добывать пока нечем.")
	GameEvents.mineral_deposit_probed.emit(mineral_id, self)
